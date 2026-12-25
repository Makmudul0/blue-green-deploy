#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
. scripts/common.sh

echo "active: $(active_color)"
for color in blue green; do
  port="$(port_for "$color")"
  version="$(cat "$RUNTIME/$color.version" 2>/dev/null || echo none)"
  if is_running "$color"; then
    state="running"
  else
    state="stopped"
  fi
  echo "$color: $state on port $port, version $version"
done
