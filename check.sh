#!/usr/bin/env bash
# Everything that can be checked on the PC and is quick. Run before a commit.
# After an engine change also run engine/build.sh first, and engine/interop/run.sh.
set -euo pipefail
cd "$(dirname "$0")"
format=${THEOS:-$HOME/theos}/toolchain/linux/iphone/bin/clang-format
"$format" --dry-run -Werror app/*/*.[mh]
make -s -C app/Tests
app/Tests/build/tests guide | diff - docs/guide.md || { echo "Run: app/Tests/build/tests guide > docs/guide.md"; exit 1; }
(cd engine && cargo test --quiet --lib)
(cd forwarder && test -z "$(gofmt -l .)" && go vet . && go test .)
if [ -f engine/out/scale-probe ]; then python3 engine/emulate.py; else echo "skipped: the emulator (no engine/out)"; fi
echo "All checks passed"
