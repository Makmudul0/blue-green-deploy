#!/usr/bin/env bash
# Shared settings for the deploy scripts. Sourced, not run directly.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME="${RUNTIME_DIR:-$ROOT/runtime}"
BLUE_PORT="${BLUE_PORT:-8081}"
GREEN_PORT="${GREEN_PORT:-8082}"

mkdir -p "$RUNTIME"

port_for() {
  if [ "$1" = "blue" ]; then
    echo "$BLUE_PORT"
  else
    echo "$GREEN_PORT"
  fi
}

other_color() {
  if [ "$1" = "blue" ]; then
    echo "green"
  else
    echo "blue"
  fi
}

active_color() {
  if [ -f "$RUNTIME/active" ]; then
    cat "$RUNTIME/active"
  else
    echo "none"
  fi
}

# Point nginx at one color. On a real server this file sits in the nginx
# conf folder and nginx is reloaded after the switch.
write_upstream() {
  local color="$1"
  local port
  port="$(port_for "$color")"
  cat > "$RUNTIME/upstream.conf" <<EOF
upstream app_backend {
    server 127.0.0.1:$port;
}
EOF
  if [ -n "${NGINX_UPSTREAM_FILE:-}" ]; then
    cp "$RUNTIME/upstream.conf" "$NGINX_UPSTREAM_FILE"
  fi
  if [ -n "${NGINX_RELOAD_CMD:-}" ]; then
    eval "$NGINX_RELOAD_CMD"
  fi
}

is_running() {
  local color="$1"
  local pid_file="$RUNTIME/$color.pid"
  [ -f "$pid_file" ] && kill -0 "$(cat "$pid_file")" 2>/dev/null
}

stop_color() {
  local color="$1"
  local pid_file="$RUNTIME/$color.pid"
  if is_running "$color"; then
    kill "$(cat "$pid_file")" 2>/dev/null || true
  fi
  rm -f "$pid_file"
}
