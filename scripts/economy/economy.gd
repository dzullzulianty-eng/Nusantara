extends Node3D
const D = preload("res://scripts/data.gd")
const Fx = preload("res://scripts/world/fx.gd")
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const Arch = preload("res://scripts/economy/arch.gd")
const Villager = preload("res://scripts/economy/villager.gd")
const RES_COLOR := {"makanan": Color(0.9,0.8,0.35), "kayu": Color(0.45,0.27,0.12), "batu": Color(0.55,0.55,0.58), "emas": Color(1.0,0.75,0.1)}
const TRAIN_COST := D.TRAIN_COST
const HOUSE_COST := D.HOUSE_COST
const SLOTS := [Vector2(19,2), Vector2(25,0), Vector2(31,2), Vector2(35,8), Vector2(18,8), Vector2(19,-4), Vector2(31,-4), Vector2(25,-6)]
var stock := {"makanan": 0, "kayu": 0, "batu": 0, "emas": 0}
var capacity := 0
var side := 0
var units: Array = []
var nodes: Array = []
var selectables: Array
var nav = preload("res://scripts/economy/nav.gd").new()
var terrain
var store := Vector3(26, 0, 8)
var _plot := Vector2.INF
var _plot_due := 0 # ms; 0 = cari lagi sekarang
var stores: Array = []
var kingdom

func drop(from: Vector3) -> Vector3:
	var best := store
	for s in stores:
		if from.distance_squared_to(s) < from.distance_squared_to(best):
			best = s
	return best

func _place(n: Node3D, p: Vector2) -> Vector3:
	n.position = Vector3(p.x, terrain.get_height(p.x, p.y), p.y)
	add_child(n)
	return n.position

func _footprint(p: Vector3) -> void:
	for x in range(-1, 2):
		for z in range(-1, 2):
			nav.block(nav.cell(p) + Vector2i(x, z), 1)

func _add(d: Dictionary) -> Dictionary:
	selectables.append(d)
	nodes.append(d)
	return d

func setup(map, ter, items: Array) -> void:
	Arch.urut = 0
	var surv: bool = preload("res://scripts/session.gd").mode == "survival"
	terrain = ter
	selectables = items
	nav.setup(map, ter)
	for it in items:
		nav.block(nav.cell(it.pos), 1)
		nodes.append(it)
	if surv:
		store = _place(Arch.make("lumbung", 4, 4), map.VILLAGE)
		_footprint(store)
	else:
		var lumbung := Arch.make("lumbung", 4, 4)
		store = _place(lumbung, map.VILLAGE)
		_footprint(store)
		_add({"id": "lumbung", "name": "Lumbung Desa", "pos": store, "height": 2.5, "radius": 2.5, "site": false, "node": lumbung})
		_site(SLOTS[0], true)
	for p in ([] if surv else [Vector2(21, 16), Vector2(31, 16)]):
		var at := _place(Models.paddy(), p)
		_add({"name": "Sawah", "pos": at, "height": 0.3, "radius": 2.6, "res": "makanan", "amount": 1000000000, "pile": 0})
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.70, 0.12)
	gold.metallic = 0.8
	gold.roughness = 0.35
	for p in [Vector2(39, -1), Vector2(41, 5), Vector2(13, -2)]:
		var c: Vector2i = nav.spot(Vector3(p.x, 0, p.y))
		var rock := MeshInstance3D.new()
		rock.mesh = Models.Factory.make("batu")
		rock.material_override = gold
		rock.scale = Vector3.ONE * 1.4
		var at := _place(rock, Vector2(c.x + 0.5, c.y + 0.5))
		nav.block(c, 1)
		_add({"name": "Tambang Emas", "pos": at, "height": 0.6, "radius": 1.0, "res": "emas", "amount": 500, "node": rock})
	for i in (1 if surv else 3):
		spawn()

func spawn() -> Node3D:
	var u := Villager.new()
	u.eco = self
	Models.person(u)
	u.nama = ["Made","Wulan","Tirta","Kirana","Bima","Ayu","Raka","Laras","Seno","Dyah","Wira","Ningsih"][units.size() % 12]
	var c: Vector2i = nav.spot(store + Vector3(units.size() % 5 - 2, 0, 4))
	_place(u, Vector2(c.x + 0.5, c.y + 0.5))
	u.item = {"name": u.nama + ", Penduduk", "pos": u.position, "height": 1.6, "radius": 0.9, "unit": u}
	selectables.append(u.item)
	units.append(u)
	return u

func can_train() -> bool:
	return stock.makanan >= TRAIN_COST and units.size() < capacity

func train() -> void:
	if can_train():
		stock.makanan -= TRAIN_COST
		spawn().order(scarce())  # warga baru langsung bekerja

# lahan kosong: tidak ada rumah desa atau bangunan di atasnya
func _slot_free(p: Vector2) -> bool:
	if nodes.any(func(n): return n.has("site") and not n.has("id") and Vector2(n.pos.x, n.pos.z).distance_to(p) < 0.1):
		return false
	return not (kingdom and kingdom.taken(Rect2i(Vector2i(p) - Vector2i(2, 2), Vector2i(5, 5))))

# tolak lahan yang memutus jalan penduduk ke lumbung
func _keeps_access(p: Vector2) -> bool:
	var c := Vector2i(p.floor())
	var around: Array = []
	for x in range(-1, 2):
		for z in range(-1, 2):
			around.append(c + Vector2i(x, z))
	for q in around:
		nav.block(q, 1)
	var home: Vector2i = nav.spot(store)
	var fine := units.all(func(u): return not nav.path(u.position, home).is_empty())
	for q in around:
		nav.block(q, -1)
	return fine

