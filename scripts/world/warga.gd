# warga desa: tiap orang punya nama, jadwal, kebiasaan, dan kegiatan malam sendiri (bukan penduduk ekonomi)
extends Node3D
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const Langit = preload("res://scripts/world/sky_light.gd")
const Peta = preload("res://scripts/world/map_data.gd")
# nama, warna, laju, malam, alat, kegiatan [tempat, pose, lama, ucapan]
const ORANG := [
	["Mbok Sari","b5562f",1.2,"tidur","pikulan",[["rumah","ngobrol",5,"Jamu, biar segar!"],["air","ambil",4,"Airnya jernih"],["rumah","tumbuk",8,"Meracik kunyit asam"]]],
	["Pak Karto","2f6f8f",1.3,"cerita","pancing",[["danau","duduk",14,"Sstt... ikannya makan"],["lumbung","ngobrol",5,"Ikan segar hari ini!"],["rumah","duduk",6,"Menambal jala"]]],
	["Nyi Ratih","7a5a9a",1.1,"tidur","",[["rumah","duduk",12,"Menenun kain"],["lumbung","ngobrol",5,"Tukar kain dengan beras"],["air","ambil",5,"Mencuci benang"]]],
	["Mpu Wesi","4a4038",1.0,"ronda","palu",[["rumah","tempa",11,"Menempa keris"],["air","ambil",4,"Mendinginkan besi"],["alun","ngobrol",5,"Besinya bagus!"]]],
	["Jaka","3f7d3a",1.8,"ronda","",[["alun","silat",9,"Latihan silat!"],["sawah","sapu",8,"Membantu di sawah"],["danau","duduk",5,"Istirahat sebentar"]]],
	["Sekar","c0487a",1.4,"cerita","",[["alun","tari",10,"Berlatih tari"],["rumah","sapu",6,"Membereskan rumah"],["sepi","doa",6,"Menata sesajen"]]],
	["Ki Ageng","d8d0b8",0.7,"cerita","",[["sepi","doa",12,"Semoga panen berkah"],["alun","duduk",10,"Dulu, waktu aku muda..."],["rumah","ngobrol",5,"Jaga adab, Nak"]]],
	["Bu Lastri","a8862c",1.2,"tidur","alu",[["lumbung","tumbuk",10,"Menumbuk padi"],["rumah","duduk",7,"Memasak nasi"],["sawah","ambil",8,"Memetik sayur"]]],
	["Gendis","e07848",2.6,"tidur","",[["alun","main",6,"Ayo kejar aku!"],["danau","duduk",4,"Ada katak!"],["rumah","ngobrol",3,"Ibu, aku lapar"]]],
	["Bagus","3f62a8",2.8,"tidur","",[["alun","main",5,"Hore!"],["sawah","main",5,"Kejar capung!"],["sepi","duduk",4,"Belajar aksara"]]],
	["Kang Dirja","6b4a32",1.3,"ronda","sapu",[["alun","sapu",9,"Menyapu alun-alun"],["sawah","ambil",10,"Mengatur air sawah"],["lumbung","ngobrol",4,"Stok aman"]]]]
const TEGUR := ["Sugeng enjing, %s!","Mampir dulu, %s","Sudah makan, %s?","Ada kabar apa, %s?"]
var eco
var list: Array = []
var t := 0.0
var lake: Vector2
var alarm := false

func _ready() -> void:
	lake = Peta.new().LAKE
	for i in ORANG.size():
		var r: Array = ORANG[i]
		var n := Node3D.new()
		add_child(n)
		var legs := []
		var arm := Node3D.new()
		Models.figure(n, F.ids[0], legs, arm, 0.0, Color(r[1]))
		var wood := Color(0.45, 0.3, 0.15)
		match r[4]:
			"pikulan": Models.box(n, Vector3(1.3, 0.06, 0.06), Vector3(0, 1.18, -0.05), wood)
			"pancing": Models.tube(arm, 0.02, 0.02, 1.8, Vector3(0, -0.4, 0.5), wood)
			"palu": Models.box(arm, Vector3(0.25, 0.18, 0.18), Vector3(0, -0.55, 0.2), Color(0.3, 0.3, 0.32))
			"sapu", "alu": Models.tube(arm, 0.035, 0.035, 1.1, Vector3(0, -0.4, 0.15), wood)
		Models.bake(n, [arm] + legs)
		for part in [arm] + legs:
			Models.bake(part)
		var torch := OmniLight3D.new()
		torch.light_color = Color(1.0, 0.65, 0.3)
		torch.light_energy = 2.5
		torch.position = Vector3(0.3, 1.8, 0.3)
		torch.visible = false
		n.add_child(torch)
		var say := Label3D.new()
		say.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		say.font_size = 36
		say.outline_size = 10
		say.pixel_size = 0.007
		say.position.y = 2.4
		n.add_child(say)
		var size := 0.65 if r[0] in ["Gendis", "Bagus"] else 1.0
		n.scale = Vector3.ONE * size
		var c: Vector2i = eco.nav.spot(eco.store + Vector3(i - 5, 0, 5 + i % 3))
		n.position = Vector3(c.x + 0.5, eco.terrain.get_height(c.x + 0.5, c.y + 0.5), c.y + 0.5)
		list.append({"i": i, "n": n, "r": r, "size": size, "legs": legs, "arm": arm, "say": say, "torch": torch, "path": PackedVector2Array(), "wait": randf() * 5.0, "k": randi() % 3, "pose": "", "line": "", "met": 8.0, "night": false})

