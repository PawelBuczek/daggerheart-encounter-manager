#!/bin/sh
# Builds both halves of the spike and serves them on http://localhost:8080.
set -eu
cd /work
blood build api.main -o /tmp/api
sh spikes/web-host/build.sh
/tmp/api &
exec node spikes/web-host/serve.mjs
