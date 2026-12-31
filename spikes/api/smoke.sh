#!/bin/sh
# Starts the API spike, checks every endpoint against PostgreSQL, then stops it.
set -u
cd /work
blood build api.main -o /tmp/api >/dev/null || exit 1

start() {
    /tmp/api &
    pid=$!
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        curl -fs http://127.0.0.1:8080/api/healthz >/dev/null 2>&1 && return
        sleep 1
    done
    echo "server did not start"
    exit 1
}

check() { printf '%-28s %s\n' "$1" "$2"; }

start
check "GET before save" "$(curl -s -w ' [%{http_code}]' http://127.0.0.1:8080/api/note)"
check "PUT note" "$(curl -s -w '[%{http_code}]' -X PUT --data '{"name":"Ambush","body":"two Skulks, ąę 🐉"}' http://127.0.0.1:8080/api/note)"
check "GET after save" "$(curl -s -w ' [%{http_code}]' http://127.0.0.1:8080/api/note)"
check "PUT invalid JSON" "$(curl -s -w ' [%{http_code}]' -X PUT --data 'nope' http://127.0.0.1:8080/api/note)"
check "unknown path" "$(curl -s -o /dev/null -w '[%{http_code}]' http://127.0.0.1:8080/api/nothing)"

head -c 300000 /dev/urandom > /tmp/up.bin
check "PUT 300 kB binary" "$(curl -s -w '[%{http_code}]' -X PUT -H 'Content-Type: image/png' --data-binary @/tmp/up.bin http://127.0.0.1:8080/api/file)"
curl -s -D /tmp/head -o /tmp/down.bin http://127.0.0.1:8080/api/file
check "binary round trip" "$(cmp /tmp/up.bin /tmp/down.bin && echo identical) $(grep -i '^content-type' /tmp/head | tr -d '\r')"
head -c 2000000 /dev/urandom > /tmp/big.bin
check "PUT 2 MB (over limit)" "$(curl -s -o /dev/null -w '[%{http_code}]' -X PUT --data-binary @/tmp/big.bin http://127.0.0.1:8080/api/file)"

kill -TERM "$pid"
wait "$pid"
check "exit after SIGTERM" "$?"
start
check "GET after restart" "$(curl -s -w ' [%{http_code}]' http://127.0.0.1:8080/api/note)"
kill -TERM "$pid"
wait "$pid"
