#!/bin/sh
# Acceptance in the real application: new data file, scripted walk-through with screenshots, quit, reopen, verify.
# Needs a logged-in macOS session and a network connection. Results: validation-out/gui.
cd "$(dirname "$0")/.."
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
rm -rf validation-out/gui; mkdir -p validation-out/gui/Data
for mode in evidence verify; do
	timeout 85 "$FOURD" --project="$PWD/Project/Retrofit.4DProject" --opening-mode interpreted --data="$PWD/validation-out/gui/Data/gui.4DD" --create-data --user-param="$mode" >"validation-out/gui/$mode.log" 2>&1
done
cat validation-out/gui/gui.txt validation-out/gui/reopen.txt
grep -q "failed 0" validation-out/gui/gui.txt && grep -q "failed 0" validation-out/gui/reopen.txt
