extends RefCounted
const F = preload("res://scripts/factions.gd")
const Factory = preload("res://scripts/world/mesh_factory.gd")

static var kulit = null
static var mats := {}
static var boxes := {}
static var baked := {}
static var vmat: StandardMaterial3D

# gabungkan bagian diam di bawah root menjadi satu mesh berwarna per titik (1 draw call).
# "keep" = simpul yang bergerak atau berubah sendiri (lengan, pinggul, alat); tidak ikut digabung.
static func bake(root: Node3D, keep: Array = []) -> void:
	var parts: Array = []
	_collect(root, Transform3D.IDENTITY, keep, parts)
	if parts.size() < 2:
		return
	if vmat == null:
		vmat = StandardMaterial3D.new()
		vmat.vertex_color_use_as_albedo = true
		vmat.vertex_color_is_srgb = true
		vmat.roughness = 0.95
	var key := parts.map(func(p): return [p[0].mesh.get_instance_id(), p[1], p[0].material_override.albedo_color]).hash()
	if not baked.has(key):
		baked[key] = _merge(parts)
	for p in parts:
		p[0].get_parent().remove_child(p[0])
		p[0].free()
	var mi := MeshInstance3D.new()
	mi.mesh = baked[key]
	mi.material_override = vmat
	root.add_child(mi)

static func _collect(n: Node, at: Transform3D, keep: Array, out: Array) -> void:
	for c in n.get_children():
		if c.has_meta("sendi"):
			continue
		if c in keep or not c is Node3D:
			continue
		var t: Transform3D = at * c.transform
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			out.append([c, t])
		_collect(c, t, keep, out)

