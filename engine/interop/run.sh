#!/usr/bin/env bash
# Does our patched engine still talk to the real thing? On this PC: Headscale, a relay (derper) and one Go
# Tailscale peer serving a page; the engine joins and must fetch it. Everything stays on 127.0.0.1 in work/.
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
cargo build --release --locked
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
bin/headscale -c config.yaml serve >headscale.log 2>&1 & pids+=($!)
bin/derper -c state/derper.json -a 127.0.0.1:3340 -http-port -1 -certmode manual -certdir certs -hostname derp.test -stun >derper.log 2>&1 & pids+=($!)
python3 -I -m http.server 8000 --bind 127.0.0.1 -d web >web.log 2>&1 & pids+=($!)
bin/tailscaled --no-logs-no-support --tun=userspace-networking --state=peer/state --socket=peer/sock --port=41642 >peer.log 2>&1 & pids+=($!)
for _ in $(seq 20); do [ -S state/hs.sock ] && [ -S peer/sock ] && break; sleep 0.5; done
bin/headscale -c config.yaml users create test >/dev/null 2>&1
TS_AUTH_KEY=$(bin/headscale -c config.yaml preauthkeys create -u 1 --reusable 2>/dev/null | tail -1 | tr -d '[:space:]')
export TS_AUTH_KEY
bin/tailscale --socket=peer/sock up --login-server=http://127.0.0.1:8080 --auth-key="$TS_AUTH_KEY" --hostname=go-peer
timeout 60 ../target/release/interop state/engine.json http://127.0.0.1:8080 "$(bin/tailscale --socket=peer/sock ip -4):8000"
bin/tailscale --socket=peer/sock status
echo PASS
