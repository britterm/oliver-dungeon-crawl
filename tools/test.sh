#!/bin/sh
# Test the integrated scripts with a private save path or an in-memory profile.
set -eu
cd "$(dirname "$0")/.."
engine=${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}
if ! command -v "$engine" >/dev/null 2>&1; then
    engine=$(command -v godot4 || command -v godot)
fi
mkdir -p output
touch output/.gdignore
check() {
    suite=$1; shift
    echo "Running $suite $*"
    log="output/$suite-${1:-standard}.log"
    if ! "$engine" --headless --path . --script "tests/test_$suite.gd" --quit-after 3200 -- "$@" >"$log" 2>&1 ||
       grep -E 'SCRIPT ERROR|Assertion failed|FAIL|^ERROR:' "$log" | grep -v 'ret != noErr' ||
       ! grep -Eq 'PASS|passed|0 failures|L5 pass|expected defeat' "$log"; then
        cat "$log"
        exit 1
    fi
    grep -E 'PASS|passed|failures|Floor | L[1-5] ' "$log"
}
"$engine" --headless --path . --import >output/test-import.log 2>&1 || { cat output/test-import.log; exit 1; }
check profile
check input
check gear
check art
check combat
check run "${SEEDS:-24}"
check dungeon "${SEEDS:-128}"
check practice
check screens
check pilots
if [ "${1:-}" = "--all" ]; then
    check pilots explore
    check pilots native-step
    check pilots reckless
    check pilots unlocked
    check pilots hard
fi
