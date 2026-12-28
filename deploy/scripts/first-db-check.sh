#!/usr/bin/env bash
# Run inside the existing postgres:17 container. Only digests and verdicts leave it.
set -euo pipefail
export PGHOST=db PGUSER="$POSTGRES_USER" PGPASSWORD="$POSTGRES_PASSWORD"
export PGOPTIONS="-c default_transaction_read_only=on -c statement_timeout=10000" PGCONNECT_TIMEOUT=5
sql() { psql -XAtqw -v ON_ERROR_STOP=1 -d "$db" -c "$1"; }
digest() { sha256sum | cut -d' ' -f1; }

# PostgreSQL 17 reference schema from the isolated, seeded ac218c9 DBs.
# Ignore version comments and pg_dump's randomized psql restriction key.
check_db() {
  local db="$1" schema versions
  echo "Checking $2"
  [[ "$(sql "SELECT 1 WHERE current_setting('server_version_num')::int/10000=17 AND NOT pg_is_in_recovery() AND inet_client_addr() IS NOT NULL AND system_user LIKE 'scram-sha-256:%'")" == 1 ]]
  versions=$(sql "SELECT string_agg(version,',' ORDER BY version) FROM schema_migrations")
  [[ "$versions" == "$3" ]]
  schema=$(pg_dump -w -s -O -x --no-comments "$db" | sed -E '/^--|^\\(un)?restrict /d' | digest)
  [[ "$schema" == "$4" ]]
}

db="$POSTGRES_DB"
check_db "$db" primary "$1" 60c9a8f90a94babc88d5bfa053b77cdbf6aa673cfa13c0df90533bad1e2228c1
check_db app_production_cache cache 1 22263dff13d85ca3d2bf06aa32735090f9a6f9c0446eeb6ec2ab5febf10499db
check_db app_production_queue queue 1 b713e6590cb8872a858bd67fb3bdde417dcc66561b41b7e61539369b112b922a
check_db app_production_cable cable 1 5349dd4c8985a9336cf39af557ce6eb4056e8582acaafea04fc269269d44382e

counts=$(sql 'SELECT (SELECT count(*) FROM prefectures),(SELECT count(*) FROM experiences),
  (SELECT count(*) FROM dog_breeds),(SELECT count(*) FROM users),(SELECT count(*) FROM hotels)')
[[ "$counts" == '47|5|131|0|0' ]]
master=$(sql 'SELECT name,region FROM prefectures ORDER BY name COLLATE "C";
  SELECT slug,name FROM experiences ORDER BY slug COLLATE "C";
  SELECT name,size FROM dog_breeds ORDER BY name COLLATE "C";' | digest)
[[ "$master" == 46c9927e7d5480e2e598d659e106b8d435b436170015bda02606e992d00f0e57 ]]
echo "Verified four schemas, migration versions and master data ($counts)"
