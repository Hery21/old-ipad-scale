#!/usr/bin/env bash
# Download the crates we change, check their hashes and apply patches/*.patch into vendor/.
set -euo pipefail
cd "$(dirname "$0")"
get() { # name version sha256
    curl -fsSL "https://static.crates.io/crates/$1/$1-$2.crate" -o vendor/crate
    echo "$3  vendor/crate" | sha256sum -c --quiet
    tar xzf vendor/crate -C vendor && mv "vendor/$1-$2" "vendor/$1"
    patch -s -p1 -d "vendor/$1" <"patches/$1.patch"
}
rm -rf vendor && mkdir vendor
get ring 0.17.14 a4689e6c2294d81e88dc6261c768b63bc4fcdb852be6d1352498b114f61383b7
get ts_tunnel 0.8.1 79a6eb8014b0f844f8cbf701b1f6e2814830f3f13beb43204f2e01ac580705d9
get ts_tls_util 0.8.1 4465a06a0d2274b3e0cd17f55ffc30441af52a5b0f985fc4ea78302a368432cf
get ts_netmon 0.8.1 af7cdc990c1bc07cfbec12c409758d713ca6123f6b790854e76fc590267c6416
get ts_runtime 0.8.1 92fa818c20bf8e469031ffa77e5f23a0e3e0cc28e9140a0c9de51492db522476
get tailscale 0.8.1 d24ff7bfeedaf9bf8c3b198a9d306843f939df610bbc8c6b97d104a7c4f7a6da
rm vendor/crate
# ring ships the generators for Apple's 32-bit assembly, but not their output.
cd vendor/ring
for f in $(grep -oE 'crypto/[^"]*(armv4|armv7)[^"]*\.pl' build.rs); do
    perl "$f" ios32 "pregenerated/$(basename "$f" .pl)-ios32.S"
done
