#!/bin/sh
# Compila e instala em /Applications.
set -e
cd "$(dirname "$0")/.."
scripts/build.sh
osascript -e 'tell application id "dev.mikaeldavid.bau" to quit' 2>/dev/null || true
while pgrep -x Bau >/dev/null; do sleep 0.3; done
rm -rf "/Applications/Baú.app"
ditto "dist/Baú.app" "/Applications/Baú.app"
open "/Applications/Baú.app"
