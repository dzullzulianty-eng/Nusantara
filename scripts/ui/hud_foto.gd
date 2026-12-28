extends CanvasLayer
# potret, panel status, ikon perintah, level bangunan (1-4) dan ornamen per kerajaan
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const MAKS := 4
const WARNA := {"majapahit": Color(0.65,0.12,0.08), "sriwijaya": Color(0.55,0.08,0.3), "mataram": Color(0.1,0.32,0.18)}
const IKON := {"Serang": "serang", "Bertahan": "bertahan", "Bangun": "bangun", "Teknologi": "ik_gerigi", "Jual": "emas", "Formasi": "ik_benteng", "Ikuti": "warga", "Batal": "ik_pintu", "Tutup": "ik_pintu", "Level": "ik_piala", "Musuh": "ik_peta"}
var g: Dictionary
var naik := Button.new()
var status := Label.new()
var bingkai := SubViewportContainer.new()
var view := SubViewport.new()
var cam := Camera3D.new()
var model: Node3D
var pilih = null
var jeda := 0.0

func _ready() -> void:
	var hud = g.hud
	hud._button(naik, "")
	hud.dock(naik)
	hud.tools.add_child(naik)
	naik.pressed.connect(func():
		if pilih != null: tingkatkan(pilih))
	add_child(status)
	status.position = Vector2(10, 82)
	status.add_theme_stylebox_override("normal", hud._style(Color.BLACK, 18))
	status.add_theme_color_override("font_color", Color(0.97, 0.9, 0.7))
	bingkai.custom_minimum_size = Vector2(150, 190)
	bingkai.stretch = true
	bingkai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.own_world_3d = true
	view.transparent_bg = true
	bingkai.add_child(view)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(cam)
	var sinar := DirectionalLight3D.new()
	sinar.rotation_degrees = Vector3(-40, 30, 0)
	view.add_child(sinar)
	var slot: Control = hud.panel.get_parent()
	slot.get_parent().add_child(bingkai)
	slot.get_parent().move_child(bingkai, slot.get_index())

func bangunan(it) -> bool:
	return it != null and it.has("node") and it.has("site") and not it.site and not it.get("gone", false)

func biaya(l: int) -> Dictionary:
	return {"kayu": 60 * l, "batu": 40 * l, "emas": 20 * (l - 1)}

func _process(d: float) -> void:
	var sel: Array = g.selection.selected
	var satu = sel[0] if sel.size() == 1 else null
	if not is_same(satu, pilih):
		pilih = satu
		potret()
	jeda -= d
	if jeda > 0.0:
		return
	jeda = 0.3
	naik.visible = bangunan(pilih)
	if naik.visible:
		var l: int = pilih.get("lvl", 1)
		var b := biaya(l)
		naik.disabled = l >= MAKS or not cukup(b)
		naik.text = "Level Maks 4" if l >= MAKS else "Level %d\n%dK %dB %dE" % [l + 1, b.kayu, b.batu, b.emas]
	var id: String = F.ids[0]
	g.waktu.label.hide()
	status.text = g.waktu.label.text + "\n%s\nWarga %d · Prajurit %d\nMusuh %d" % [F.info(0).nama if id else "Desa", g.eco.units.size(),
		g.army.own().filter(func(s): return s.type != "bangunan").size(),
		g.army.list.filter(func(s): return s.team != 0 and s.type != "bangunan" and s.hp > 0).size()]
	g.hud.stats.get_theme_stylebox("normal").bg_color = WARNA.get(id, Color(0.55, 0.07, 0.05))
	for t in g.hud.bottom.find_children("*", "Button", true, false):
		if t.icon == null:
			for k in IKON:
				if k in t.text:
					g.hud.icon(t, IKON[k], 22)
					break

func potret() -> void:
	if is_instance_valid(model):
		model.queue_free()
	model = null
	var asal: Node3D = null
	var tinggi := 2.4
	if pilih != null:
		if pilih.has("mil") and is_instance_valid(pilih.mil): asal = pilih.mil.body
		elif pilih.has("unit"): asal = pilih.unit
		elif pilih.has("node"):
			asal = pilih.node
			tinggi = pilih.radius * 3.6
	bingkai.visible = asal != null
	if asal:
		model = asal.duplicate(0)
		view.add_child(model)
		model.transform = Transform3D.IDENTITY
		cam.size = tinggi
		cam.position = Vector3(5, tinggi * 0.4 + 3, 7)
		cam.look_at(Vector3(0, tinggi * 0.35, 0))

