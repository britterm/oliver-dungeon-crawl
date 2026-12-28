#!/bin/sh
# Finder starts scripts in the home folder, sometimes with a minimal PATH.
set -eu
cd "$(dirname "$0")"
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
export PATH
for part in html wasm js pck; do
    if [ ! -s "web/index.$part" ]; then
        echo "Building Capes & Catacombs for the first time…"
        ./tools/export.sh
        break
    fi
done
exec python3 ./tools/serve.py "$@"
