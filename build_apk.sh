#!/bin/sh
# APK debug. Butuh Godot 4.4 + export templates, JDK 17, Android SDK, debug keystore (diatur di Editor Settings)
set -eu
G="${GODOT:-godot}"
cd "$(dirname "$0")"
python3 tools/check.py
python3 tools/audit.py
GODOT="$G" tools/uji.sh
# Impor aset sebelum ekspor di lingkungan build baru.
"$G" --headless --path . --editor --import
mkdir -p build
rm -f build/nusantara.apk
"$G" --headless --path . --export-debug Android build/nusantara.apk
[ -s build/nusantara.apk ] && echo "APK: $PWD/build/nusantara.apk" || { echo "BUILD GAGAL"; exit 1; }
