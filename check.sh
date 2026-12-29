#!/usr/bin/env bash
# Everything that can be checked on the PC and is quick. Run before a commit.
# After an engine change also run engine/build.sh first, and engine/interop/run.sh.
set -euo pipefail
cd "$(dirname "$0")"
format=${THEOS:-$HOME/theos}/toolchain/linux/iphone/bin/clang-format
"$format" --dry-run -Werror app/*/*.[mh]
make -s -C app/Tests
app/Tests/build/tests guide | diff - docs/guide.md || { echo "Run: app/Tests/build/tests guide > docs/guide.md"; exit 1; }
gcc -DPC_TEST -O2 -fno-strict-aliasing -pthread engine/cond.c -o app/Tests/build/cond && app/Tests/build/cond
(cd engine && cargo test --quiet --lib)
if [ -f engine/out/scale-probe ]; then python3 engine/emulate.py; else echo "skipped: the emulator (no engine/out)"; fi
echo "All checks passed"
