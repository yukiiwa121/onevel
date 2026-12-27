#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env.production"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing .env.production." >&2
  exit 1
fi

cd "$ROOT_DIR"
"${COMPOSE[@]}" run --rm certbot renew \
  --webroot \
  --webroot-path /var/www/certbot
"${COMPOSE[@]}" restart nginx
"${COMPOSE[@]}" exec -T nginx nginx -t
