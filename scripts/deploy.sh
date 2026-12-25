#!/usr/bin/env bash
# Usage: deploy.sh <version>
# Starts the new version on the idle color, checks its health and only
# then switches traffic to it. The old color keeps running so rollback
# is just a switch back.
set -eu
cd "$(dirname "$0")/.."
. scripts/common.sh

version="${1:?version is required, for example v2}"
current="$(active_color)"

if [ "$current" = "none" ]; then
  target="blue"
else
  target="$(other_color "$current")"
fi
port="$(port_for "$target")"

echo "current: $current, deploying $version to $target on port $port"

stop_color "$target"
APP_COLOR="$target" APP_VERSION="$version" PORT="$port" \
  nohup python3 app/app.py > "$RUNTIME/$target.log" 2>&1 &
echo $! > "$RUNTIME/$target.pid"

if ! scripts/healthcheck.sh "$port"; then
  echo "new version is not healthy, keeping $current live" >&2
  stop_color "$target"
  rm -f "$RUNTIME/$target.version"
  exit 1
fi
echo "$version" > "$RUNTIME/$target.version"

write_upstream "$target"
echo "$target" > "$RUNTIME/active"
echo "traffic switched to $target ($version)"
