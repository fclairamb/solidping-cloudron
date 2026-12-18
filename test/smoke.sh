#!/bin/sh
# Runs the package the way Cloudron does, without a Cloudron: read-only root
# file system, writable /app/data, /run and /tmp, a PostgreSQL server on a
# private network, the CLOUDRON_* variables of the addons, and NET_RAW (the
# "ping" capability; unprivileged ICMP sockets are turned off, so ping can only
# work through it). Then signs in as the first admin, changes the password,
# runs an ICMP check, restarts the app and signs in again.
#
# Usage: test/smoke.sh [image]   (default: solidping-cloudron:test)

set -eu

IMAGE="${1:-solidping-cloudron:test}"
PREFIX="sp-cloudron-smoke-$$"
NET="$PREFIX"
PG="$PREFIX-pg"
APP="$PREFIX-app"
DATA="$PREFIX-data"
PORT="${SMOKE_PORT:-14000}"
BASE="http://127.0.0.1:$PORT"

cleanup() {
    docker rm -f "$APP" "$PG" >/dev/null 2>&1 || true
    docker volume rm "$DATA" >/dev/null 2>&1 || true
    docker network rm "$NET" >/dev/null 2>&1 || true
}
trap cleanup EXIT

fail() {
    echo "FAIL: $*" >&2
    docker logs "$APP" 2>&1 | tail -50 >&2 || true
    exit 1
}

wait_healthy() {
    i=0
    until curl -fsS "$BASE/api/mgmt/health" >/dev/null 2>&1; do
        i=$((i + 1))
        [ "$i" -lt 60 ] || fail "not healthy after 60 s"
        sleep 1
    done
}

login() {
    curl -fsS -X POST -H 'Content-Type: application/json' \
        -d "{\"org\":\"default\",\"email\":\"admin@solidping.io\",\"password\":\"$1\"}" \
        "$BASE/api/v1/auth/login" | jq -er '.accessToken'
}

start_app() {
    docker run -d --name "$APP" --network "$NET" \
        --read-only --tmpfs /run --tmpfs /tmp -v "$DATA:/app/data" \
        --cap-drop ALL \
        --cap-add CHOWN --cap-add DAC_OVERRIDE --cap-add FOWNER \
        --cap-add SETUID --cap-add SETGID --cap-add NET_RAW \
        --sysctl net.ipv4.ping_group_range="1 0" \
        -p "127.0.0.1:$PORT:4000" \
        -e CLOUDRON=1 \
        -e CLOUDRON_APP_ORIGIN="$BASE" \
        -e CLOUDRON_APP_DOMAIN=127.0.0.1 \
        -e CLOUDRON_POSTGRESQL_URL="postgres://app:secret@$PG:5432/app" \
        "$IMAGE" >/dev/null
}

docker network create "$NET" >/dev/null
docker volume create "$DATA" >/dev/null
docker run -d --name "$PG" --network "$NET" \
    -e POSTGRES_USER=app -e POSTGRES_PASSWORD=secret -e POSTGRES_DB=app \
    postgres:18 >/dev/null
i=0
until docker exec "$PG" pg_isready -U app -d app >/dev/null 2>&1; do
    i=$((i + 1))
    [ "$i" -lt 60 ] || fail "PostgreSQL not ready"
    sleep 1
done

echo "==> First start"
start_app
wait_healthy

PASSWORD=$(docker logs "$APP" 2>&1 | grep "First login: generated" | sed -n "s/.* password=\([^ ]*\).*/\1/p" | head -n 1)
[ -n "$PASSWORD" ] || fail "no First login password in the log"

TOKEN=$(login "$PASSWORD") || fail "first login refused"
curl -fsS -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
    -d "{\"currentPassword\":\"$PASSWORD\",\"newPassword\":\"smoke-test-password\"}" \
    "$BASE/api/v1/auth/change-password" >/dev/null || fail "password change refused"
TOKEN=$(login smoke-test-password) || fail "login with the new password refused"

echo "==> ICMP check (NET_RAW)"
CHECK=$(curl -fsS -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
    -d '{"name":"smoke ping","type":"icmp","period":"00:00:10","config":{"host":"127.0.0.1"}}' \
    "$BASE/api/v1/orgs/default/checks" | jq -er '.uid') || fail "ICMP check not created"
i=0
STATUS=""
while [ "$i" -lt 60 ]; do
    STATUS=$(curl -fsS -H "Authorization: Bearer $TOKEN" \
        "$BASE/api/v1/orgs/default/results?checkUid=$CHECK&limit=1" | jq -r '.data[0].status // empty')
    # A check's first row is "created"; wait for the result of a run.
    case "$STATUS" in "" | created) ;; *) break ;; esac
    i=$((i + 1))
    sleep 1
done
[ "$STATUS" = "up" ] || fail "ICMP check status is '$STATUS', expected 'up'"

echo "==> Restart"
docker rm -f "$APP" >/dev/null
start_app
wait_healthy
login smoke-test-password >/dev/null || fail "login after restart refused (data lost?)"
docker exec "$APP" sh -c 'touch /app/code/x' 2>/dev/null && fail "/app/code is writable"

echo "OK"