static func _merge(parts: Array) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for p in parts:
		var src: Array = p[0].mesh.surface_get_arrays(0)
		var t: Transform3D = p[1]
		var first := points.size()
		points.append_array(t * (src[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		normals.append_array(Transform3D(t.basis.inverse().transposed(), Vector3.ZERO) * (src[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if p[0].material_override == vmat: # hasil gabungan sebelumnya: warnanya sudah ada di titik
			colors.append_array(src[Mesh.ARRAY_COLOR])
		else:
			var c := PackedColorArray()
			c.resize(src[Mesh.ARRAY_VERTEX].size())
			c.fill(p[0].material_override.albedo_color)
			colors.append_array(c)
		for i in src[Mesh.ARRAY_INDEX]:
			index.append(first + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	if not mats.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.95
		mats[color] = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats[color]
	mi.position = pos
	parent.add_child(mi)
	return mi

static func box(p: Node3D, s: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	if not boxes.has(s):
		boxes[s] = BoxMesh.new()
		boxes[s].size = s
	return part(p, boxes[s], pos, c)

static func house(barn := false) -> Node3D:
	var n := Node3D.new()
	var wood := Color(0.42, 0.27, 0.14)
	for x in [-1.1, 1.1]:
		for z in [-0.9, 0.9]:
			box(n, Vector3(0.2, 0.8, 0.2), Vector3(x, 0.4, z), wood.darkened(0.3))
	box(n, Vector3(2.7, 0.15, 2.3), Vector3(0, 0.85, 0), wood.darkened(0.1))
	box(n, Vector3(2.2, 1.1, 1.8), Vector3(0, 1.45, 0), Color(0.62, 0.48, 0.28) if barn else wood)
	box(n, Vector3(0.5, 0.8, 0.1), Vector3(0, 1.3, 0.92), Color(0.15, 0.09, 0.05))
	var roof := PrismMesh.new()
	roof.size = Vector3(3.2, 1.8 if barn else 1.2, 2.8)
	part(n, roof, Vector3(0, 2.0 + roof.size.y * 0.5, 0), Color(0.45, 0.16, 0.09) if barn else Color(0.22, 0.17, 0.11))
	return n

static func paddy() -> Node3D:
	var n := Node3D.new()
	var mud := Color(0.30, 0.21, 0.11)
	box(n, Vector3(5, 0.2, 5), Vector3.ZERO, mud)
	box(n, Vector3(4.7, 0.02, 4.7), Vector3(0, 0.11, 0), Color(0.24, 0.36, 0.33)).material_override.roughness = 0.12
	for k in [-2.4, 0.0, 2.4]:
		box(n, Vector3(0.18, 0.14, 5), Vector3(k, 0.12, 0), mud.lightened(0.15))
		box(n, Vector3(5, 0.14, 0.18), Vector3(0, 0.12, k), mud.lightened(0.15))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Factory.make("rumput")
	mm.instance_count = 49
	for i in 49:
		var size := Vector3(0.7, 0.65 + (i * 7 % 5) * 0.11, 0.7)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(size), Vector3(i % 7 * 0.66 - 1.98, 0.08, i / 7 * 0.66 - 1.98)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.add_to_group("detail")
	n.add_child(mi)
	return n

# busana per wilayah: baju ("" = dada terbuka), kain, selempang, tutup kepala, warnanya
const BUSANA := {
	"majapahit": ["8c2f1c", "4a2a14", "e8b83a", "gelung", "e8b83a"],
	"sriwijaya": ["6d2a78", "8a1c28", "e8b83a", "tanjak", "8a1c28"],
	"mataram": ["", "d8c8a0", "c07818", "gelung", "c07818"],
	"sunda": ["1c1a18", "26221e", "2f7d48", "iket", "1d2f5c"],
	"": ["d9ccad", "4a3626", "8a6a3a", "caping", "cca859"]}
static var rounds := {}

static func _round(p: Node3D, key: Array, pos: Vector3, c: Color) -> MeshInstance3D:
	if not rounds.has(key):
		var m
		if key[0] == "kapsul":
			m = CapsuleMesh.new()
			m.radius = key[1]
			m.height = key[2]
			m.radial_segments = 8
			m.rings = 2
		elif key[0] == "bola":
			m = SphereMesh.new()
			m.radius = key[1]
			m.height = key[1] * 2.0
			m.radial_segments = 10
			m.rings = 5
		else:
			m = CylinderMesh.new()
			m.bottom_radius = key[1]
			m.top_radius = key[2]
			m.height = key[3]
			m.radial_segments = 10
			m.rings = 1
		rounds[key] = m
	var mi := part(p, rounds[key], pos, c)
	if key[1] < 0.1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func capsule(p: Node3D, r: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	return _round(p, ["kapsul", r, h], pos, c)

static func ball(p: Node3D, r: float, pos: Vector3, c: Color) -> MeshInstance3D:
	return _round(p, ["bola", r], pos, c)

static func tube(p: Node3D, bottom: float, top: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	return _round(p, ["tabung", bottom, top, h], pos, c)

# tubuh berproporsi manusia: pinggul, lutut, dan lengan bersendi
static func figure(p: Node3D, id: String, hips: Array, arm: Node3D, y := 0.0, tint = null, spread := 0.12) -> void:
	var s: Array = BUSANA.get(id, BUSANA[""])
	var skin: Color = kulit if kulit != null else Color(0.62, 0.42, 0.27).darkened((randi() % 4) * 0.06)
	var hair := Color(0.07, 0.05, 0.04)
	var kain := Color(s[1])
	var hias := Color(s[2])
	var bare: bool = s[0] == "" and tint == null
	var top: Color = skin if bare else (tint if tint != null else Color(s[0]))
	for x in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(x * (spread if spread > 0.2 else spread * 0.8), 0.66 + y, 0)
		p.add_child(hip)
		tube(hip, 0.062, 0.095, 0.34, Vector3(0, -0.16, 0), kain)
		var lutut := Node3D.new()
		lutut.position = Vector3(0, -0.32, 0)
		lutut.set_meta("sendi", true)
		hip.add_child(lutut)
		ball(lutut, 0.062, Vector3.ZERO, kain)
		tube(lutut, 0.036, 0.058, 0.3, Vector3(0, -0.15, 0), skin)
		ball(lutut, 0.052, Vector3(0, -0.1, -0.012), skin).scale = Vector3(1, 1.7, 1)
		ball(lutut, 0.055, Vector3(0, -0.31, 0.045), skin.darkened(0.12)).scale = Vector3(0.95, 0.55, 1.9)
		bake(lutut)
		hip.set_meta("lutut", lutut)
		if spread > 0.2:
			hip.rotation.x = -0.9
			lutut.rotation.x = 1.1
		hips.append(hip)
	tube(p, 0.21, 0.16, 0.34, Vector3(0, 0.66 + y, 0), kain).scale = Vector3(1, 1, 0.8)
	tube(p, 0.212, 0.212, 0.035, Vector3(0, 0.5 + y, 0), hias).scale = Vector3(1, 1, 0.8)
	box(p, Vector3(0.1, 0.24, 0.02), Vector3(0, 0.64 + y, 0.165), hias)
	tube(p, 0.148, 0.2, 0.36, Vector3(0, 0.97 + y, 0), top).scale = Vector3(1, 1, 0.7)
	ball(p, 0.2, Vector3(0, 1.13 + y, 0), top).scale = Vector3(1.12, 0.65, 0.7)
	tube(p, 0.165, 0.165, 0.07, Vector3(0, 0.82 + y, 0), hias).scale = Vector3(1, 1, 0.76)
	if bare:
		box(p, Vector3(0.055, 0.42, 0.02), Vector3(0, 1.02 + y, 0.138), hias).rotation.z = 0.7
	tube(p, 0.058, 0.05, 0.12, Vector3(0, 1.25 + y, 0), skin)
	ball(p, 0.13, Vector3(0, 1.4 + y, 0), skin).scale = Vector3(0.95, 1.15, 0.98)
	ball(p, 0.085, Vector3(0, 1.345 + y, 0.03), skin).scale = Vector3(1.1, 0.8, 1.05)
	ball(p, 0.135, Vector3(0, 1.44 + y, -0.025), hair)
	for x in [-1.0, 1.0]:
		ball(p, 0.018, Vector3(x * 0.042, 1.42 + y, 0.114), Color(0.9, 0.86, 0.8)).scale = Vector3(1.2, 0.7, 0.6)
		ball(p, 0.008, Vector3(x * 0.042, 1.42 + y, 0.125), hair)
		box(p, Vector3(0.045, 0.01, 0.012), Vector3(x * 0.043, 1.447 + y, 0.12), hair)
		ball(p, 0.028, Vector3(x * 0.125, 1.4 + y, 0), skin).scale = Vector3(0.5, 1.2, 0.8)
	tube(p, 0.022, 0.009, 0.055, Vector3(0, 1.39 + y, 0.125), skin.darkened(0.07))
	box(p, Vector3(0.048, 0.012, 0.012), Vector3(0, 1.347 + y, 0.12), Color(0.45, 0.2, 0.17))
	if randi() % 3 == 0:
		box(p, Vector3(0.07, 0.014, 0.014), Vector3(0, 1.366 + y, 0.124), hair)
	var c := Color(s[4])
	match s[3]:
		"caping":
			tube(p, 0.31, 0.015, 0.17, Vector3(0, 1.58 + y, 0), c)
		"gelung":
			ball(p, 0.07, Vector3(0, 1.58 + y, -0.05), hair)
			tube(p, 0.135, 0.132, 0.04, Vector3(0, 1.5 + y, -0.015), c)
		"tanjak":
			tube(p, 0.14, 0.12, 0.1, Vector3(0, 1.53 + y, -0.015), c)
			tube(p, 0.075, 0.0, 0.23, Vector3(0.06, 1.66 + y, 0), c).rotation.z = -0.4
		"iket":
			tube(p, 0.14, 0.12, 0.1, Vector3(0, 1.52 + y, -0.015), c)
			ball(p, 0.045, Vector3(0, 1.52 + y, -0.16), c)
	var lengan := Node3D.new()
	for x in [-1.0, 1.0]:
		var n: Node3D = lengan if x < 0.0 else arm
		n.position = Vector3(x * 0.25, 1.15 + y, 0)
		p.add_child(n)
		ball(n, 0.066, Vector3.ZERO, top)
		tube(n, 0.042, 0.062, 0.25, Vector3(x * 0.012, -0.12, 0), top).rotation.z = x * 0.08
		tube(n, 0.029, 0.044, 0.23, Vector3(x * 0.02, -0.33, 0.025), skin).rotation.x = -0.22
		tube(n, 0.037, 0.037, 0.03, Vector3(x * 0.02, -0.4, 0.042), hias)
		ball(n, 0.037, Vector3(x * 0.022, -0.47, 0.058), skin).scale = Vector3(0.8, 1.25, 0.9)
		ball(n, 0.016, Vector3(0, -0.455, 0.085), skin)
	lengan.set_meta("sendi", true)
	bake(lengan)
	hips[-1].set_meta("lengan", lengan)

# lutut menekuk dan lengan kiri berayun mengikuti langkah
static func tekuk(hips: Array) -> void:
	for h in hips:
		var r: float = h.rotation.x
		if h.has_meta("lutut"):
			h.get_meta("lutut").rotation.x = -r if r < -1.0 else maxf(0.0, r) * 1.3 + absf(r) * 0.25
		if h.has_meta("lengan"):
			h.get_meta("lengan").rotation.x = clampf(r, -0.6, 0.6) * 0.8

# petani/pekerja: baju tetap sesuai wilayah, tugas terlihat dari alatnya
static func person(u: Node3D) -> void:
	var side: int = u.eco.side
	u.arm = Node3D.new()
	figure(u, F.ids[side], u.legs, u.arm)
	if side == 1:
		tube(u, 0.19, 0.19, 0.08, Vector3(0, 1.08, 0), Color(0.8, 0.05, 0.05))
	var wood := Color(0.35, 0.22, 0.1)
	var iron := Color(0.5, 0.52, 0.56)
	var heads := {"makanan": [Vector3(0.24, 0.05, 0.1), iron], "kayu": [Vector3(0.05, 0.26, 0.16), iron], "batu": [Vector3(0.06, 0.44, 0.07), iron.darkened(0.3)], "bangun": [Vector3(0.14, 0.22, 0.14), wood.darkened(0.3)]}
	# perlengkapan pekerja: ikat kepala, kantong alat, handuk bahu
	tube(u, 0.133, 0.133, 0.04, Vector3(0, 1.49, 0), Color(0.82, 0.76, 0.62))
	box(u, Vector3(0.13, 0.15, 0.08), Vector3(-0.17, 0.74, 0.13), wood)
	box(u, Vector3(0.025, 0.16, 0.025), Vector3(-0.17, 0.85, 0.14), iron)
	box(u, Vector3(0.11, 0.3, 0.3), Vector3(-0.15, 1.2, 0), Color(0.8, 0.74, 0.6))
	var tools := {}
	for job in heads:
		var n := Node3D.new()
		u.arm.add_child(n)
		tube(n, 0.028, 0.028, 0.62, Vector3(0, -0.45, 0.25), wood).rotation.x = PI / 2
		box(n, heads[job][0], Vector3(0, -0.45, 0.55), heads[job][1])
		n.visible = false
		tools[job] = n
	u.set_meta("alat", tools)
	u.pack = tube(u, 0.15, 0.22, 0.34, Vector3(0, 1.0, -0.27), Color.WHITE)
	u.pack.material_override = u.pack.material_override.duplicate()
	var keep: Array = u.legs + [u.arm, u.pack] + tools.values()
	bake(u, keep)
	for n in u.legs + tools.values():
		bake(n)
	bake(u.arm, tools.values())

static func hold(u: Node3D, job: String) -> void:
	var tools: Dictionary = u.get_meta("alat", {})
	for k in tools:
		tools[k].visible = k == ("batu" if job == "emas" else job)
