#!/usr/bin/env bash
# Builds PetEmpire.rbxlx and runs every check. Needs rojo, lune and selene on the PATH.
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
rojo build -o "$work/raw.rbxlx"
(cd tests && selene ../src) &
lint=$!
lune run tools/bake.luau "$work/raw.rbxlx" PetEmpire.rbxlx
lune run tests/server.luau PetEmpire.rbxlx > "$work/server.log" 2>&1 &
server=$!
lune run tests/client.luau PetEmpire.rbxlx > "$work/client.log" 2>&1 &
client=$!
lune run tests/saving.luau PetEmpire.rbxlx > "$work/saving.log" 2>&1 &
saving=$!
status=0
wait $lint || status=1
wait $server || status=1
wait $client || status=1
wait $saving || status=1
cat "$work/server.log" "$work/client.log" "$work/saving.log"
exit $status
