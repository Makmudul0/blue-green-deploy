# Blue Green Deploy

Small blue green deploy setup for one server. Two copies of the app run on two ports. Only one copy takes traffic at a time. A new version starts on the idle copy and traffic moves only after the health check passes. If the new version is broken, the old copy stays live.

## How it works

Blue runs on port 8081 and green runs on port 8082. The deploy script reads which color is live, starts the new version on the other color, waits for the health endpoint and then rewrites the nginx upstream file. The old copy keeps running, so rollback is just a switch back after one more health check.

State lives in the runtime folder. It holds the live color, the pid and version of each color, the logs and the generated upstream file.

## Files

- `app/app.py` is a small sample app using only the Python standard library. It serves `/` and `/health` and reports its color and version.
- `scripts/deploy.sh` starts a new version on the idle color and switches traffic after the health check.
- `scripts/rollback.sh` switches traffic back to the other color.
- `scripts/status.sh` shows which color is live and which version each color runs.
- `scripts/healthcheck.sh` waits until a port answers the health endpoint.
- `nginx/app.conf` is an example nginx site that proxies to the generated upstream.
- `tests/test_deploy.sh` runs the whole flow locally on throwaway ports.

## Run it locally

```bash
./scripts/deploy.sh v1
./scripts/status.sh
curl http://127.0.0.1:8081/
./scripts/deploy.sh v2
./scripts/rollback.sh
./scripts/status.sh
```

The first deploy goes to blue. The second deploy goes to green. Rollback moves traffic back to blue with v1 still running there.

To see a bad release get rejected, deploy with the health endpoint forced to fail:

```bash
HEALTH_FAIL=1 ./scripts/deploy.sh v3
```

The script stops the broken copy and the live color does not change.

## Use with nginx

Copy `nginx/app.conf` to your nginx sites folder and let the deploy script write the upstream file where nginx can read it:

```bash
NGINX_UPSTREAM_FILE=/etc/nginx/conf.d/upstream.conf NGINX_RELOAD_CMD="nginx -t && systemctl reload nginx" ./scripts/deploy.sh v2
```

Ports can be changed with the BLUE_PORT and GREEN_PORT variables. The runtime folder can be moved with RUNTIME_DIR.

## Test

```bash
bash tests/test_deploy.sh
```

The test deploys v1, deploys v2, rolls back to v1 and then tries a broken v3 to confirm it never takes traffic.

## Notes

The main lesson for me was the order of steps. Start first, check health second and switch last. My first version wrote the version file before the health check, so status showed a failed release as if it was installed. Now the version file is written only after the health check passes and it is removed when a release fails.

This setup suits one server with a small app. A bigger setup would run each color in a container and let the load balancer do the switch, but the idea stays the same.
