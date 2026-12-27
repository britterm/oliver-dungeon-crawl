#!/bin/sh
# Build from a fresh checkout as well as from an imported editor project.
set -eu
cd "$(dirname "$0")/.."
engine=${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}
if ! command -v "$engine" >/dev/null 2>&1; then
    engine=$(command -v godot4 || command -v godot || true)
fi
if [ -z "$engine" ]; then
    echo "Install Godot 4.6.1 and its export templates, or set GODOT_BIN to the engine executable." >&2
    exit 1
fi
mkdir -p web
touch web/.gdignore
"$engine" --headless --path . --import
"$engine" --headless --path . --export-release Web web/index.html
for part in html wasm js pck; do
    if [ ! -s "web/index.$part" ]; then
        echo "Missing web/index.$part. Check the export messages and installed Godot templates." >&2
        exit 1
    fi
done
cat assets/engine-license.txt assets/jersey-license.txt assets/nunito-license.txt > web/index.licenses.txt
echo "Ready! Double-click Play.command to enter the dungeon."
