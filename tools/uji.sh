#!/bin/sh
# Jalankan semua uji Godot headless. Pakai: GODOT=/path/godot tools/uji.sh [nama ...]
set -u
G="${GODOT:-godot}"
cd "$(dirname "$0")/.." || exit 1

log=$(mktemp)
if ! "$G" --headless --editor --path . --import >"$log" 2>&1; then
    cat "$log"
    rm -f "$log"
    echo "IMPOR RESOURCE GAGAL"
    exit 1
fi
if grep -qE "SCRIPT ERROR|SHADER ERROR|Parse Error" "$log"; then
    cat "$log"
    rm -f "$log"
    echo "IMPOR RESOURCE MENGANDUNG ERROR"
    exit 1
fi
rm -f "$log"

if [ "$#" -eq 0 ]; then
    set -- $(find tests -maxdepth 1 -type f -name 'test_*.gd' -print | sort | sed 's#^tests/test_##; s#\.gd$##')
fi
fails=""
for t in "$@"; do
    log=$(mktemp)
    if command -v timeout >/dev/null 2>&1; then
        timeout 300 "$G" --headless --path . --resolution 1280x720 -s "tests/test_$t.gd" >"$log" 2>&1
    else
        "$G" --headless --path . --resolution 1280x720 -s "tests/test_$t.gd" >"$log" 2>&1
    fi
    code=$?
    if [ "$code" -ne 0 ] || grep -qE ': GAGAL$|^GAGAL([[:space:]]|:[[:space:]]*[1-9])|GAGAL:[[:space:]]*[1-9]|SCRIPT ERROR|SHADER ERROR|Parse Error' "$log"; then
        cat "$log"
        echo "TES $t GAGAL (kode $code)"
        fails="$fails $t"
    else
        echo "TES $t LULUS"
    fi
    rm -f "$log"
done
if [ -n "$fails" ]; then
    echo "Uji gagal:$fails"
    exit 1
fi
exit 0
