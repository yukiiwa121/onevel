#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env.production}"
COMPOSE_PROJECT="${COMPOSE_PROJECT:-onevel}"
COMPOSE=(docker compose --project-name "$COMPOSE_PROJECT" --file "$ROOT_DIR/compose.production.yml" --env-file "$ENV_FILE")

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 /secure/path/database.dump target_database expected_sha256" >&2
  exit 2
fi

DUMP_PATH="$1"
TARGET_DATABASE="$2"
EXPECTED_SHA256="$3"

if [[ ! -f "$DUMP_PATH" || -L "$DUMP_PATH" || ! -r "$DUMP_PATH" ]]; then
  echo "The dump must be a readable regular file, not a symlink." >&2
  exit 2
fi

if [[ ! "$EXPECTED_SHA256" =~ ^[a-fA-F0-9]{64}$ ]]; then
  echo "The expected SHA-256 must contain exactly 64 hexadecimal characters." >&2
  exit 2
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing .env.production." >&2
  exit 1
fi

POSTGRES_DB="$(sed -n 's/^POSTGRES_DB=//p' "$ENV_FILE" | head -n 1)"
if [[ -z "$POSTGRES_DB" ]]; then
  echo "POSTGRES_DB must be configured." >&2
  exit 1
fi

DATABASES=(
  "$POSTGRES_DB"
  app_production_cache
  app_production_queue
  app_production_cable
)
if ! printf '%s\n' "${DATABASES[@]}" | grep -Fxq "$TARGET_DATABASE"; then
  echo "The target must be one of the configured primary or Solid databases." >&2
  exit 2
fi

if [[ -n "$("${COMPOSE[@]}" ps --status running -q web </dev/null)" ]]; then
  echo "Stop the web service and Solid Queue worker before restoring any database." >&2
  exit 1
fi

EXISTING_DATABASES="$("${COMPOSE[@]}" exec -T db sh -c \
  'psql --username="$POSTGRES_USER" --dbname="$POSTGRES_DB" --tuples-only --no-align --command "SELECT datname FROM pg_database"' \
  </dev/null)"
if ! grep -Fxq "$TARGET_DATABASE" <<< "$EXISTING_DATABASES"; then
  echo "The target database does not exist; restore will not create it." >&2
  exit 1
fi

umask 077
TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/onevel-restore.XXXXXXXX")"
TEMP_DUMP="$TEMP_DIR/$(basename "$DUMP_PATH")"
trap 'rm -f -- "$TEMP_DUMP"; rmdir -- "$TEMP_DIR"' EXIT
cp -- "$DUMP_PATH" "$TEMP_DUMP"
chmod 600 "$TEMP_DUMP"

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL_SHA256="$(sha256sum "$TEMP_DUMP" | cut -d ' ' -f 1)"
elif command -v shasum >/dev/null 2>&1; then
  ACTUAL_SHA256="$(shasum -a 256 "$TEMP_DUMP" | cut -d ' ' -f 1)"
else
  echo "sha256sum or shasum is required to verify the dump." >&2
  exit 1
fi
ACTUAL_SHA256="$(printf '%s' "$ACTUAL_SHA256" | tr '[:upper:]' '[:lower:]')"
EXPECTED_SHA256="$(printf '%s' "$EXPECTED_SHA256" | tr '[:upper:]' '[:lower:]')"
if [[ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]]; then
  echo "The dump SHA-256 does not match the operator-provided checksum." >&2
  exit 1
fi

if ! cat "$TEMP_DUMP" |
  "${COMPOSE[@]}" exec -T db sh -c \
    'set -eu; umask 077; archive=$(mktemp); listing=$(mktemp); trap "rm -f -- $archive $listing" EXIT; cat > "$archive"; pg_restore --list "$archive" > "$listing"; source_database=$(sed -n "s/^;[[:space:]]*dbname: //p" "$listing"); [ "$source_database" = "$1" ]' \
    sh "$TARGET_DATABASE"
then
  echo "The archive is invalid or its source database does not match the selected target." >&2
  exit 1
fi

printf 'A full pre-restore backup of existing databases will be uploaded. Type BACKUP to continue: '
read -r BACKUP_CONFIRMATION
if [[ "$BACKUP_CONFIRMATION" != "BACKUP" ]]; then
  echo "Restore cancelled before creating a backup." >&2
  exit 1
fi

"$ROOT_DIR/deploy/scripts/backup.sh"

printf 'This will replace data in database "%s". Type the exact database name to restore: ' "$TARGET_DATABASE"
read -r RESTORE_CONFIRMATION
if [[ "$RESTORE_CONFIRMATION" != "$TARGET_DATABASE" ]]; then
  echo "Restore cancelled; the pre-restore backup remains available." >&2
  exit 1
fi

cat "$TEMP_DUMP" |
  "${COMPOSE[@]}" exec -T db sh -c \
    'set -eu; umask 077; archive=$(mktemp); trap "rm -f -- $archive" EXIT; cat > "$archive"; pg_restore --exit-on-error --clean --if-exists --no-owner --username="$POSTGRES_USER" --dbname="$1" "$archive"' \
    sh "$TARGET_DATABASE"

echo "Restore completed for ${TARGET_DATABASE}."
echo "The protected temporary copy was removed. Securely remove the transferred source dump after verifying the restored database."
