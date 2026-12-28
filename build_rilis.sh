#!/bin/sh
# AAB rilis untuk Play Store. Kunci tidak disimpan di proyek: isi tiga variabel ini dulu.
set -eu
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?isi dengan lokasi file .keystore rilis}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?isi dengan alias kunci}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?isi dengan kata sandi keystore}"
[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] || { echo "FILE KEYSTORE TIDAK DITEMUKAN"; exit 1; }
G="${GODOT:-godot}"
cd "$(dirname "$0")"
python3 tools/check.py
python3 tools/audit.py
GODOT="$G" tools/uji.sh
mkdir -p build
rm -f build/nusantara.aab
"$G" --headless --path . --install-android-build-template --export-release "Android AAB" build/nusantara.aab
[ -s build/nusantara.aab ] && echo "AAB: $PWD/build/nusantara.aab" || { echo "BUILD GAGAL"; exit 1; }
