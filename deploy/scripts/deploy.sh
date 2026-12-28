#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env.production}"
DEPLOY_STATE_FILE="${DEPLOY_STATE_FILE:-$ROOT_DIR/.deploy-state}"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")
source "$ROOT_DIR/deploy/scripts/release-state.sh"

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

if [[ "$APP_HOST" != "onevel.jp" || -z "$LETSENCRYPT_EMAIL" ]]; then
  echo "APP_HOST must be onevel.jp and LETSENCRYPT_EMAIL must be configured." >&2
  exit 1
fi

cd "$ROOT_DIR"
exec 9< .
flock -n 9 || { echo "Deployment already active." >&2; exit 1; }
if [[ ! -e "$DEPLOY_STATE_FILE" && ( -e tmp/onevel-first.intent || -e tmp/onevel-first ) ]]; then
  echo "Interrupted first launch. Inspect resume-first.sh progress." >&2
  exit 1
fi
if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then
  echo "Refusing deployment from a dirty worktree." >&2
  exit 1
fi

DEPLOY_SHA="$(git rev-parse --verify HEAD)"
if ! release_is_valid_sha "$DEPLOY_SHA"; then
  echo "Could not determine a full commit SHA for this deployment." >&2
  exit 1
fi
export DEPLOY_SHA
export COMPOSE_PARALLEL_LIMIT=1

release_read_state "$DEPLOY_STATE_FILE"
release_detect_running "$COMPOSE_PROJECT" "$CURRENT_RELEASE"
if [[ -n "$CURRENT_RELEASE" ]]; then
  release_require_images "$CURRENT_RELEASE"
fi

"${COMPOSE[@]}" config --quiet

for service in web nginx; do
  image="onevel/$service:$DEPLOY_SHA"
  if ! docker image inspect "$image" >/dev/null 2>&1; then
    echo "Building $image"
    "${COMPOSE[@]}" build "$service"
  else
    echo "Using existing image $image"
  fi
done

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
release_obtain_certificate
"${COMPOSE[@]}" restart nginx
"${COMPOSE[@]}" exec -T nginx nginx -t

release_check_public_routes "$APP_HOST"
release_write_state "$DEPLOY_STATE_FILE" "$DEPLOY_SHA" "$CURRENT_RELEASE"

echo "Deployment succeeded for commit $DEPLOY_SHA."
