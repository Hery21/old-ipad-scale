#!/usr/bin/env bash
# Does our patched engine still talk to the real thing? On this PC: Headscale, a relay (derper) and one Go
# Tailscale peer serving a page; the engine signs in with a link, fetches the page through its proxy, and must
# do it again after Headscale was restarted. Everything stays on 127.0.0.1 in work/.
# First run downloads and builds the Go programs. Needs go, rustup, openssl, python3. Run ../vendor.sh first.
set -euo pipefail
cd "$(dirname "$0")"
HEADSCALE=v0.29.9 TAILSCALE=v1.106.5
mkdir -p work/{bin,certs,web,peer} && work=$PWD/work
module() { go mod download -json "$1" | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["Dir"])'; }
if [ ! -x work/bin/derper ]; then
    (cd "$(module github.com/juanfont/headscale@$HEADSCALE)" && CGO_ENABLED=0 go build -o "$work/bin/" ./cmd/headscale)
    (cd "$(module tailscale.com@$TAILSCALE)" && CGO_ENABLED=0 go build -o "$work/bin/" ./cmd/{tailscale,tailscaled,derper})
fi
# TARGET=i686-unknown-linux-gnu tests a 32-bit engine, like the iPad's. Needs gcc-multilib and that rustup target.
target=${TARGET:-$(rustc -vV | sed -n "s/host: //p")}
cargo build --release --locked --target "$target"
cd work
rm -rf state peer && mkdir state peer && echo 'hello from the Go peer' >web/index.html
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
noise: {private_key_path: $work/state/noise.key}
prefixes: {v4: 100.64.0.0/10, v6: "fd7a:115c:a1e0::/48", allocation: sequential}
derp: {server: {enabled: false}, urls: [], paths: [$work/derp.yaml], auto_update_enabled: false}
disable_check_updates: true
database: {type: sqlite, sqlite: {path: $work/state/db.sqlite}}
dns: {magic_dns: false, base_domain: tail.test, override_local_dns: false, nameservers: {global: []}}
unix_socket: $work/state/hs.sock
Y
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true' EXIT
fail() { echo "FAIL: $*"; tail -n 20 engine.log; tail -n 20 engine.err; exit 1; }
wait_for() { # seconds, description, command...
    local n=$(($1 * 2)) what=$2; shift 2
    for _ in $(seq "$n"); do "$@" >/dev/null 2>&1 && { echo "ok: $what"; return; }; sleep 0.5; done
    fail "$what"
}
last_state() { tail -1 engine.log | grep -q "\"state\":\"$1\""; }
page() { curl -s --noproxy '' -m 5 -x http://127.0.0.1:18055 "$@" | grep 'hello from the Go peer'; }
headscale() { bin/headscale -c config.yaml "$@"; }
serve() { bin/headscale -c config.yaml serve >>headscale.log 2>&1 & control=$!; pids+=($control); }

serve
bin/derper -c state/derper.json -a 127.0.0.1:3340 -http-port -1 -certmode manual -certdir certs -hostname derp.test -stun >derper.log 2>&1 & pids+=($!)
python3 -I -m http.server 8000 --bind 127.0.0.1 -d web >web.log 2>&1 & pids+=($!)
python3 -I ../echo.py serve 8001 >echo.log 2>&1 & pids+=($!)
bin/tailscaled --no-logs-no-support --tun=userspace-networking --state=peer/state --socket=peer/sock --port=41642 >peer.log 2>&1 & go_peer=$!; pids+=($go_peer)
wait_for 10 "servers are up" test -S state/hs.sock -a -S peer/sock
headscale users create test >/dev/null 2>&1
key=$(headscale preauthkeys create -u 1 --reusable 2>/dev/null | tail -1 | tr -d '[:space:]')
bin/tailscale --socket=peer/sock up --login-server=http://127.0.0.1:8080 --auth-key="$key" --hostname=go-peer
peer=$(bin/tailscale --socket=peer/sock ip -4)

"../target/$target/release/interop" "{\"key_file\": \"$work/state/engine.json\", \"control_url\": \"http://127.0.0.1:8080\",
    \"hostname\": \"engine-under-test\", \"auth_key\": null, \"proxy_port\": 18055,
    \"bridges\": [{\"port\": 13390, \"host\": \"go-peer\", \"to\": 8001}, {\"port\": 13391, \"host\": \"nobody\", \"to\": 8001}]}" >engine.log 2>engine.err & pids+=($!)
wait_for 15 "asks for a login" last_state needs_login
id=$(grep -oE '"login_url":"[^"]+' engine.log | tail -1 | sed 's#.*/##')
headscale auth register --user test --auth-id "$id" >/dev/null 2>register.err || { cat register.err; fail register; }
wait_for 30 "running after the login" last_state running
wait_for 10 "lists the peer as online" grep -q '"name":"go-peer","online":true' engine.log
wait_for 40 "page by name" page http://go-peer:8000/
page "http://$peer:8000/" >/dev/null && echo "ok: page by address" || fail "page by address"
page -p "http://$peer:8000/" >/dev/null && echo "ok: page through CONNECT" || fail CONNECT
curl -s --noproxy '' http://127.0.0.1:18055/proxy.pac | grep -q '"go-peer":true' && echo "ok: proxy.pac" || fail proxy.pac
curl -s --noproxy '' -x http://127.0.0.1:18055 http://127.0.0.1:8000/ | grep -q hello && echo "ok: outside the tailnet" || fail outside
python3 -I ../echo.py check 13390 && echo "ok: 4 MB through the bridge, both ways at once" || fail bridge
python3 -I ../echo.py closed 13391 && echo "ok: a bridge to nobody just closes" || fail 'bridge to nobody'
bin/tailscale --socket=peer/sock status | grep engine-under-test

kill $control; wait $control 2>/dev/null || true
wait_for 60 "notices that control is gone" last_state connecting
serve
wait_for 90 "running again" last_state running
wait_for 40 "page again" page http://go-peer:8000/
python3 -I ../echo.py check 13390 && echo "ok: the bridge again" || fail "bridge again"

kill $go_peer
wait_for 60 "says when the peer was last seen" bash -c 'tail -1 engine.log | grep -E "\"last_seen\":1[0-9]{9},\"name\":\"go-peer\",\"online\":false"'
echo PASS
