#!/usr/bin/env bash
# Local test with throwaway ports. Run from the repo root: bash tests/test_deploy.sh
set -eu
cd "$(dirname "$0")/.."

export RUNTIME_DIR="$(mktemp -d)"
export BLUE_PORT=18081
export GREEN_PORT=18082

cleanup() {
  for color in blue green; do
    if [ -f "$RUNTIME_DIR/$color.pid" ]; then
      kill "$(cat "$RUNTIME_DIR/$color.pid")" 2>/dev/null || true
    fi
  done
  rm -rf "$RUNTIME_DIR"
}
trap cleanup EXIT

check() {
  # check <expected active> <expected version on the live port>
  active="$(cat "$RUNTIME_DIR/active")"
  if [ "$active" != "$1" ]; then
    echo "FAIL: active is $active, expected $1" >&2
    exit 1
  fi
  if [ "$active" = "blue" ]; then port=$BLUE_PORT; else port=$GREEN_PORT; fi
  body="$(python3 -c "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:$port/').read().decode())")"
  case "$body" in
    *'"version": "'"$2"'"'*) ;;
    *) echo "FAIL: live body is $body, expected version $2" >&2; exit 1 ;;
  esac
  echo "ok: $active is live with $2"
}

./scripts/deploy.sh v1
check blue v1
grep -q "127.0.0.1:$BLUE_PORT" "$RUNTIME_DIR/upstream.conf"

./scripts/deploy.sh v2
check green v2
grep -q "127.0.0.1:$GREEN_PORT" "$RUNTIME_DIR/upstream.conf"

./scripts/rollback.sh
check blue v1

# A release with a failing health endpoint must never take traffic.
if HEALTH_FAIL=1 ./scripts/deploy.sh v3; then
  echo "FAIL: broken release was deployed" >&2
  exit 1
fi
check blue v1

./scripts/status.sh
echo "all tests passed"
