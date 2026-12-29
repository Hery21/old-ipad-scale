#!/usr/bin/env bash
# Build the Tailscale engine for the iPad 3: out/libscale_engine.a (armv7), and link out/scale-probe to prove it links.
# Needs: rustup, perl, clang, and the iOS 9.3 SDK with the two fixes in docs/research.md.
#   SDK=...   default $THEOS/sdks/iPhoneOS9.3.sdk
#   CLANG=... default clang        LD=...  an ld64 that knows armv7 (Theos has one)
set -euo pipefail
cd "$(dirname "$0")"
export THEOS=${THEOS:-$HOME/theos}
export SDK=${SDK:-$THEOS/sdks/iPhoneOS9.3.sdk} CLANG=${CLANG:-clang}
LD=${LD:-$THEOS/toolchain/linux/iphone/bin/ld}
RUST=nightly-2026-12-25
[ -d "$SDK" ] || { echo "SDK not found: $SDK" >&2; exit 1; }
rustup toolchain list | grep -q "^$RUST" || rustup toolchain install "$RUST" --profile minimal -c rust-src
[ -d vendor/ts_tls_util ] || ./vendor.sh

export CC_armv7_apple_ios=$PWD/cc.sh AR_armv7_apple_ios=${AR:-llvm-ar} SDKROOT=$SDK
# rustc refuses less than 10.0. shim.c has what is newer than 9, and the link below is for 9.0.
export IPHONEOS_DEPLOYMENT_TARGET=10.0
# With mio's usual way to wake its thread, kqueue user events, the engine hangs on iOS 9.3.6 at the first thing that waits for
# a helper thread. With a pipe it does not. See docs/research.md: the exact cause is not known.
export RUSTFLAGS="--cfg mio_unsupported_force_waker_pipe"
cargo "+$RUST" build --locked --release -Zbuild-std=std,panic_unwind -Zjson-target-spec --target armv7-apple-ios.json
mkdir -p out && rm -f out/*
for f in shim.c probe/main.c; do ./cc.sh -Os -Wall -Werror -c "$f" -o "out/$(basename "$f" .c).o"; done
cp target/armv7-apple-ios/release/libscale_engine.a out/
"$AR_armv7_apple_ios" rs out/libscale_engine.a out/shim.o 2>/dev/null

"$LD" -arch armv7 -platform_version ios 9.0 9.3 -syslibroot "$SDK" -dead_strip -x -o out/scale-probe \
    out/main.o out/libscale_engine.a -framework CoreFoundation -framework Security \
    -lSystem -lresolv -liconv 2>&1 | grep -vE 'built for (iOS Simulator|newer iOS)' || true
file out/scale-probe | grep 'Mach-O armv7'
