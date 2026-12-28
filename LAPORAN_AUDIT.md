# Laporan Audit (setelah tahap 25)

## Diuji otomatis
Godot 4.4.1 headless, lewat tools/uji.sh: ai, army, audio, controls, economy, kingdom, pahlawan, pintar, simpan, suasana, survival, tahap21.
Tata letak diperiksa lewat tangkapan layar pada rasio 16:9, 20:9, dan 4:3.

## Diperbaiki
- v1.2: menu utama mengikuti rancangan (art/rancangan_menu.png, tools/make_ui.py), tema HUD baru, Sandbox, Prestasi.
- Survival (v1.1): lumbung awal, 8 menit per gelombang, gelombang 1 = 6 zombie, nama/sifat prajurit, batas jarak, pemilihan raja (tests/test_raja.gd).
- Mode Bertahan: musuh Latihan Perang tidak lagi menjadi penyerang setelah simpan/muat; nyawa Lumbung tidak bisa minus (tests/test_latihan.gd).
- Tutorial: Pahlawan tidak lagi meloloskan langkah rekrut dan gerak prajurit.
- Info prajurit memakai angka yang dipakai saat bertempur, termasuk tingkat dan kritis.
- Latihan Perang disembunyikan di Survival.
- Simpan/muat: kekuatan unit, kerusakan rumah, warga bersembunyi, naik zaman, muatan kapal, bonus Monumental.
- Rumah: tidak lagi terbatas 8 lahan; lahan rumah roboh bisa dipakai lagi.
- Sri Baduga bisa menyasar kapal.
- build_apk.sh dulu menganggap "GAGAL: 0" sebagai kegagalan.
- Karakter digabung menjadi beberapa mesh: 50 zombie dari 2.400 menjadi 400 draw call (diukur di PC, renderer kompatibilitas).

## Belum diuji
- APK/AAB belum pernah dibangun di lingkungan audit (tidak ada Android SDK). Preset AAB belum diverifikasi.
- Performa dan sentuhan di HP asli.
- Layar berponi/lubang kamera (safe area).

## Masalah yang masih ada
- Banyak objek masih Dictionary tanpa tipe (sumber daya, bangunan, item pilihan).
- Bangunan masih satu mesh per balok.
- Kampanye (kecuali Benteng Pakuan), pertempuran bebas, dan pembangunan tidak selalu punya kondisi kalah.
- Gelombang bertahan bisa macet bila musuh tidak menemukan jalur.
- Aset yang asalnya belum jelas: lihat LISENSI_ASET.md.
