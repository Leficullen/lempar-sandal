#!/bin/sh
# Builds the browser version into build/web.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/build/web"
rm -rf "$out"
mkdir -p "$out"
"${GODOT:-godot}" --headless --path "$root/client" --import >/dev/null
"${GODOT:-godot}" --headless --path "$root/client" --export-release Web "$out/index.html"
(cd "$root/server" && GOOS=js GOARCH=wasm go build -ldflags="-s -w" -o "$out/lempar.wasm" ./cmd/wasm)
cp "$(go env GOROOT)/lib/wasm/wasm_exec.js" "$root/client/web/boot.js" \
  "$root/client/web/licenses.txt" "$out/"
test -f "$out/index.html" && test -f "$out/index.wasm"
echo "Built $out"
