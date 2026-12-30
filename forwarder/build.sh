#!/usr/bin/env bash
# MoleForward.exe for 64-bit Windows, in out/. Needs only Go.
set -euo pipefail
cd "$(dirname "$0")"
go vet . && go test .
CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -trimpath -ldflags "-s -w" -o out/MoleForward.exe .
ls -l out/MoleForward.exe
