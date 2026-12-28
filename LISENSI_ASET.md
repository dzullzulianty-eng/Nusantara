# Daftar aset dan lisensi

| Aset | Asal | Status |
|---|---|---|
| art/menu_bg.png, art/lambang_*.png, audio/tenang.wav | tools/make_menu.py | Dibuat skrip proyek |
| art/ui/*, audio/{musik_desa, musik_perang, tebang, pahat, cangkul, warga_pilih, warga_perintah, pasukan_pilih, pasukan_perintah}.wav | tools/make_assets.py | Dibuat skrip proyek |
| audio/{musik, alam, warga, bangun, tempur, kapal, klik}.wav | tools/make_audio.py | Dibuat skrip proyek |
| Model 3D, tekstur daun, shader | scripts/, shaders/ | Dibuat kode proyek |
| **audio/zombie.wav** | tidak ada skrip pembuatnya | **Perlu dikonfirmasi** |
| **art/tokoh/*.png** | tidak ada skrip pembuatnya | **Perlu dikonfirmasi** |
| **icon.png** | tidak ada skrip pembuatnya | **Perlu dikonfirmasi** |
| Godot Engine 4.4 (termasuk font bawaan) | godotengine.org | MIT; pustaka pihak ketiga punya lisensi masing-masing |

Sebelum rilis:
1. Isi asal tiga aset yang belum jelas. Bila diambil dari pihak lain, catat lisensinya atau ganti.
2. Sertakan teks lisensi Godot di aplikasi atau materi distribusi (`Engine.get_license_text()` dan `Engine.get_license_info()`). Layar ini belum dibuat.
- art/fonts/serif.ttf: Crimson Text, lisensi OFL (art/fonts/OFL.txt).
- art/rancangan_menu.png dan turunannya: gambar rancangan dari pemilik proyek; pastikan hak pakainya sebelum rilis.
