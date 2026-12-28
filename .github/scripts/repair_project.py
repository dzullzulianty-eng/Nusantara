from pathlib import Path

root = Path(__file__).resolve().parents[2]

# Remove the two confirmed archive defects.
(root / "tests/_shot.gd.uid").unlink(missing_ok=True)
for pattern in ("*.keystore", "*.jks"):
    for path in root.rglob(pattern):
        if path.is_file():
            path.unlink()

# Turn assertions in the long-running AI and stage-21 tests into real process failures.
for relative in ("tests/test_ai.gd", "tests/test_tahap21.gd"):
    path = root / relative
    source = path.read_text(encoding="utf-8")
    if "var fails := 0" not in source:
        source = source.replace("extends SceneTree\n", "extends SceneTree\nvar fails := 0\n", 1)
        source = source.replace(
            "func ok(n: String, v: bool) -> void:\n",
            "func ok(n: String, v: bool) -> void:\n\tif not v: fails += 1\n",
            1,
        )
        source = source.replace("\n\tquit()\n", "\n\tquit(fails)\n")
        path.write_text(source, encoding="utf-8")

# Use the strict runner: import must succeed, every test has a timeout,
# assertion text and non-zero exit codes both fail the workflow.
runner = """#!/bin/sh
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
    set -- $(find tests -maxdepth 1 -name 'test_*.gd' -print | sort | sed 's#tests/test_\(.*\)\.gd#\1#')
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
"""
runner_path = root / "tools/uji.sh"
runner_path.write_text(runner, encoding="utf-8")
runner_path.chmod(0o755)

# Import resources before a fresh APK export.
apk = root / "build_apk.sh"
source = apk.read_text(encoding="utf-8")
marker = 'GODOT="$G" tools/uji.sh\n'
if "--editor --import" not in source:
    if marker not in source:
        raise SystemExit("Baris pemanggil test pada build_apk.sh tidak ditemukan")
    source = source.replace(
        marker,
        marker + '# Impor aset sebelum ekspor di lingkungan build baru.\n"$G" --headless --path . --editor --import\n',
        1,
    )
apk.write_text(source, encoding="utf-8")

# Ensure release signing credentials are external and validate the project before AAB export.
release = root / "build_rilis.sh"
source = release.read_text(encoding="utf-8")
if 'FILE KEYSTORE TIDAK DITEMUKAN' not in source:
    needle = 'G="${GODOT:-godot}"\n'
    addition = '[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] || { echo "FILE KEYSTORE TIDAK DITEMUKAN"; exit 1; }\n'
    if needle not in source:
        raise SystemExit("Lokasi patch build_rilis.sh tidak ditemukan")
    source = source.replace(needle, addition + needle, 1)
if "python3 tools/check.py" not in source:
    source = source.replace('cd "$(dirname "$0")"\n', 'cd "$(dirname "$0")"\npython3 tools/check.py\npython3 tools/audit.py\n', 1)
release.write_text(source, encoding="utf-8")

# Ignore all credentials, generated output and local Python caches.
ignore = """# Godot generated files
.godot/
build/
android/

# Signing credentials (never commit)
*.keystore
*.jks
debug.keystore

# Python build/check caches
__pycache__/
*.py[cod]

# OS/editor files
.DS_Store
Thumbs.db
"""
(root / ".gitignore").write_text(ignore, encoding="utf-8")

# Keep this one-use helper out of the final project/export.
self_path = Path(__file__).resolve()
self_path.unlink(missing_ok=True)
try:
    self_path.parent.rmdir()
except OSError:
    pass
