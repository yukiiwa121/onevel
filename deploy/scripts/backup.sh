#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env.production}"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing .env.production." >&2
  exit 1
fi

env_value() {
  local key="$1"
  sed -n "s/^${key}=//p" "$ENV_FILE" | head -n 1
}

BACKUP_BUCKET="$(env_value AWS_BACKUP_BUCKET)"
POSTGRES_DB="$(env_value POSTGRES_DB)"
AWS_REGION="$(env_value AWS_REGION)"
BACKUP_TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"

if [[ -z "$BACKUP_BUCKET" || -z "$POSTGRES_DB" || -z "$AWS_REGION" ]]; then
  echo "AWS_BACKUP_BUCKET, POSTGRES_DB and AWS_REGION must be configured." >&2
  exit 1
fi

if ! command -v aws >/dev/null 2>&1; then
  echo "AWS CLI is required on the host; configure it to use the EC2 instance role." >&2
  exit 1
fi

DATABASES=(
  "$POSTGRES_DB"
  app_production_cache
  app_production_queue
  app_production_cable
)

cd "$ROOT_DIR"
EXISTING_DATABASES="$("${COMPOSE[@]}" exec -T db sh -c \
  'psql --username="$POSTGRES_USER" --dbname="$POSTGRES_DB" --tuples-only --no-align --command "SELECT datname FROM pg_database"' \
  </dev/null)"
for database in "${DATABASES[@]}"; do
  if ! grep -Fxq "$database" <<< "$EXISTING_DATABASES"; then
    echo "Skipping database ${database} because it does not exist."
    continue
  fi

  object_key="onevel/${BACKUP_TIMESTAMP}/${database}.dump"
  echo "Backing up database ${database} to s3://${BACKUP_BUCKET}/${object_key}"
  "${COMPOSE[@]}" exec -T db sh -c \
    'exec pg_dump --format=custom --no-owner --username="$POSTGRES_USER" --dbname="$1"' \
    sh "$database" </dev/null |
    aws s3 cp - "s3://${BACKUP_BUCKET}/${object_key}" \
      --region "$AWS_REGION" \
      --sse AES256 \
      --checksum-algorithm SHA256
done

echo "All configured PostgreSQL databases were uploaded."
