#!/bin/sh
# Builds the WASM app and assembles the static site in the given directory.
set -eu
out=${1:?usage: build.sh OUTPUT_DIR}
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
out=$(cd "$out" && pwd)
(cd "$here/.." && blood build web --cdylib --target wasm32-unknown-unknown -o "$out/surface.wasm")
cache=${XDG_CACHE_HOME:-$HOME/.cache}/blood/v1/pkgs
host=$(dirname "$(find "$cache" -path '*/js/host.js' | head -n 1)")
shader=$(find "$cache" -name shaders.wgsl.inc -path '*linux*' | head -n 1)
for file in abi.js trap.js host.js window.js render.js editor.js; do
    cp "$host/$file" "$out/"
done
cp "$shader" "$out/ui.wgsl"
chmod u+w "$out"/*
node "$here/patch.mjs" "$out"
cp "$here/index.html" "$here/bridge.js" "$out/"
# Blood's cached files are private to the builder; the web server runs as another user.
chmod 644 "$out"/*
