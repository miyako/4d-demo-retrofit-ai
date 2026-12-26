#!/bin/sh
# Copies the results of tools/test.sh and tools/evidence.sh from validation-out into docs.
set -e
cd "$(dirname "$0")/.."
mkdir -p docs/evidence/samples docs/screenshots
rm -f docs/screenshots/*.png docs/evidence/samples/*
cp validation-out/compile.json docs/evidence/
cp validation-out/tests/results.txt docs/evidence/test-results.txt
cp validation-out/gui/gui.txt docs/evidence/gui-results.txt
cp validation-out/gui/reopen.txt docs/evidence/gui-reopen.txt
cp validation-out/gui/screens/*.png docs/screenshots/
for f in validation-out/gui/exports/*.pdf; do
	n=$(basename "$f" .pdf | cut -d' ' -f2- | tr 'A-Z ' 'a-z-')
	cp "$f" "docs/evidence/samples/$n.pdf"
done
