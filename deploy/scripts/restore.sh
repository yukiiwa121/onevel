#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.production"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 s3://bucket/key.dump target_database" >&2
  exit 2
fi

BACKUP_URI="$1"
TARGET_DATABASE="$2"

if [[ ! "$BACKUP_URI" =~ ^s3://[^/]+/.+\.dump$ ]]; then
  echo "The backup source must be an S3 URI ending in .dump." >&2
  exit 2
fi

if [[ ! "$TARGET_DATABASE" =~ ^[a-zA-Z0-9_]+$ ]]; then
  echo "The target database name is invalid." >&2
  exit 2
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing .env.production." >&2
  exit 1
fi

if ! command -v aws >/dev/null 2>&1; then
  echo "AWS CLI is required on the host; configure it to use the EC2 instance role." >&2
  exit 1
fi

cd "$ROOT_DIR"
if [[ -n "$("${COMPOSE[@]}" ps --status running -q web)" ]]; then
  echo "Stop the web service and Solid Queue worker before restoring any database." >&2
  exit 1
fi

printf 'This will overwrite data in database "%s". Type the database name to continue: ' "$TARGET_DATABASE"
read -r CONFIRMATION
if [[ "$CONFIRMATION" != "$TARGET_DATABASE" ]]; then
  echo "Restore cancelled." >&2
  exit 1
fi

aws s3 cp "$BACKUP_URI" - |
  "${COMPOSE[@]}" exec -T db sh -c \
    'exec pg_restore --exit-on-error --clean --if-exists --no-owner --username="$POSTGRES_USER" --dbname="$1"' \
    sh "$TARGET_DATABASE"

echo "Restore completed for ${TARGET_DATABASE}."
