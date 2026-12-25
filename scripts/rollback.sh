#!/usr/bin/env bash
# Switch traffic back to the other color if it is still running and healthy.
set -eu
cd "$(dirname "$0")/.."
. scripts/common.sh

current="$(active_color)"
if [ "$current" = "none" ]; then
  echo "nothing is deployed yet" >&2
  exit 1
fi

target="$(other_color "$current")"
port="$(port_for "$target")"

if ! is_running "$target"; then
  echo "$target is not running, cannot roll back" >&2
  exit 1
fi

scripts/healthcheck.sh "$port" 5
write_upstream "$target"
echo "$target" > "$RUNTIME/active"
version="$(cat "$RUNTIME/$target.version" 2>/dev/null || echo unknown)"
echo "rolled back to $target ($version)"
