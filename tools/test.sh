#!/bin/sh
# Compiles the project for both processors (on a mirrored copy) while the automated tests run on a new data file.
# Override the runtime with FOURD=/path/to/4D. Use full 4D: tool4d does not draw SVG, so PDF charts would be blank.
cd "$(dirname "$0")/.."
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
MIRROR="${TMPDIR:-/tmp}/retrofit-mirror"
mkdir -p validation-out "$MIRROR"; rm -rf validation-out/tests "$MIRROR/validation-out" validation-out/compile.json
rsync -a --delete Project Resources "$MIRROR/"
timeout 85 "$FOURD" --headless --project="$MIRROR/Project/Retrofit.4DProject" --dataless --skip-onstartup --startup-method=Build_Compile >validation-out/compile-log.txt 2>&1 &
timeout 85 "$FOURD" --headless --project="$PWD/Project/Retrofit.4DProject" --opening-mode interpreted --data="$PWD/validation-out/tests/Data/test.4DD" --create-data --skip-onstartup --startup-method=Test_Run >validation-out/test-log.txt 2>&1
wait
cp "$MIRROR/validation-out/compile.json" validation-out/ 2>/dev/null
grep -a "ERROR" validation-out/test-log.txt
grep -E "^(FAIL|TOTAL)" validation-out/tests/results.txt
grep -q '"success": *true' validation-out/compile.json || { echo "FAIL: compile, see validation-out/compile.json"; exit 1; }
grep -q '^TOTAL .* failed 0$' validation-out/tests/results.txt || exit 1
echo "OK: compiled for both processors, all tests passed"
