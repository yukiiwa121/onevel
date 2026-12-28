#!/usr/bin/env bash
# OneVel first launch only. Each invocation performs one explicitly approved step.
set -euo pipefail
umask 077
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
source deploy/scripts/release-state.sh
step=${1:?expected update, challenge, certificate or finish}
export DEPLOY_SHA=${2:?approved full commit required} COMPOSE_PARALLEL_LIMIT=1
old=ac218c9d2966910f623a2ba4aba3859ba2bcc6fb
db_id=e5867c62e0f22b01a819c9a5cc03cda9d52b040f43240f5afeb4c1d9e9ae5048
reviewed=f6ebb704edb379c1dec90fd6903e438c8041f26e
project=onevel
state=.deploy-state
COMPOSE=(docker compose --project-name "$project" --file "$PWD/compose.production.yml" --env-file "$PWD/.env.production")
fail() { echo "First release refused: $1" >&2; exit 1; }
trap 'echo "First release stopped: $step, line $LINENO" >&2' ERR

# Do not infer a successful release from running containers.
no_success() {
  [[ ! -e "$state" && ! -L "$state" ]] || fail "release state already exists"
}
check_source() {
  local head changes
  no_success
  head=$(git rev-parse --verify HEAD)
  changes=$(git status --porcelain --untracked-files=all)
  [[ -z "$changes" && "$head" == "$DEPLOY_SHA" && "$head" != "$old" ]] || fail "HEAD or worktree"
  release_is_valid_sha "$head"
  [[ "$(git hash-object compose.production.yml)" == 1c9fa29052fbfff7c8d2b75b87b18150ae85cb69 ]] ||
    fail "unreviewed Compose settings"
  # The complete reviewed delta from the failed launch must match outside this patch.
  local expected actual
  expected=$(git diff --raw --no-abbrev --no-renames "$old" "$reviewed")
  actual=$(git diff --raw --no-abbrev --no-renames "$old" "$head" -- . \
    ':(exclude)compose.production.yml' ':(exclude)deploy/README.md' \
    ':(exclude)deploy/scripts/deploy.sh' ':(exclude)deploy/scripts/release-state.sh' \
    ':(exclude)deploy/scripts/resume-first.sh' ':(exclude)deploy/scripts/first-db-check.sh')
  [[ "$actual" == "$expected" && -n "$expected" ]] || fail "unreviewed changes"
}
check_environment() {
  local rc=0
  [[ -f .env.production && ! -L .env.production && -r .env.production ]]
  [[ "$(stat -c %a .env.production)" == 600 && -O .env.production ]]
  [[ "$(sed -n 's/^NGINX_HTTP_PORT=//p' .env.production)" == 80 &&
     "$(sed -n 's/^NGINX_HTTPS_PORT=//p' .env.production)" == 443 ]]
  [[ "${NGINX_HTTP_PORT:-80}" == 80 && "${NGINX_HTTPS_PORT:-443}" == 443 ]]
  grep -q REPLACE_ .env.production || rc=$?
  [[ "$rc" == 1 ]] || fail "placeholder or read error"
  APP_HOST=$(sed -n 's/^APP_HOST=//p' .env.production)
  LETSENCRYPT_EMAIL=$(sed -n 's/^LETSENCRYPT_EMAIL=//p' .env.production)
  [[ "$APP_HOST" == onevel.jp && -n "$LETSENCRYPT_EMAIL" ]]
  "${COMPOSE[@]}" config --quiet 2>/dev/null
  "${COMPOSE[@]}" --profile certificates config --quiet 2>/dev/null
}
check_db() {
  local cid versions
  cid=$("${COMPOSE[@]}" ps -q db)
  [[ "$cid" == "$db_id" ]] || fail "DB container changed"
  [[ "$(docker inspect -f '{{.State.Status}} {{.State.Health.Status}} {{.RestartCount}} {{len .HostConfig.PortBindings}}' "$cid")" == 'running healthy 0 0' ]]
  [[ "$(docker inspect -f '{{range .Mounts}}{{.Name}}:{{.Destination}}{{end}}' "$cid")" == "${project}_postgres_data:/var/lib/postgresql/data" ]]
  versions=$(printf '%s\n' db/migrate/*.rb | sed -E 's|^db/migrate/([0-9]+)_.*|\1|' | LC_ALL=C sort | paste -sd, -)
  [[ "$versions" =~ ^[0-9]{14}(,[0-9]{14}){9}$ ]]
  docker exec -i "$cid" bash -s -- "$versions" < deploy/scripts/first-db-check.sh 2>/dev/null
}
check_images() {
  local service tag
  for service in web nginx; do
    tag="onevel/$service:$DEPLOY_SHA"
    [[ "$(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$tag")" == "$DEPLOY_SHA" ]] ||
      fail "$service image revision"
  done
}
check_running() {
  local service cid id
  release_running_status "$project"
  [[ "$RUNNING_STATE" == consistent && "$RUNNING_RELEASE" == "$1" ]] || fail "unexpected running release"
  for service in web nginx; do
    cid=$("${COMPOSE[@]}" ps -q "$service")
    id=$(docker image inspect -f '{{.Id}}' "onevel/$service:$1")
    [[ -n "$cid" && -n "$id" && "$(docker inspect -f '{{.Image}}' "$cid")" == "$id" ]]
  done
  [[ "$(docker inspect -f '{{.State.Health.Status}} {{len .HostConfig.PortBindings}}' "${project}-web-1")" == 'healthy 0' ]]
}
check_ports() {
  [[ "$(docker port "${project}-nginx-1" 80/tcp)" == "0.0.0.0:80" ]]
  [[ "$(docker port "${project}-nginx-1" 443/tcp)" == "0.0.0.0:443" ]]
  [[ "$(docker network inspect -f '{{.Internal}} {{.EnableIPv6}} {{len .Containers}}' "${project}_public")" == 'false false 1' ]]
  "${COMPOSE[@]}" exec -T nginx nginx -t
}
# Public random values only. Require the two results retrieved by an external client.
probe="onevel-$DEPLOY_SHA"
challenge_volume() {
  docker volume inspect "${project}_certbot_webroot" >/dev/null
  docker run --rm --network none --pull never --entrypoint sh \
    -v "${project}_certbot_webroot:/proof" "onevel/nginx:$DEPLOY_SHA" -ec '
      cd /proof
      dir=.well-known/acme-challenge
      for part in .well-known "$dir"; do
        test ! -L "$part"
        mkdir -p "$part"
      done
      for suffix in apex www; do
        path="$dir/$1-$suffix"
        if [ "$2" = create ]; then
          temp=$(mktemp "$dir/.proof.XXXXXX")
          head -c 24 /dev/urandom | od -An -tx1 | tr -d " \n" > "$temp"
          test "$(wc -c < "$temp")" -eq 48
          chmod 644 "$temp"
          test ! -d "$path"
          mv -f "$temp" "$path"
        else
          rm -f "$path"
        fi
      done' sh "$probe" "$1"
}
verify_probe() {
  local response
  [[ "$3" =~ ^[0-9a-f]{48}$ ]] || fail "missing external HTTP proof"
  response=$(curl -fsS --max-time 10 -w ':%{http_code}' "http://$1/.well-known/acme-challenge/$probe-$2")
  [[ "$response" == "$3:200" ]] || fail "HTTP-01 $1"
}
check_public() {
  local path
  release_check_public_routes "$APP_HOST"
  for path in / /hotels /api/v1/{prefectures,experiences,dog_breeds,hotels,csrf}; do
    [[ "$(curl -sS --max-time 10 -o /dev/null -w '%{http_code}' "https://$APP_HOST$path")" == 200 ]]
  done
  for path in /api/v1/admin/{dashboard,hotels}; do
    [[ "$(curl -sS --max-time 10 -o /dev/null -w '%{http_code}' "https://$APP_HOST$path")" == 401 ]]
  done
}

# Match the complete forwarding chain, including rule order, before using the counter.
drop_count() {
  sudo -n /usr/sbin/nft -nn -y list chain inet onevel_imds forward |
    awk '
      NF { $1=$1; n++ }
      n==1 && $0=="table inet onevel_imds {" {t=1}
      n==2 && $0=="chain forward {" {c=1}
      n==3 && $0 ~ /^type filter hook forward priority -10; policy accept;$/ {h=1}
      n==4 && $0 ~ /^ip daddr 169\.254\.169\.254 ip saddr != 172\.30\.240\.10 counter packets [0-9]+ bytes [0-9]+ drop$/ {v4=$10; ok=1}
      n==5 && $0 ~ /^ip6 daddr fd00:ec2::254 counter packets [0-9]+ bytes [0-9]+ drop$/ {v6=1}
      END {if (!(t && c && h && ok && v6 && n==7)) exit 1; print v4}'
}
check_imds() {
  local before after ip
  ip=$(docker inspect -f '{{(index .NetworkSettings.Networks "onevel_aws_egress").IPAddress}}' "$project-web-1")
  [[ "$ip" == 172.30.240.10 ]]
  before=$(drop_count)
  # Require a connection timeout without an established peer. Discard any response.
  docker exec "$project-nginx-1" sh -ec '
    command -v curl >/dev/null
    rc=0
    peer=$(curl -q --noproxy "*" --connect-timeout 3 --max-time 5 -s \
      -o /dev/null -w "%{remote_ip}" http://169.254.169.254/) || rc=$?
    test "$rc" = 28 && test -z "$peer"'
  after=$(drop_count)
  (( after > before )) || fail "nginx IMDS drop"
  before=$after
  "${COMPOSE[@]}" run --rm --no-deps --pull never -T --entrypoint python certbot -c '
import socket
try:
    socket.create_connection(("169.254.169.254",80),3).close()
except socket.timeout:
    exit(0)
exit(1)'
  after=$(drop_count)
  (( after > before )) || fail "certbot IMDS drop"
  docker exec "$project-web-1" bundle exec ruby -raws-sdk-core -e '
    sts = Aws::STS::Client.new(credentials: Aws::InstanceProfileCredentials.new,
      region: ENV.fetch("AWS_REGION"), retry_limit: 0)
    arn = sts.get_caller_identity.arn
    exit(arn.start_with?(ARGV.fetch(0) + "/"))
  ' "$EXPECTED_STS_ROLE" >/dev/null 2>&1
}

# A missing pair is distinct from an incomplete issuance or unreadable volume.
certificate_id() {
  docker exec "$project-nginx-1" sh -ec '
    cd /etc/letsencrypt
    if [ ! -e live/onevel.jp ] && [ ! -L live/onevel.jp ] &&
       [ ! -e archive/onevel.jp ] && [ ! -e renewal/onevel.jp.conf ]; then
      echo absent
    else
      test -s live/onevel.jp/privkey.pem
      test -s live/onevel.jp/fullchain.pem
      sha256sum live/onevel.jp/fullchain.pem | cut -d" " -f1
    fi'
}

progress=tmp/onevel-first
binding() {
  local ids volume
  ids=$(docker image inspect -f '{{.Id}}' "onevel/web:$DEPLOY_SHA" "onevel/nginx:$DEPLOY_SHA")
  volume=$(docker volume inspect -f '{{.Name}} {{.CreatedAt}} {{.Mountpoint}}' "${project}_postgres_data")
  [[ -n "$ids" && -n "$volume" ]] || return 1
  printf '%s\n' "$old" "$DEPLOY_SHA" "$db_id" "$volume" "$ids" "$EXPECTED_STS_ROLE" |
    sha256sum | cut -d' ' -f1
}
progress_line() {
  local sum
  sum=$(printf '%s %s %s' "$1" "$identity" "$2" | sha256sum | cut -d' ' -f1)
  printf '%s %s %s %s\n' "$1" "$identity" "$2" "$sum"
}
record() {
  local tmp current
  current=$(binding)
  [[ "$identity" == "$current" ]]
  no_success
  tmp=$(mktemp "$progress.XXXXXX")
  progress_line "$1" "$2" > "$tmp"
  mv -fT "$tmp" "$progress"
}
load_progress() {
  phase=none
  evidence=-
  if [[ -e "$progress" || -L "$progress" ]]; then
    [[ -f "$progress" && ! -L "$progress" && -O "$progress" && "$(stat -c %a "$progress")" == 600 ]]
    local saved checksum
    read -r phase saved evidence checksum < "$progress"
    [[ "$saved" == "$identity" ]] || fail "progress binding mismatch"
    progress_line "$phase" "$evidence" | cmp -s - "$progress"
    case "$phase" in
      update) [[ "$evidence" == - ]] ;;
      challenge|certificate) [[ "$evidence" =~ ^[0-9a-f]{64}$ ]] ;;
      *) fail "invalid progress" ;;
    esac
  fi
}
proof_digest() {
  printf '%s\n' "$1" "$2" | sha256sum | cut -d' ' -f1
}
exec 9< .
flock -n 9 || fail "another resume is active"
[[ -d tmp && ! -L tmp && -O tmp ]]
(( (8#$(stat -c %a tmp) & 0022) == 0 ))
[[ "${EXPECTED_STS_ROLE:-}" =~ ^arn:aws:sts::[0-9]{12}:assumed-role/[A-Za-z0-9+=,.@_-]+$ ]] ||
  fail "expected STS role prefix required"
for tool in docker git curl sha256sum cmp stat mktemp awk sudo; do
  command -v "$tool" >/dev/null || fail "missing $tool"
done
check_source
check_environment
check_images
check_db
identity=$(binding)
load_progress
case "$phase:$step" in
  none:update)
    release_running_status "$project"
    if [[ -e "$progress.intent" || -L "$progress.intent" ]]; then
      [[ -f "$progress.intent" && ! -L "$progress.intent" && -O "$progress.intent" &&
         "$(stat -c %a "$progress.intent")" == 600 ]]
      progress_line intent - | cmp -s - "$progress.intent"
    else
      check_running "$old"
      intent=$(mktemp "$progress.XXXXXX")
      progress_line intent - > "$intent"
      mv -fT "$intent" "$progress.intent"
    fi
    if [[ "$RUNNING_RELEASE" == "$old" ]]; then
      check_running "$old"
      "${COMPOSE[@]}" up -d --no-deps --no-build --pull never --wait --wait-timeout 180 web nginx
    fi
    # Also recover a completed replacement interrupted before the atomic rename.
    check_running "$DEPLOY_SHA"
    check_db
    check_ports
    record update -
    echo "Verify public HTTP before challenge."
    exit 0 ;;
  update:challenge|challenge:certificate|certificate:finish) ;;
  *) fail "unexpected transition" ;;
esac
check_running "$DEPLOY_SHA"
check_ports
check_imds
case "$step" in
  challenge)
    challenge_volume create
    base="http://$APP_HOST/.well-known/acme-challenge/$probe"
    apex=$(curl -fsS --max-time 10 "$base-apex")
    www=$(curl -fsS --max-time 10 "http://www.$APP_HOST/.well-known/acme-challenge/$probe-www")
    verify_probe "$APP_HOST" apex "$apex"
    verify_probe "www.$APP_HOST" www "$www"
    digest=$(proof_digest "$apex" "$www")
    record challenge "$digest"
    echo "Externally retrieve $probe-apex and $probe-www from the respective HTTP challenge paths."
    ;;
  certificate)
    [[ "$(proof_digest "${3:-}" "${4:-}")" == "$evidence" ]] || fail "external proofs"
    verify_probe "$APP_HOST" apex "$3"
    verify_probe "www.$APP_HOST" www "$4"
    cert=$(certificate_id)
    if [[ "$cert" == absent ]]; then
      release_obtain_certificate resume
      cert=$(certificate_id)
    fi
    [[ "$cert" =~ ^[0-9a-f]{64}$ ]]
    "${COMPOSE[@]}" restart nginx
    check_ports
    release_check_public_routes "$APP_HOST"
    record certificate "$cert"
    echo "Verify external HTTPS and security before finish."
    ;;
  finish)
    [[ "${3:-}" == --external-https-and-security-verified ]] || fail "external approval required"
    [[ "$(certificate_id)" == "$evidence" ]]
    check_public
    challenge_volume remove
    check_source
    check_db
    check_running "$DEPLOY_SHA"
    current=$(binding)
    [[ "$current" == "$identity" && "$(certificate_id)" == "$evidence" ]]
    release_write_state "$state" "$DEPLOY_SHA" "" first
    rm -f "$progress" "$progress.intent" || echo "Release recorded. Inspect leftover progress." >&2
    ;;
esac
