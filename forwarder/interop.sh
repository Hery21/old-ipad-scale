#!/usr/bin/env bash
# MoleForward against the real thing, on this PC: Headscale, a relay (derper) and a Go Tailscale peer whose port 3389
# echoes. It signs in with a link, writes its own list, passes 4 MB both ways, and must do it again after a restart.
# This runs the Linux build. Wine cannot run the .exe: it lacks network calls that Tailscale needs. Needs go, openssl, python3.
set -euo pipefail
cd "$(dirname "$0")"
HEADSCALE=v0.29.9 TAILSCALE=v1.106.8
export CGO_ENABLED=0
out=$PWD/out && mkdir -p out/bin
module() { go mod download -json "$1" | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["Dir"])'; }
if [ ! -x out/bin/derper ]; then
    (cd "$(module github.com/juanfont/headscale@$HEADSCALE)" && go build -o "$out/bin/" ./cmd/headscale)
    (cd "$(module tailscale.com@$TAILSCALE)" && go build -o "$out/bin/" ./cmd/{tailscale,tailscaled,derper})
fi
go build -o out/MoleForward .
work=$(mktemp -d); mkdir "$work/certs"; cd "$work"
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null; rm -rf "$work"' EXIT
fail() { echo "FAIL: $*"; tail -n 30 forward.log; exit 1; }
wait_for() { # seconds, description, command...
    local n=$(($1 * 2)) what=$2; shift 2
    for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && { echo "ok: $what"; return; }; sleep 0.5; done
    fail "$what"
}
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 30 -subj /CN=derp.test \
    -addext subjectAltName=DNS:derp.test -keyout certs/derp.test.key -out certs/derp.test.crt 2>/dev/null
cat >derp.yaml <<Y
regions:
  900:
    regionid: 900
    regioncode: local
    regionname: local
    nodes: [{name: 900a, regionid: 900, hostname: derp.test, ipv4: 127.0.0.1, stunport: 3478, derpport: 3340, insecurefortests: true}]
Y
cat >config.yaml <<Y
server_url: http://127.0.0.1:8080
listen_addr: 127.0.0.1:8080
metrics_listen_addr: ""
grpc_listen_addr: 127.0.0.1:50443
noise: {private_key_path: $work/noise.key}
prefixes: {v4: 100.64.0.0/10, v6: "fd7a:115c:a1e0::/48", allocation: sequential}
derp: {server: {enabled: false}, urls: [], paths: [$work/derp.yaml], auto_update_enabled: false}
disable_check_updates: true
database: {type: sqlite, sqlite: {path: $work/db.sqlite}}
dns: {magic_dns: false, base_domain: tail.test, override_local_dns: false, nameservers: {global: []}}
unix_socket: $work/hs.sock
Y
headscale() { "$out/bin/headscale" -c config.yaml "$@"; }
"$out/bin/headscale" -c config.yaml serve >headscale.log 2>&1 & pids+=($!)
"$out/bin/derper" -c derper.json -a 127.0.0.1:3340 -http-port -1 -certmode manual -certdir certs -hostname derp.test -stun >derper.log 2>&1 & pids+=($!)
python3 -I "$out/../../engine/interop/echo.py" serve 3389 >echo.log 2>&1 & pids+=($!)
wait_for 20 "headscale is up" headscale users create test
key=$(headscale preauthkeys create -u 1 --reusable 2>/dev/null | tail -1 | tr -d '[:space:]')
"$out/bin/tailscaled" --no-logs-no-support --tun=userspace-networking --statedir=peer --socket=sock --port=41642 >peer.log 2>&1 & pids+=($!)
wait_for 30 "the peer joined" "$out/bin/tailscale" --socket=sock up --login-server=http://127.0.0.1:8080 --auth-key="$key" --hostname=peer

start() { "$out/MoleForward" -server http://127.0.0.1:8080 -dir state -list list.txt </dev/null >forward.log 2>&1 & forward=$!; pids+=($forward); }
echoes() { python3 -I "$out/../../engine/interop/echo.py" "$@"; }
start
wait_for 60 "a sign-in link" grep -q /register/ forward.log
id=$(grep -o '/register/[^[:space:]]*' forward.log | head -1 | sed 's|/register/||')
headscale auth register --user test --auth-id "$id" >/dev/null 2>&1 || fail "register"
wait_for 60 "signed in" grep -q 'Ready' forward.log
grep -q '^3390 peer.tail.test' list.txt && echo "ok: it wrote its list" || fail "list: $(cat list.txt)"
wait_for 60 "4 MB both ways through port 3390" echoes check 3390
kill $forward; wait $forward 2>/dev/null || true
wait_for 20 "stopped" bash -c '! (exec 3<>/dev/tcp/127.0.0.1/3390)'
start
wait_for 60 "again after a restart" echoes check 3390
! grep -q /register/ forward.log || fail "asked to sign in again"
echo "ok: no second sign-in"
