# Nusantara: Zaman Kerajaan

Game strategi real-time bertema kerajaan Nusantara untuk Android, dibuat dengan Godot 4.4.1.

## Status source dan build

Repository ini sudah memiliki workflow build, tetapi arsip proyek lengkap belum masuk ke root repository. File ZIP yang rusak dari percobaan sebelumnya sudah dibuang.

Paket proyek yang sudah diaudit perlu diunggah dengan nama **nusantara_hp.zip**:

1. Buka tab **Code**.
2. Pilih **Add file → Upload files**.
3. Pilih arsip nusantara_hp.zip, lalu commit ke branch main.
4. Upload ZIP ke root repository, jangan diekstrak terlebih dahulu.

Setelah ZIP masuk, GitHub Actions akan mengekstrak file, menjalankan pemeriksaan aset dan skrip, menjalankan 16 tes Godot, mengekspor APK debug, lalu menyimpan source hasil ekstraksi ke repository.

## Mengunduh APK

Buka tab **Actions**, pilih **Build Nusantara Android APK**, lalu buka run terbaru. Unduh artefak **Nusantara-Android-APK** hanya saat status run **success**.

APK belum tersedia sampai proses tersebut selesai dengan sukses.

## Pemeriksaan lokal

Dari folder proyek Godot:

```sh
python3 tools/check.py
python3 tools/audit.py
GODOT=/path/ke/godot tools/uji.sh
```

Gunakan Godot 4.4.1 dan Android export templates untuk membangun APK secara lokal. Baca LAPORAN_AUDIT.md dan LISENSI_ASET.md di source ZIP sebelum distribusi publik.