func _place(w: Dictionary, p: String) -> Vector3:
	var jitter := Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var homes: Array = eco.nodes.filter(func(x): return str(x.name).begins_with("Rumah"))
	match p:
		"rumah":
			return (homes[w.i % homes.size()].pos + Vector3(0, 0, 2.5) if homes else eco.store + Vector3(w.i - 5, 0, 6)) + jitter
		"air": return eco.store + Vector3(-10, 0, 6) + jitter
		"danau": return Vector3(lake.x, 0, lake.y) + jitter * 6.0
		"lumbung": return eco.store + Vector3(2.5, 0, 3.2) + jitter
		"sawah": return Vector3(21 if w.i % 2 else 31, 0, 19) + jitter
		"sepi": return eco.store + Vector3(9, 0, 11) + jitter
	return eco.store + Vector3(randf_range(-8, 8), 0, randf_range(3, 11))

func _next(w: Dictionary) -> void:
	var acts: Array = w.r[5]
	w.k = (w.k + 1 + randi() % (acts.size() - 1)) % acts.size()
	var a: Array = acts[w.k]
	if w.night:
		a = {"tidur": ["rumah","tidur",40,""], "ronda": ["alun","ronda",3,"Ronda malam... aman!"], "cerita": ["alun","duduk",15,"Dengarkan kisah leluhur..."]}[w.r[3]]
	if alarm:
		a = ["rumah", "tidur", 6, ""]
	w.pose = a[1]
	w.line = a[3]
	w.path = eco.nav.path(w.n.position, eco.nav.spot(_place(w, a[0])))
	w.wait = a[2] * randf_range(0.6, 1.6)

func _process(d: float) -> void:
	t += d
	var night: bool = Langit.malam > 0.5
	var danger: bool = eco.kingdom.army.list.any(func(u): return u.team == 1 and u.type != "bangunan" and u.position.distance_to(eco.store) < 22.0)
	if danger != alarm:  # musuh dekat: warga berlindung di rumah
		alarm = danger
		for w in list:
			w.n.visible = true
			w.path = PackedVector2Array()
			w.wait = randf()
			w.pose = ""
	for w in list:
		var n: Node3D = w.n
		if night != w.night:
			w.night = night
			n.visible = true
			w.path = PackedVector2Array()
			w.wait = randf() * 4.0
			w.pose = ""
		w.torch.visible = night and w.r[3] == "ronda"
		w.met -= d
		var walking: bool = not w.path.is_empty()
		var p := 0.0
		var lean := 0.0
		var tall: float = w.size
		if walking:
			var here := Vector2(n.position.x, n.position.z)
			var next: Vector2 = w.path[0]
			if eco.nav.solid(next):
				w.path = PackedVector2Array()
				continue
			if here.distance_to(next) > 0.01:
				n.rotation.y = atan2(next.x - here.x, next.y - here.y)
			here = here.move_toward(next, d * w.r[2])
			if here.distance_to(next) < 0.01:
				w.path.remove_at(0)
			n.position = Vector3(here.x, eco.terrain.get_height(here.x, here.y), here.y)
		else:
			w.wait -= d
			var s: float = t + w.i
			match w.pose:
				"sapu": p = -0.7 + sin(s * 5.0) * 0.6
				"tumbuk": p = -1.8 + absf(sin(s * 6.0)) * 1.4
				"tempa": p = -1.6 + sin(s * 10.0) * 0.9
				"duduk":
					p = -1.1
					tall *= 0.7
				"tari":
					p = -2.0 + sin(s * 3.0)
					n.rotation.y += d * 1.8
				"silat":
					p = -1.5 + sin(s * 9.0) * 1.5
					n.rotation.y += sin(s * 4.0) * d * 3.0
				"doa":
					p = -1.3
					lean = 0.25
				"ambil": lean = 0.45
				"ngobrol": p = -0.4 + sin(s * 3.0) * 0.4
				"main": n.position.y = eco.terrain.get_height(n.position.x, n.position.z) + absf(sin(s * 7.0)) * 0.35
				"tidur": n.visible = false
			if w.wait <= 0.0:
				n.visible = true
				_next(w)
		n.rotation.x = lean
		n.scale.y = tall
		w.arm.rotation.x = p
		for i in w.legs.size():
			w.legs[i].rotation.x = sin(t * 4.0 * w.r[2] + i * PI) * 0.55 if walking else 0.0
		Models.tekuk(w.legs)
		w.say.text = "Musuh! Berlindung!" if alarm else w.r[0] if walking or w.line == "" else w.r[0] + "\n" + w.line
		if n.visible and w.met <= 0.0 and not night and not alarm:
			for o in list:
				if o != w and o.met <= 0.0 and o.n.visible and n.position.distance_to(o.n.position) < 1.6:
					for pair in [[w, o], [o, w]]:
						pair[0].met = randf_range(25.0, 50.0)
						pair[0].path = PackedVector2Array()
						pair[0].wait = 4.0
						pair[0].pose = "ngobrol"
						pair[0].line = TEGUR.pick_random() % pair[1].r[0]
						pair[0].n.rotation.y = atan2(pair[1].n.position.x - pair[0].n.position.x, pair[1].n.position.z - pair[0].n.position.z)
					break