# delapan lahan desa dulu (termasuk yang rumahnya roboh), lalu tanah kosong terdekat
func find_plot() -> Vector2:
	for p in SLOTS:
		if _slot_free(p):
			return p
	if kingdom:
		var center := Vector2(store.x, store.z).floor() + Vector2(0.5, 0.5)
		for radius in range(8, 48, 3):
			for i in 32:
				var p := (center + Vector2.from_angle(i * TAU / 32) * radius).floor() + Vector2(0.5, 0.5)
				if kingdom.check("rumah", p, false) in ["", "Sumber daya kurang"] and _keeps_access(p):
					return p
	return Vector2.INF

# hasil pencarian disimpan sebentar karena tombol HUD bertanya tiap frame
func next_plot() -> Vector2:
	var now := Time.get_ticks_msec()
	if now >= _plot_due:
		_plot = find_plot()
		_plot_due = now + 1000
	return _plot

func can_build() -> bool:
	return stock.kayu >= HOUSE_COST and next_plot() != Vector2.INF

func build_house() -> void:
	_plot_due = 0
	if can_build():
		stock.kayu -= HOUSE_COST
		_site(_plot, false)
		_plot_due = 0

# rumah roboh: lahannya bebas untuk dibangun lagi
func collapse_house(h: Dictionary) -> void:
	capacity -= 2 * (h.get("lvl", 1) - 1)
	h.gone = true
	h.node.queue_free()
	nodes.erase(h)
	selectables.erase(h)
	capacity -= 5
	for x in range(-1, 2):
		for z in range(-1, 2):
			nav.block(nav.cell(h.pos) + Vector2i(x, z), -1)
	_plot_due = 0

func _site(p: Vector2, done: bool) -> void:
	var h := Arch.make("rumah", 3, 3, side, Arch.urut)
	Arch.urut += 1
	var at := _place(h, p)
	_footprint(at)
	# geser penduduk yang tertimpa fondasi
	for u in units:
		if nav.solid(Vector2(u.position.x, u.position.z)):
			var c: Vector2i = nav.spot(u.position)
			u.position = Vector3(c.x + 0.5, terrain.get_height(c.x + 0.5, c.y + 0.5), c.y + 0.5)
			u.item.pos = u.position
			u.path.clear()
	var d := {"name": "Proyek Rumah", "pos": at, "height": 2.5, "radius": 1.8, "site": true, "progress": 0, "node": h}
	_add(d)
	d.scaffold = Fx.site(h, 3, 3)
	Fx.rise(h, 0.0)
	if done:
		d.progress = 14
		build_step(d)

func build_step(d: Dictionary) -> void:
	if not d.site:
		return
	if d.has("id"):
		kingdom.build_step(d)
		return
	d.progress += 1
	Fx.rise(d.node, minf(d.progress / 15.0, 1.0))
	Fx.dust(self, d.pos + Vector3.UP, Color(0.7,0.6,0.45))
	if d.progress >= 15:
		d.site = false
		d.scaffold.queue_free()
		d.name = "Rumah"
		capacity += 5

# sumber daya paling tipis yang masih tersedia
func scarce() -> String:
	var k := ["makanan", "kayu", "batu", "emas"].filter(func(r): return not find(r, store, []).is_empty())
	k.sort_custom(func(x, y): return stock[x] < stock[y])
	return k[0] if k else ""

func has_porter() -> bool:
	return units.any(func(u): return u.job == "angkut")

func find(job: String, from: Vector3, skip: Array) -> Dictionary:
	var best := {}
	var bd := 1e9
	for n in nodes:
		var ok: bool = n.get("site", false) if job == "bangun" else (n.get("pile", 0) > 0 if job == "angkut" else n.get("res", "") == job)
		var d := from.distance_squared_to(n.pos)
		if ok and d < bd and job != "bangun":  # menyebar, tidak berebut satu titik
			for u in units:
				if is_same(u.target, n): d += 40.0
		if ok and d < bd and not n in skip:
			best = n
			bd = d
	return best

func deplete(n: Dictionary) -> void:
	n.gone = true
	nodes.erase(n)
	selectables.erase(n)
	nav.block(nav.cell(n.pos), -1)
	if n.has("mm"):
		if n.res == "kayu":
			var full: Transform3D = n.awal if n.has("awal") else n.mm.get_instance_transform(n.i)
			get_tree().create_timer(150.0, false).timeout.connect(_regrow.bind(n, full))
		Fx.fell(n, self)
	elif n.has("node"):
		n.node.hide()

# pohon tumbuh lagi bila lahannya masih kosong
func _regrow(n: Dictionary, full: Transform3D) -> void:
	var c: Vector2i = nav.cell(n.pos)
	if nav.grid.is_point_solid(c):
		return
	n.erase("awal")
	n.erase("gone")
	n.amount = 40
	_add(n)
	nav.block(c, 1)
	var mm: MultiMesh = n.mm
	var i: int = n.i
	create_tween().tween_method(func(k: float): mm.set_instance_transform(i, Transform3D(full.basis.scaled(Vector3.ONE * k), full.origin)), 0.1, 1.0, 10.0)

# perintah ketuk saat penduduk terpilih
func command(selected: Array, hit: Dictionary, ground: Vector3) -> bool:
	var workers := selected.filter(func(s): return s.has("unit"))
	if workers.is_empty() or hit.has("unit"):
		return false
	var job: String = "bangun" if hit.get("site", false) else hit.get("res", "")
	for w in workers:
		if job == "":
			w.unit.move_to(ground)
		else:
			w.unit.order(job)
			w.unit.target = hit
	return true
