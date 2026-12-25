#!/usr/bin/env bash
# Usage: healthcheck.sh <port> [tries]
set -u

port="${1:?port is required}"
tries="${2:-15}"

for i in $(seq 1 "$tries"); do
  if python3 - "$port" <<'PY'
import sys
import urllib.request

port = sys.argv[1]
try:
    with urllib.request.urlopen(f"http://127.0.0.1:{port}/health", timeout=2) as res:
        sys.exit(0 if res.status == 200 else 1)
except Exception:
    sys.exit(1)
PY
  then
    echo "port $port is healthy"
    exit 0
  fi
  sleep 1
done

echo "port $port did not become healthy" >&2
exit 1
