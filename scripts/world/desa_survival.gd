# Survival: nama, sifat, naik kekuatan, kecerdasan prajurit, dan pemilihan raja
extends RefCounted
const D = preload("res://scripts/data.gd")
const NAMA := ["Jaka","Surya","Bagas","Candra","Damar","Elang","Galih","Hasta","Indra","Jayeng","Karta","Lembu","Mahesa","Nambi","Panji","Rangga","Sabda","Tunggul","Umbara","Wisnu","Adi","Banyu","Cakra","Dipa","Gagak","Kuda","Ronggo","Sora","Teguh","Yuda"]
# sifat: [kali HP, kali serang, kali laju]
const SIFAT := {"Kuat": [1.35, 1.3, 0.9], "Pemberani": [1.15, 1.15, 1.0], "Penakut": [0.85, 0.85, 1.25], "Cerdas": [1.0, 1.05, 1.05], "Lugu": [1.1, 0.95, 0.9], "Tangkas": [0.9, 1.0, 1.3]}
const BIJAK := {"perang": "Panglima (serang +20%)", "pangan": "Lumbung Rakyat (+makanan)", "benteng": "Pelindung (rumah diperbaiki)"}
const CALON := ["Arya Wiraraja","Dewi Suhita","Ki Ageng Sela","Nyi Ratna","Raden Wijaya","Rakai Pikatan"]

static func beri_jiwa(army, u) -> void:
	var dipakai: Array = army.list.filter(func(q): return q.has_meta("jiwa")).map(func(q): return q.get_meta("jiwa").nama)
	var i := randi() % NAMA.size()
	var n: int = army.get_meta("lahir", 0)
	army.set_meta("lahir", n + 1)
	while NAMA[i] in dipakai and dipakai.size() < NAMA.size(): i = (i + 1) % NAMA.size()
	var nama: String = NAMA[i]
	while nama in dipakai: nama = "%s %d" % [NAMA[i], n]; n += 1
	var sifat: String = SIFAT.keys().pick_random()
	var k: Array = SIFAT[sifat]
	var bakat := randf_range(0.9, 1.15)  # kekuatan bawaan tiap orang
	u.max_hp = int(u.max_hp * k[0] * bakat)
	u.hp = u.max_hp
	u.st[D.DMG] = maxi(1, roundi(u.st[D.DMG] * k[1] * bakat))
	u.st[D.SPEED] *= k[2]
	u.set_meta("jiwa", {"nama": nama, "sifat": sifat, "tumbang": 0})
	label(u)

static func label(u) -> void:
	var j: Dictionary = u.get_meta("jiwa")
	u.item.name = "%s · %s · %d tumbang" % [j.nama, j.sifat, j.tumbang]

# tiap 3 zombie dikalahkan, prajurit bertambah kuat
static func catat(u) -> void:
	var j: Dictionary = u.get_meta("jiwa")
	j.tumbang += 1
	if j.tumbang % 3 == 0:
		u.st[D.DMG] += 2
		u.max_hp += 15
		u.hp = mini(u.max_hp, u.hp + 30)
	label(u)

static func pikir(army, u, zs: Array, home: Vector2) -> void:
	var sifat: String = u.get_meta("jiwa").sifat
	var at: Vector2 = u.p2()
	if at.distance_to(home) < 7.0 and zs.all(func(z): return z.p2().distance_to(at) > 5.0):
		u.hp = mini(u.max_hp, u.hp + 2)  # pulih di dekat lumbung
	var dekat: int = zs.filter(func(z): return z.p2().distance_to(at) < 5.0).size()
	var ragu: bool = (sifat == "Penakut" and (u.hp < u.max_hp * 0.6 or dekat >= 3)) or (sifat == "Cerdas" and u.hp < u.max_hp * 0.35)
	if ragu and at.distance_to(home) > 4.0:
		if u.order != "move": u.command("move", home)
		return
	if u.order in ["move", "hold", "follow", "board"] or (u.target != null and sifat != "Cerdas"):
		return
	var calon: Array = zs.filter(func(z): return z.p2().distance_to(home) <= army.leash + 2.0)
	if calon.is_empty():
		return
	if sifat == "Lugu":
		if randf() < 0.1: u.command("amove", calon.pick_random().p2())
		return
	var nilai := func(z) -> float:
		var v: float = at.distance_to(z.p2())
		if sifat == "Cerdas": v += z.hp * 0.08 + z.p2().distance_to(home) * 0.6  # lemah & mengancam desa dulu
		return v
	var pilih = calon[0]
	for z in calon:
		if nilai.call(z) < nilai.call(pilih): pilih = z
	if u.target != pilih: u.command("attack", pilih.p2(), pilih)

# warga memilih sendiri: kebutuhan desa + kemampuan + kebijaksanaan calon
static func pilih_raja(warga: int, stok: Dictionary, zombie_wave: int, prajurit: int, rusak: int) -> Dictionary:
	var butuh := {"perang": 3.0 + zombie_wave * 1.5 - prajurit, "pangan": (200.0 - stok.makanan) / 30.0, "benteng": 1.0 + rusak * 3.0}
	var nama := CALON.duplicate()
	nama.shuffle()
	var calon := []
	var arah := BIJAK.keys()
	for i in 3:
		calon.append({"nama": nama[i], "kebijakan": arah[i], "mampu": randi_range(4, 10), "bijak": randi_range(4, 10), "suara": 0})
	for w in warga:
		var terbaik = calon[0]
		var skor := -1e9
		for c in calon:
			var s: float = c.mampu + c.bijak + maxf(0.0, butuh[c.kebijakan]) + randf_range(0, 7)
			if s > skor: skor = s; terbaik = c
		terbaik.suara += 1
	var raja: Dictionary = calon[0]
	for c in calon:
		if c.suara > raja.suara: raja = c
	raja["wave"] = zombie_wave
	raja["hasil"] = "\n".join(calon.map(func(c): return "%s — %s\n   mampu %d, bijak %d: %d suara" % [c.nama, BIJAK[c.kebijakan], c.mampu, c.bijak, c.suara]))
	return raja
