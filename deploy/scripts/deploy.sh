#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.production"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing .env.production. Copy .env.production.example and configure it first." >&2
  exit 1
fi

if grep -q 'REPLACE_' "$ENV_FILE"; then
  echo ".env.production still contains placeholder values." >&2
  exit 1
fi

APP_HOST="$(sed -n 's/^APP_HOST=//p' "$ENV_FILE")"
LETSENCRYPT_EMAIL="$(sed -n 's/^LETSENCRYPT_EMAIL=//p' "$ENV_FILE")"

if [[ -z "$APP_HOST" || -z "$LETSENCRYPT_EMAIL" ]]; then
  echo "APP_HOST and LETSENCRYPT_EMAIL must be configured." >&2
  exit 1
fi

cd "$ROOT_DIR"
"${COMPOSE[@]}" config --quiet
"${COMPOSE[@]}" build
"${COMPOSE[@]}" up -d db
DATABASES=(
  "$(sed -n 's/^POSTGRES_DB=//p' "$ENV_FILE" | head -n 1)"
  app_production_cache
  app_production_queue
  app_production_cable
)
EXISTING_DATABASES="$("${COMPOSE[@]}" exec -T db sh -c \
  'psql --username="$POSTGRES_USER" --dbname="$POSTGRES_DB" --tuples-only --no-align --command "SELECT datname FROM pg_database"')"
HAS_EXISTING_TABLES=false
for database in "${DATABASES[@]}"; do
  if ! grep -Fxq "$database" <<< "$EXISTING_DATABASES"; then
    continue
  fi

  HAS_TABLES="$("${COMPOSE[@]}" exec -T db sh -c \
    'psql --username="$POSTGRES_USER" --dbname="$1" --tuples-only --no-align --command "SELECT EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = current_schema())"' \
    sh "$database")"
  if [[ "$HAS_TABLES" == "t" ]]; then
    HAS_EXISTING_TABLES=true
    break
  fi
done

if [[ "$HAS_EXISTING_TABLES" == true ]]; then
  "$ROOT_DIR/deploy/scripts/backup.sh"
fi
"${COMPOSE[@]}" run --rm web bundle exec rails db:prepare
"${COMPOSE[@]}" up -d web nginx
"${COMPOSE[@]}" run --rm certbot certonly \
  --keep-until-expiring \
  --webroot \
  --webroot-path /var/www/certbot \
  --domain "$APP_HOST" \
  --email "$LETSENCRYPT_EMAIL" \
  --agree-tos \
  --non-interactive
"${COMPOSE[@]}" restart nginx
"${COMPOSE[@]}" exec -T nginx nginx -t

echo "Deployment containers are up. Verify https://${APP_HOST}/ and https://${APP_HOST}/up."
