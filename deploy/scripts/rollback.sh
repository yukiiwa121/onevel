#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env.production}"
DEPLOY_STATE_FILE="${DEPLOY_STATE_FILE:-$ROOT_DIR/.deploy-state}"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")
source "$ROOT_DIR/deploy/scripts/release-state.sh"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing .env.production." >&2
  exit 1
fi

APP_HOST="$(sed -n 's/^APP_HOST=//p' "$ENV_FILE")"
if [[ "$APP_HOST" != "onevel.jp" ]]; then
  echo "APP_HOST must be onevel.jp before rolling back." >&2
  exit 1
fi

cd "$ROOT_DIR"
release_read_state "$DEPLOY_STATE_FILE"
if [[ -z "$CURRENT_RELEASE" ]]; then
  echo "No successful release is recorded; rollback is unavailable." >&2
  exit 1
fi

release_running_status "$COMPOSE_PROJECT"
if [[ "$RUNNING_STATE" == "consistent" && "$RUNNING_RELEASE" == "$CURRENT_RELEASE" ]]; then
  if [[ -z "$PREVIOUS_RELEASE" ]]; then
    echo "No previous successful release is recorded; rollback is unavailable." >&2
    exit 1
  fi
  TARGET_RELEASE="$PREVIOUS_RELEASE"
  NEXT_PREVIOUS_RELEASE="$CURRENT_RELEASE"
else
  echo "Running services do not match the last successful release; restoring that release."
  TARGET_RELEASE="$CURRENT_RELEASE"
  NEXT_PREVIOUS_RELEASE="$PREVIOUS_RELEASE"
fi

release_require_images "$TARGET_RELEASE"
export DEPLOY_SHA="$TARGET_RELEASE"
export COMPOSE_PARALLEL_LIMIT=1
"${COMPOSE[@]}" config --quiet
"${COMPOSE[@]}" up -d web nginx
"${COMPOSE[@]}" exec -T nginx nginx -t
release_check_public_routes "$APP_HOST"
release_write_state "$DEPLOY_STATE_FILE" "$TARGET_RELEASE" "$NEXT_PREVIOUS_RELEASE"

echo "Restored application images to commit $TARGET_RELEASE. Database schema was not changed."
