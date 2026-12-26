#!/bin/sh
# Development loop: quick compile (on a mirrored copy) and one method on a scratch data file, side by side.
# Usage: tools/dev.sh [MethodName]
cd "$(dirname "$0")/.."
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
MIRROR="${TMPDIR:-/tmp}/retrofit-mirror"
mkdir -p validation-out "$MIRROR"; rm -rf validation-out/dev "$MIRROR/validation-out"
rsync -a --delete Project Resources "$MIRROR/"
timeout 30 "$FOURD" --headless --project="$MIRROR/Project/Retrofit.4DProject" --dataless --skip-onstartup --startup-method=Build_Compile --user-param=quick >validation-out/compile-log.txt 2>&1 &
if [ -n "$1" ]; then
	timeout 25 "$FOURD" --headless --project="$PWD/Project/Retrofit.4DProject" --opening-mode interpreted --data="$PWD/validation-out/dev/Data/dev.4DD" --create-data --skip-onstartup --startup-method="$1" 2>&1 >validation-out/run.txt 2>&1; grep -v IndexManager validation-out/run.txt
fi
wait
python3 - "$MIRROR/validation-out/compile.json" <<'P'
import json, sys
r = json.load(open(sys.argv[1]))
print("compile", r["success"])
for e in r["errors"][:40]: print(e.get("code", {}).get("path"), e.get("line"), e.get("message"), e.get("isError"))
P
