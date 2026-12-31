#!/bin/sh
# Builds the WASM app and assembles spikes/web-host/dist.
set -eu
cd "$(dirname "$0")"
rm -rf dist
mkdir -p dist
(cd ../.. && blood build web --cdylib --target wasm32-unknown-unknown -o spikes/web-host/dist/surface.wasm)
cache=${XDG_CACHE_HOME:-$HOME/.cache}/blood/v1/pkgs
host=$(dirname "$(find "$cache" -path '*/js/host.js' | head -n 1)")
shader=$(find "$cache" -name shaders.wgsl.inc -path '*linux*' | head -n 1)
for file in abi.js trap.js host.js window.js render.js editor.js; do
    cp "$host/$file" dist/
done
cp "$shader" dist/ui.wgsl
chmod u+w dist/*
node patch.mjs dist
cp index.html bridge.js dist/
