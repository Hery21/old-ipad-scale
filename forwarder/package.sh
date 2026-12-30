#!/usr/bin/env bash
# MoleForward.zip: out/MoleForward.exe with the licences of everything inside it. Run ./build.sh first.
set -euo pipefail
cd "$(dirname "$0")"
{
    printf 'MoleForward contains Go and the libraries below. Not affiliated with Tailscale Inc.\n\n==== Go\n\n'
    cat "$(go env GOROOT)/LICENSE"
    CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go list -deps -f '{{with .Module}}{{if not .Main}}{{.Path}} {{.Version}} {{.Dir}}{{end}}{{end}}' . | sort -u |
        while read -r path version dir; do
            files=$(find "$dir" -maxdepth 1 -type f \( -iname 'licen[sc]e*' -o -iname 'copying*' -o -iname 'notice*' -o -iname 'patents*' \) | sort)
            [ -n "$files" ] || { echo "no licence: $path" >&2; exit 1; }
            printf '\n==== %s %s\n\n' "$path" "$version"
            while read -r file; do cat "$file"; echo; done <<<"$files"
        done
} >out/LICENSES.txt
rm -f MoleForward.zip
python3 -I -c 'import zipfile
with zipfile.ZipFile("MoleForward.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for n in ("MoleForward.exe", "LICENSES.txt"): z.write("out/" + n, n)'
ls -l MoleForward.zip
