#!/usr/bin/env bash
# Build the app and install it on the iPad over USB. The iPad must be jailbroken (Carbon, after every reboot).
set -euo pipefail
cd "$(dirname "$0")"
export THEOS=${THEOS:-$HOME/theos}
[ -f engine/out/libscale_engine.a ] || engine/build.sh
rm -f packages/*.ipa
make clean package
ideviceinstaller install packages/*.ipa
echo "Its log: idevicesyslog --syslog-relay -m 'SC '"
