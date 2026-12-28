from pathlib import Path
import shutil

root = Path(__file__).resolve().parents[2]

# Remove confirmed stale/generated files from the source archive.
for relative in ("tests/_shot.gd.uid",):
    (root / relative).unlink(missing_ok=True)

for pattern in ("*.keystore", "*.jks"):
    for path in root.rglob(pattern):
        if path.is_file():
            path.unlink()

# Strengthen the static audit so signing material can never be packaged.
check_file = root / "tools/check.py"
check = check_file.read_text(encoding="utf-8")
marker = '    signing_files = [p for pattern in ("*.keystore", "*.jks") for p in ROOT.rglob(pattern) if p.is_file()]'
if marker not in check:
    insert_before = '    print(f"{len(gd_files)} skrip GDScript diperiksa")'
    if insert_before not in check:
        raise SystemExit("Tidak menemukan lokasi patch tools/check.py")
    check = check.replace(
        insert_before,
        '    # Jangan menyimpan kunci penandatanganan di dalam proyek atau repository.\n'
        + marker + '\n'
        + '    for path in signing_files:\n'
        + '        error(path.relative_to(ROOT).as_posix(), "file kunci penandatanganan ditemukan; simpan di luar proyek")\n\n'
        + insert_before,
        1,
    )
    check_file.write_text(check, encoding="utf-8")

# Ensure local APK builds import all resources before export in a fresh checkout.
build_file = root / "build_apk.sh"
build = build_file.read_text(encoding="utf-8")
if '"$G" --headless --path . --editor --import' not in build:
    marker = 'GODOT="$G" tools/uji.sh\n'
    if marker not in build:
        raise SystemExit("Tidak menemukan lokasi patch build_apk.sh")
    build = build.replace(
        marker,
        marker + '# Impor ulang aset sebelum ekspor di lingkungan build baru.\n'
        + '"$G" --headless --path . --editor --import\n',
        1,
    )
    build_file.write_text(build, encoding="utf-8")

# Keep this one-use patch helper out of the shipped Godot project.
self_path = Path(__file__).resolve()
self_path.unlink(missing_ok=True)
try:
    self_path.parent.rmdir()
except OSError:
    pass