func cukup(b: Dictionary) -> bool:
	return b.keys().all(func(k): return g.eco.stock[k] >= b[k])

func tingkatkan(d: Dictionary) -> bool:
	var l: int = d.get("lvl", 1)
	if not bangunan(d) or l >= MAKS or not cukup(biaya(l)):
		return false
	for k in biaya(l):
		g.eco.stock[k] -= biaya(l)[k]
	pasang(d, l + 1, true)
	pilih = null
	return true

func pasang(d: Dictionary, l: int, pulih: bool) -> void:
	var tambah: int = l - d.get("lvl", 1)
	d.lvl = l
	if d.get("id", "rumah") in ["rumah", "balai", "benteng", "lumbung"]:
		g.eco.capacity += 2 * tambah
	if d.has("s"):
		var h := int(d.s.max_hp * 0.25 * tambah)
		d.s.max_hp += h
		if pulih: d.s.hp += h
	d.name = d.name.get_slice(" · ", 0) + " · Lv %d" % l
	hias(d.node, l, d.radius)

func kotak(p: Node3D, s: Vector3, at: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	box.material = mat
	m.mesh = box
	m.position = at
	p.add_child(m)

func hias(node: Node3D, l: int, r: float) -> void:
	if node.has_node("Hiasan"):
		var lama := node.get_node("Hiasan")
		node.remove_child(lama)
		lama.queue_free()
	var puncak := 2.5
	for m in node.find_children("*", "MeshInstance3D", false, false):
		puncak = maxf(puncak, (m.transform * m.get_aabb()).end.y)
	var h := Node3D.new()
	h.name = "Hiasan"
	node.add_child(h)
	var id: String = F.ids[0]
	var warna: Color = WARNA.get(id, Color(0.55, 0.07, 0.05))
	var batu := Color(0.62,0.3,0.2) if id in ["", "majapahit"] else Color(0.45,0.45,0.43)
	var emas := Color(0.95, 0.72, 0.2)
	kotak(h, Vector3(r * 2.1, 0.16, r * 2.1), Vector3(0, 0.08, 0), batu)
	for x in [-r, r]:
		for z in [-r, r]:
			kotak(h, Vector3(0.22, 0.9, 0.22), Vector3(x, 0.45, z), batu)
			kotak(h, Vector3(0.34, 0.18, 0.34), Vector3(x, 0.98, z), emas if l == MAKS else warna)
			if l == MAKS:  # umbul-umbul
				kotak(h, Vector3(0.06, 1.8, 0.06), Vector3(x, 1.9, z), emas)
				kotak(h, Vector3(0.45, 0.8, 0.04), Vector3(x + 0.25, 2.3, z), warna)
	if l >= 3:
		for x in [-r * 0.55, r * 0.55]:
			var at := Vector3(x, 0, r + 0.25)
			if id == "sriwijaya":  # stupa
				Models.tube(h, 0.36, 0.3, 0.5, at + Vector3(0, 0.25, 0), batu)
				Models.capsule(h, 0.28, 0.6, at + Vector3(0, 0.7, 0), batu)
				Models.tube(h, 0.1, 0.0, 0.8, at + Vector3(0, 1.35, 0), emas)
			else:  # candi bentar (Majapahit) / candi bertingkat
				for i in 4:
					var w := 0.7 - i * 0.13
					var geser: float = signf(x) * i * 0.06 if id in ["", "majapahit"] else 0.0
					kotak(h, Vector3(w, 0.36, w), at + Vector3(geser, 0.18 + i * 0.36, 0), batu if i % 2 == 0 else batu.lightened(0.15))
				kotak(h, Vector3(0.12, 0.3, 0.12), at + Vector3(0, 1.6, 0), emas)
	if l == MAKS:  # mahkota atap
		for i in 3:
			Models.tube(h, 0.5 - i * 0.14, 0.2 - i * 0.07, 0.35, Vector3(0, puncak + 0.15 + i * 0.32, 0), emas)

func semua() -> Array:
	return g.eco.nodes.filter(func(n): return n.has("site"))

func simpan() -> Array:
	return semua().filter(func(n): return n.get("lvl", 1) > 1).map(func(n): return [n.pos, n.lvl])

func muat(data: Array) -> void:
	for x in data:
		for n in semua():
			if n.pos.distance_to(x[0]) < 0.1:
				pasang(n, x[1], false)
