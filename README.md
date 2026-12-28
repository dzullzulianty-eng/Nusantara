# Nusantara: Zaman Kerajaan

RTS bertema kerajaan Nusantara untuk Android. Buka folder ini di Godot 4.4, tekan F5.
Geser: 1 jari/drag. Zoom: cubit/scroll.

## Mode
Tutorial, Kampanye (4 skenario rekaan), Pertempuran Bebas, Survival Zombie, Bertahan, Pembangunan.
Permainan bisa disimpan dari menu Jeda (otomatis juga saat aplikasi ditinggalkan), lalu dilanjutkan dari menu utama.

## Cara bermain singkat
- Ketuk penduduk, lalu pilih peran atau ketuk pohon/batu/emas/sawah/proyek.
- Bangun Rumah memakai 8 lahan desa, lalu tanah kosong di sekitarnya.
- Bangunan: pilih, ketuk tanah, Putar, Bangun.
- Ketuk Barak/Balai/Benteng/Pelabuhan untuk merekrut.
- Balai membuka Teknologi dan Naik Zaman.

## Struktur
| Lokasi | Isi |
|---|---|
| scripts/data.gd | **Angka keseimbangan**: unit, Pahlawan, bangunan, gelombang, AI, biaya |
| scripts/factions.gd | Bonus kerajaan, tokoh, teknologi |
| scripts/economy, military, ai | Ekonomi dan pembangunan, pasukan, musuh |
| scripts/world, ui | Peta dan Survival, antarmuka |
| scripts/save.gd | Simpan/muat |
| tests, tools | Uji otomatis, pembuat aset, pemeriksaan |

## Uji
`GODOT=/path/godot tools/uji.sh` (semua) atau `tools/uji.sh survival pahlawan`.
Uji baru: turunkan dari `tests/base.gd`.
`python3 tools/audit.py` memeriksa keseimbangan bonus kerajaan.

## Build
- APK debug: `GODOT=/path/godot ./build_apk.sh`
- AAB rilis: buat kunci sekali saja,

      keytool -genkeypair -v -keystore ~/nusantara-rilis.keystore -alias nusantara -keyalg RSA -keysize 2048 -validity 10000

  Cadangkan file dan kata sandinya di tempat aman, di luar proyek. Kata sandi kunci harus sama dengan kata sandi keystore.
  Lalu isi `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD` dan jalankan `./build_rilis.sh`.
  Naikkan `version/code` di export_presets.cfg untuk tiap unggahan.

Lisensi aset: lihat LISENSI_ASET.md. Catatan sejarah: periode bersifat perkiraan; nama unit selain Bhayangkara dan efek teknologi adalah rekaan gameplay.
