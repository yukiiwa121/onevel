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
exec 9< .
flock -n 9 || { echo "Deployment or renewal already active." >&2; exit 1; }

host=$(sed -n 's/^APP_HOST=//p' "$ENV_FILE")
[[ "$host" == onevel.jp ]] || { echo "Unexpected APP_HOST." >&2; exit 1; }
binding=$("${COMPOSE[@]}" port nginx 443)
port=${binding##*:}
[[ "$port" =~ ^[0-9]+$ ]] || { echo "Missing HTTPS port." >&2; exit 1; }

# Compare the full public chain, ignoring PEM wrapping and TLS session output.
chain_digest() {
  awk '/^-----BEGIN CERTIFICATE-----/ { cert=1; next }
       /^-----END CERTIFICATE-----/ { cert=0; count++; print ""; next }
       cert { gsub(/[[:space:]]/, ""); printf "%s", $0 }
       END { if (!count || cert) exit 1 }' | openssl dgst -sha256
}

served_chain() {
  timeout 5 openssl s_client -connect "127.0.0.1:$port" -servername "$1" \
    -showcerts </dev/null 2>/dev/null | chain_digest
}

"${COMPOSE[@]}" run --rm --no-deps -T certbot renew \
  --webroot \
  --webroot-path /var/www/certbot

# A previous attempt may have saved the files but stopped before reloading.
expected=$("${COMPOSE[@]}" exec -T nginx cat "/etc/letsencrypt/live/$host/fullchain.pem" | chain_digest)
apex=$(served_chain "$host")
www=$(served_chain "www.$host")
if [[ "$apex" == "$expected" && "$www" == "$expected" ]]; then
  echo "Certificate already active. Skipping reload."
  exit 0
fi

"${COMPOSE[@]}" exec -T nginx nginx -t
"${COMPOSE[@]}" exec -T nginx nginx -s reload

# Signal delivery alone does not confirm the new workers loaded the chain.
for attempt in {1..10}; do
  sleep 1
  if apex=$(served_chain "$host") && www=$(served_chain "www.$host") &&
     [[ "$apex" == "$expected" && "$www" == "$expected" ]]; then
    echo "Renewed certificate active on both domains."
    exit 0
  fi
done
echo "Certificate activation could not be verified." >&2
exit 1
