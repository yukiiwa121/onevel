#!/usr/bin/env bash

CURRENT_RELEASE=""
PREVIOUS_RELEASE=""

release_is_valid_sha() {
  [[ "$1" =~ ^[[:xdigit:]]{40,64}$ ]]
}

release_read_state() {
  local state_file="$1"
  local key value
  local current_seen=false
  local previous_seen=false

  if [[ ! -e "$state_file" ]]; then
    return
  fi
  if [[ ! -f "$state_file" ]]; then
    echo "Release state is not a regular file: $state_file" >&2
    return 1
  fi

  while IFS='=' read -r key value; do
    case "$key" in
      current)
        if [[ "$current_seen" == true ]]; then
          echo "Duplicate current release in $state_file." >&2
          return 1
        fi
        CURRENT_RELEASE="$value"
        current_seen=true
        ;;
      previous)
        if [[ "$previous_seen" == true ]]; then
          echo "Duplicate previous release in $state_file." >&2
          return 1
        fi
        PREVIOUS_RELEASE="$value"
        previous_seen=true
        ;;
      *)
        echo "Unexpected entry in release state: $key" >&2
        return 1
        ;;
    esac
  done < "$state_file"

  if [[ "$current_seen" != true || "$previous_seen" != true ]] ||
    ! release_is_valid_sha "$CURRENT_RELEASE" ||
    { [[ -n "$PREVIOUS_RELEASE" ]] && ! release_is_valid_sha "$PREVIOUS_RELEASE"; }; then
    echo "Invalid release state in $state_file." >&2
    return 1
  fi
}

release_require_images() {
  local release="$1"

  for service in web nginx; do
    if ! docker image inspect "onevel/$service:$release" >/dev/null 2>&1; then
      echo "Required rollback image is missing: onevel/$service:$release" >&2
      return 1
    fi
  done
}

release_running_status() {
  local project="$1"
  local web_container nginx_container web_image nginx_image
  local web_release nginx_release

  RUNNING_RELEASE=""
  RUNNING_STATE="none"
  web_container="$(docker ps --quiet \
    --filter "label=com.docker.compose.project=$project" \
    --filter "label=com.docker.compose.service=web")"
  nginx_container="$(docker ps --quiet \
    --filter "label=com.docker.compose.project=$project" \
    --filter "label=com.docker.compose.service=nginx")"

  if [[ -z "$web_container" && -z "$nginx_container" ]]; then
    return
  fi
  if [[ -z "$web_container" || -z "$nginx_container" ]]; then
    RUNNING_STATE="mixed"
    return
  fi

  web_image="$(docker inspect --format '{{.Config.Image}}' "$web_container")"
  nginx_image="$(docker inspect --format '{{.Config.Image}}' "$nginx_container")"
  if [[ "$web_image" =~ ^onevel/web:([[:xdigit:]]{40,64})$ ]]; then
    web_release="${BASH_REMATCH[1]}"
  else
    RUNNING_STATE="mixed"
    return
  fi
  if [[ "$nginx_image" =~ ^onevel/nginx:([[:xdigit:]]{40,64})$ ]]; then
    nginx_release="${BASH_REMATCH[1]}"
  else
    RUNNING_STATE="mixed"
    return
  fi
  if [[ "$web_release" == "$nginx_release" ]]; then
    RUNNING_RELEASE="$web_release"
    RUNNING_STATE="consistent"
    return
  fi

  RUNNING_STATE="mixed"
}

release_detect_running() {
  local project="$1"
  local recorded_release="$2"
  release_running_status "$project"

  if [[ "$RUNNING_STATE" == "none" ]]; then
    return
  fi
  if [[ "$RUNNING_STATE" != "consistent" ]]; then
    echo "Only one of the web/nginx containers is running; inspect the deployment before continuing." >&2
    return 1
  fi

  if [[ -n "$recorded_release" && "$RUNNING_RELEASE" != "$recorded_release" ]]; then
    echo "Running image release does not match the recorded successful release." >&2
    return 1
  fi
  if [[ -z "$recorded_release" ]]; then
    echo "Running services have no successful release. Inspect before using resume-first.sh." >&2
    return 1
  fi
}

release_write_state() {
  local state_file="$1"
  local current="$2"
  local previous="$3"
  local temporary_file

  if ! release_is_valid_sha "$current" ||
    { [[ -n "$previous" ]] && ! release_is_valid_sha "$previous"; }; then
    echo "Refusing to write invalid release state." >&2
    return 1
  fi

  temporary_file="$(mktemp "${state_file}.XXXXXX")"
  chmod 600 "$temporary_file"
  {
    printf 'current=%s\n' "$current"
    printf 'previous=%s\n' "$previous"
  } > "$temporary_file"
  if [[ "${4:-}" == first ]]; then
    # Publish atomically without overwriting a concurrent first success.
    if ! ln -T "$temporary_file" "$state_file"; then
      rm -f "$temporary_file"
      return 1
    fi
    rm -f "$temporary_file"
  else
    mv -f "$temporary_file" "$state_file"
  fi
}

release_check_public_routes() {
  local app_host="$1"
  local status location attempt
  local probe_path="/release-check?probe=onevel"

  for attempt in $(seq 1 30); do
    status="$(curl --silent --show-error --output /dev/null \
      --write-out '%{http_code}' --max-time 10 "https://${app_host}/up" 2>/dev/null || true)"
    if [[ "$status" == "200" ]]; then
      break
    fi
    if [[ "$attempt" == "30" ]]; then
      echo "HTTPS health check failed at https://${app_host}/up." >&2
      return 1
    fi
    sleep 5
  done

  for url in \
    "http://${app_host}${probe_path}" \
    "http://www.${app_host}${probe_path}" \
    "https://www.${app_host}${probe_path}"; do
    status="$(curl --silent --show-error --output /dev/null \
      --write-out '%{http_code}' --max-time 10 "$url" 2>/dev/null || true)"
    location="$(curl --silent --show-error --head --output /dev/null \
      --write-out '%{redirect_url}' --max-time 10 "$url" 2>/dev/null || true)"
    if [[ "$status" != "301" || "$location" != "https://${app_host}${probe_path}" ]]; then
      echo "Canonical redirect check failed for $url." >&2
      return 1
    fi
  done
}

release_obtain_certificate() {
  local extra=()
  if [[ "${1:-}" == resume ]]; then extra=(--no-deps); fi
  "${COMPOSE[@]}" run --rm "${extra[@]}" certbot certonly \
    --webroot \
    --webroot-path /var/www/certbot \
    --cert-name "$APP_HOST" \
    --expand \
    --domain "$APP_HOST" \
    --domain "www.$APP_HOST" \
    --email "$LETSENCRYPT_EMAIL" \
    --agree-tos \
    --non-interactive
}
