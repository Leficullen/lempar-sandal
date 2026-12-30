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
  "$root/client/web/film.js" "$root/client/web/font.woff2" "$root/client/web/film.jpg" "$root/client/web/title.jpg" \
  "$root/client/web/sandal.webp" "$root/client/web/plak.webp" \
  "$root/client/web/licenses.txt" "$root/client/web/manifest.json" \
  "$root/client/web/icon-192.png" "$root/client/web/icon-512.png" \
  "$root/client/web/og.jpg" "$out/"
# The export always says the page is in English.
sed 's/<html lang="en">/<html lang="id">/' "$out/index.html" >"$out/index.tmp"
mv "$out/index.tmp" "$out/index.html"
test -f "$out/index.html" && test -f "$out/index.wasm"
echo "Built $out"
