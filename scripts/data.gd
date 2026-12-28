# Semua angka keseimbangan permainan. Ubah di sini, tidak perlu menyentuh logika.
# Bonus per kerajaan dan teknologi tetap di factions.gd (dibaca tools/audit.py).
extends RefCounted

# indeks kolom UNITS (dan soldier.st)
const NAME := 0
const HP := 1
const DMG := 2
const RANGE := 3
const COOLDOWN := 4
const ARMOR := 5
const SIGHT := 6
const SPEED := 7
const COST := 8
const AT := 9

# nama, hp, damage, jarak, jeda serang, armor, pandang, laju, biaya, bangunan
const UNITS := {
	"tombak": ["Tombak",90,12,1.9,1.2,2,10,2.8,{"makanan":40,"kayu":20},["barak"]],
	"pedang": ["Pedang",110,15,1.3,1.0,3,10,2.8,{"makanan":50,"emas":10},["barak"]],
	"panah": ["Pemanah",65,11,7.5,1.5,0,12,2.8,{"makanan":40,"kayu":35},["barak"]],
	"kuda": ["Berkuda",140,17,1.6,1.2,3,12,5.0,{"makanan":80,"emas":30},["barak"]],
	"penjaga": ["Penjaga",200,18,1.5,1.2,6,10,2.4,{"makanan":80,"emas":50},["balai","benteng"]],
	"khusus": ["Pasukan Khusus",120,24,1.3,0.8,2,14,3.8,{"makanan":90,"emas":60},["benteng"]],
	"angkut": ["Kapal Angkut",220,0,0.0,1.0,3,8,3.2,{"kayu":80},["pelabuhan"]],
	"perang": ["Kapal Perang",320,24,9.0,2.0,5,14,3.0,{"kayu":120,"emas":40},["pelabuhan"]],
	"ketapel": ["Ketapel",90,40,10.0,3.5,0,12,1.6,{"kayu":120,"emas":60},["barak"]],
	"pahlawan": ["Pahlawan",650,42,1.8,0.8,8,16,3.8,{},[]],
	"zombie": ["Zombie",75,9,1.2,1.4,0,11,1.6,{},[]]}

# waktu latih (detik)
const TRAIN_TIME := {"tombak":8.0, "pedang":10.0, "panah":10.0, "kuda":14.0, "penjaga":16.0, "khusus":18.0, "ketapel":22.0, "angkut":15.0, "perang":22.0}
const ARMY_CAP := 60
const QUEUE_LIMIT := 5

# Pahlawan per kerajaan: hp, serang, jangkauan, armor, laju, kelebihan
const HERO := {"majapahit":[650,65,1.8,8,3.8,"Serangan terkuat"],"sriwijaya":[600,40,1.8,6,5.6,"Gerak tercepat"],"mataram":[1000,35,1.8,14,3.2,"Paling tahan"],"sunda":[500,45,8.5,5,4.0,"Memanah dari jauh"]}

# nama, ukuran x/z, biaya, HP, kerja (detik-pekerja), fungsi
const BUILDINGS := {
	"balai": ["Balai Kerajaan", 6, 5, {"kayu":100,"batu":60}, 800, 60, "Pusat kerajaan, +5 penduduk (maks 1)"],
	"rumah": ["Rumah Penduduk", 3, 3, {"kayu":50}, 200, 15, "+5 penduduk"],
	"sawah": ["Sawah", 5, 5, {"kayu":20}, 100, 12, "Sumber makanan"],
	"lumbung": ["Lumbung", 4, 4, {"kayu":60}, 300, 25, "Titik setor hasil"],
	"kayu": ["Penebangan Kayu", 4, 3, {"kayu":30}, 200, 18, "Sumber kayu (300)"],
	"tambang": ["Tambang", 4, 3, {"kayu":60}, 300, 25, "Sumber batu (600), dekat batu"],
	"pasar": ["Pasar", 5, 4, {"kayu":80,"batu":20}, 300, 30, "Jual 20 makanan = 5 emas"],
	"bengkel": ["Bengkel", 4, 4, {"kayu":70,"batu":40}, 350, 30, "Pembangunan 2x lebih cepat"],
	"barak": ["Barak", 5, 4, {"kayu":90,"batu":40}, 500, 40, "Rekrut prajurit"],
	"menara": ["Menara Pengawas", 2, 2, {"kayu":40,"batu":30}, 400, 25, "Memanah musuh otomatis"],
	"dinding": ["Dinding", 3, 1, {"batu":15}, 600, 8, "Penghalang"],
	"gerbang": ["Gerbang", 4, 1, {"batu":30,"kayu":20}, 700, 18, "Penghalang berpintu"],
	"pelabuhan": ["Pelabuhan", 5, 3, {"kayu":100}, 400, 35, "+5 makanan/10 dtk, tepi air"],
	"candi": ["Candi", 5, 5, {"batu":120,"emas":30}, 900, 70, "Lambang wibawa kerajaan"],
	"benteng": ["Benteng Kerajaan", 8, 8, {"kayu":150,"batu":200,"emas":50}, 2000, 120, "+10 penduduk (maks 1)"]}

# warga dan rumah desa (tombol cepat)
const TRAIN_COST := 50 # makanan per warga
const HOUSE_COST := 50 # kayu per rumah
const HOUSE_HP := 200
const VILLAGER_HP := 30

# naik zaman
const AGE_COST := [{"makanan":250,"emas":50}, {"makanan":500,"emas":200}]
const AGE_TIME := 30.0
const ENEMY_AGE := {"mudah": 600.0, "normal": 420.0, "sulit": 300.0}

# gelombang mode Bertahan dan kampanye "tahan"
const DEFEND_WAVES := 10
const DEFEND_CAMPAIGN_WAVES := 5
const DEFEND_FIRST := 90.0
const DEFEND_EVERY := 75.0
const DEFEND_BASE_COUNT := 2 # jumlah musuh = ini + nomor gelombang
const DEFEND_LIVES := 10

# gelombang Survival
const SURVIVAL_PREP := 480.0
const SURVIVAL_GAP := 480.0      # 8 menit tiap gelombang
const SURVIVAL_LEASH := 20.0     # jarak terjauh prajurit dari lumbung
const SURVIVAL_BASE_COUNT := 6   # zombie = ini + (gelombang - 1) * PER_WAVE
const SURVIVAL_PER_WAVE := 3
const SURVIVAL_MAX_ZOMBIES := 50
const SURVIVAL_HP_PER_WAVE := 0.08
const SURVIVAL_DISTANCE := 38.0
const SURVIVAL_HOUSE_DAMAGE := 3 # per zombie tiap 0,4 detik

# AI musuh: every = jeda berpikir, wave = ukuran serangan, ratio = keunggulan sebelum menyerang
const AI_LEVELS := {
	"mudah": {"every":4.0, "workers":6, "wave":5, "ratio":1.6, "first":240.0, "repair":false, "tech":0, "towers":0, "smart":false, "units":["tombak","pedang"]},
	"normal": {"every":2.5, "workers":9, "wave":5, "ratio":1.2, "first":150.0, "repair":true, "tech":1, "towers":1, "smart":false, "units":["tombak","pedang","panah"]},
	"sulit": {"every":1.2, "workers":12, "wave":5, "ratio":1.0, "first":100.0, "repair":true, "tech":2, "towers":2, "smart":true, "units":["tombak","pedang","panah","kuda"]}}
