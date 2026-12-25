#!/bin/sh
exec "$CLANG" --target=armv7-apple-ios9.0 -isysroot "$SDK" -mcpu=cortex-a9 -mfpu=neon -Wno-unused-command-line-argument "$@"
