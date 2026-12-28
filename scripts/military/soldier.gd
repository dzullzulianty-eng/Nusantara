extends Node3D
const D = preload("res://scripts/data.gd")
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const Arch = preload("res://scripts/economy/arch.gd")
const T := D.UNITS
const J = preload("res://scripts/world/desa_survival.gd")
static var meshes := {}
var a
var type := ""
var team := 0
var hp := 0
var max_hp := 0
var order := "idle"
var dest := Vector2.ZERO
var goal := Vector2.INF
var path := PackedVector2Array()
var target
var leader
var cargo: Array = []
var item := {}
var cool := 0.0
var swing := 0.0
var think := 0.0
var flash := 0.0
var run := 0.0
var radius := 0.0
var atk := 1.0
var plate := 0
var t := 0.0
var body := Node3D.new()
var arm := Node3D.new()
var bar: MeshInstance3D
var legs: Array = []
var st: Array
var level := 0
var crit := 0.0
var chief := false

func ship() -> bool:
	return type in ["angkut", "perang"]

func p2() -> Vector2:
	return Vector2(position.x, position.z)

func b(p: Node3D, s: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	if not meshes.has(s):
		meshes[s] = BoxMesh.new()
		meshes[s].size = s
	return Arch.add(p, meshes[s], at, c)

func setup(kind: String, side: int) -> void:
	type = kind
	team = side
	st = T[type].duplicate()
	if type == "pahlawan" and F.HERO.has(F.ids[side]):
		var h: Array = F.HERO[F.ids[side]]
		st[1] = h[0]
		st[2] = h[1]
		st[3] = h[2]
		st[5] = h[3]
		st[7] = h[4]
	max_hp = int(st[1] * F.unit(team, type)[0] * (1.0 + 0.15 * F.age[team]))
	hp = max_hp
	add_child(body)
	var cloth: Color = Color(0.75,0.1,0.08) if team else {"penjaga": Color(0.9,0.7,0.2), "khusus": Color(0.08,0.08,0.1)}.get(type, Color(0.1,0.3,0.65))
	if F.ids[team]: cloth = Color(F.info(team).warna)
	var wood := Color(0.35,0.2,0.1)
	var iron := Color(0.65,0.67,0.7)
	var skin := Color(0.55,0.35,0.22)
	if ship():
		b(body, Vector3(1.3,0.6,3.4), Vector3(0,0.3,0), wood)
		b(body, Vector3(0.7,0.5,0.9), Vector3(0,0.55,1.9), wood)
		for z in ([-0.7, 0.8] if type == "perang" else [0.0]):
			b(body, Vector3(0.12,2.4,0.12), Vector3(0,1.7,z), wood)
			b(body, Vector3(1.5,1.3,0.06), Vector3(0,2.0,z), cloth)
		for x in [-1.1, 1.1]:
			b(body, Vector3(0.16,0.16,2.8), Vector3(x,0.12,0), wood.lightened(0.15))
		for z in [-0.9, 0.9]:
			b(body, Vector3(2.3,0.09,0.12), Vector3(0,0.5,z), wood)
		b(body, Vector3(0.6,0.9,0.4), Vector3(0,0.8,-1.7), wood.darkened(0.2))
		if type == "perang":
			b(body, Vector3(1.8,0.2,0.25), Vector3(0,0.75,0.2), iron.darkened(0.6))
	elif type == "ketapel":
		b(body, Vector3(1.0,0.25,1.6), Vector3(0,0.45,0), wood)
		for x in [-0.6, 0.6]:
			for z in [-0.55, 0.55]:
				b(body, Vector3(0.16,0.55,0.55), Vector3(x,0.28,z), wood.darkened(0.4))
		b(body, Vector3(0.1,0.6,0.1), Vector3(0,0.8,0.2), wood)
		b(body, Vector3(0.7,0.2,0.1), Vector3(0,1.15,0.2), cloth)
		arm.position = Vector3(0,0.7,0.3)
		body.add_child(arm)
		b(arm, Vector3(0.12,0.12,1.5), Vector3(0,0.35,-0.5), wood)
		b(arm, Vector3(0.32,0.32,0.32), Vector3(0,0.45,-1.25), iron.darkened(0.5))
	else:
		var y := 0.0
		if type == "kuda":
			y = 0.55
			Models.capsule(body, 0.28, 1.35, Vector3(0, 0.8, 0), wood).rotation.x = PI / 2
			Models.capsule(body, 0.14, 0.7, Vector3(0, 1.15, 0.65), wood).rotation.x = 0.5
			Models.capsule(body, 0.12, 0.44, Vector3(0, 1.45, 0.9), wood).rotation.x = PI / 2
			Models.capsule(body, 0.06, 0.6, Vector3(0, 0.75, -0.75), wood.darkened(0.5)).rotation.x = 0.5
			for x in [-0.18, 0.18]:
				for z in [-0.4, 0.4]:
					var hip := Node3D.new()
					hip.position = Vector3(x, 0.65, z)
					body.add_child(hip)
					Models.tube(hip, 0.06, 0.09, 0.65, Vector3(0, -0.32, 0), wood.darkened(0.3))
					legs.append(hip)
		if type == "zombie":
			cloth = Color(0.23, 0.2, 0.17)
			Models.kulit = Color(0.42, 0.55, 0.32)
		var rider: Array = []
		Models.figure(body, F.ids[team], rider if y else legs, arm, y, cloth, 0.3 if y else 0.12)
		Models.kulit = null
		match "panah" if type == "pahlawan" and st[3] > 3.0 else type:
			"zombie":
				pass
			"tombak", "kuda":
				b(arm, Vector3(0.06,0.06,2.0), Vector3(0,-0.4,0.5), wood)
				b(arm, Vector3(0.09,0.09,0.3), Vector3(0,-0.4,1.6), iron)
			"panah":
				for k in [-1, 0, 1]:
					b(arm, Vector3(0.06,0.34,0.06), Vector3(0,-0.4 + k * 0.3,0.35 - absi(k) * 0.14), wood)
			_:
				b(arm, Vector3(0.06,0.14,0.8 if type != "khusus" else 0.5), Vector3(0,-0.42,0.4), iron)
		if type in ["pedang", "penjaga"]:
			Models.tube(body, 0.3, 0.3, 0.06, Vector3(-0.36, 0.92, 0.14), wood.lightened(0.2)).rotation.x = PI / 2
			Models.ball(body, 0.08, Vector3(-0.36, 0.92, 0.18), Color(0.85, 0.68, 0.22))
		if not type in ["kuda", "zombie"]:
			var metal := Color(0.85, 0.66, 0.22) if type in ["penjaga", "khusus", "pahlawan"] else Color(0.36, 0.24, 0.14)
			b(body, Vector3(0.3, 0.3, 0.05), Vector3(0, 1.02, 0.2), metal)
			for x in [-0.25, 0.25]:
				Models.ball(body, 0.11, Vector3(x, 1.18, 0), metal)
			b(body, Vector3(0.05, 0.34, 0.05), Vector3(0.14, 0.86, -0.23), wood).rotation.z = 0.6
			b(body, Vector3(0.06, 0.1, 0.06), Vector3(0.04, 1.02, -0.23), Color(0.85, 0.66, 0.22)).rotation.z = 0.6
		if type == "panah":
			Models.tube(body, 0.08, 0.1, 0.5, Vector3(-0.1, 1.05, -0.27), wood).rotation.z = 0.4
		if type == "pahlawan":
			var gold := Color(0.95, 0.74, 0.2)
			b(body, Vector3(0.52, 0.8, 0.04), Vector3(0, 0.8, -0.29), cloth.darkened(0.3))
			Models.tube(body, 0.2, 0.17, 0.1, Vector3(0, 1.55, 0), gold)
			Models.tube(body, 0.06, 0.0, 0.2, Vector3(0, 1.72, 0), gold)
			b(arm, Vector3(0.09, 0.05, 0.25), Vector3(0, -0.42, 0.12), gold)
			scale = Vector3.ONE * 1.25
	bake_body()
	bar = b(self, Vector3(1.0,0.09,0.09), Vector3(0, 3.2 if ship() else 2.3, 0), Color(0.9,0.15,0.1) if team else Color(0.2,0.85,0.25))
	bar.visible = false
	item = {"name": F.TOKOH[F.ids[team]][0] if type == "pahlawan" and F.ids[team] else F.title(team, type, st[0]) + (" (musuh)" if team else ""), "pos": position, "height": 1.8, "radius": 1.6 if ship() else 0.8, "mil": self}

# badan, lengan, dan tiap kaki masing-masing jadi satu mesh
func bake_body() -> void:
	Models.bake(body, [arm] + legs)
	Models.bake(arm)
	for leg in legs:
		Models.bake(leg)

func leashed() -> bool:
	return team == 0 and a.leash > 0.0 and not ship()

func command(o: String, p := Vector2.ZERO, who = null) -> void:
	if leashed() and o != "idle":
		p = a.home + (p - a.home).limit_length(a.leash)
	order = o
	dest = p
	target = who if o == "attack" else null
	leader = who if o == "follow" else null
	goal = Vector2.INF
	path.clear()

func alive(u) -> bool:
	return is_instance_valid(u) and u.hp > 0 and u.visible

func tick(d: float) -> void:
	t += d
	cool -= d
	think -= d
	flash -= d
	if not alive(target):
		target = null
		if order == "attack": order = "idle"
	if order == "follow" and not alive(leader): order = "idle"
	if leashed():
		if target and target.p2().distance_to(a.home) > a.leash + st[3]:
			target = null
			if order == "attack": order = "idle"
		if p2().distance_to(a.home) > a.leash + 1.0 and order != "move":
			command("move", a.home)
	if think <= 0.0:
		think = 0.3 + randf() * 0.2
		if type == "pahlawan" and hp > 0: hp = mini(max_hp, hp + 3)  # pulih sendiri
		if st[2] > 0 and target == null and order != "move" and order != "board":
			target = a.nearest(self)
	if swing > 0.0:
		swing -= d
		if swing <= 0.0: strike()
	var go := Vector2.INF
	var busy := false
	var reach: float = st[3]
	if target and order != "move":
		var far: float = p2().distance_to(target.p2()) - target.radius
		if order == "hold" and target.p2().distance_to(dest) > maxf(reach, 6.0):
			target = null
		elif far <= reach:
			busy = true
			rotation.y = lerp_angle(rotation.y, atan2(target.position.x - position.x, target.position.z - position.z), 0.25)
			if cool <= 0.0:
				cool = st[4]
				swing = cool * 0.4
			elif reach < 3.0 and swing <= 0.0 and cool > 0.4:
				# gerak menyamping agar duel terlihat hidup
				shift((target.p2() - p2()).orthogonal().normalized() * sin(t * 2.0 + get_instance_id() % 7) * 0.7 * d)
		else:
			go = target.p2()
	if go == Vector2.INF and not busy:
		match order:
			"move", "amove":
				go = dest
				if p2().distance_to(dest) < 0.7: order = "idle"; go = Vector2.INF
			"hold":
				if p2().distance_to(dest) > 0.5: go = dest
			"follow":
				if p2().distance_to(leader.p2()) > 2.5: go = leader.p2()
			"board":
				if alive(leader): go = leader.p2()
				if alive(leader) and p2().distance_to(leader.p2()) < 6.0 and leader.cargo.size() < 8:
					a.board(self, leader)
					return
	var moving := go != Vector2.INF and walk(go, d)
	run = run + d if moving else (run if busy else 0.0)
	animate(moving)
	item.pos = position

func shift(v: Vector2) -> bool:
	var q := p2() + v
	var n = a.sea if ship() else a.eco.nav
	if absf(q.x) > 111.0 or absf(q.y) > 111.0 or n.solid(q):
		return false
	position = Vector3(q.x, a.ground(q, ship()), q.y)
	return true

func walk(to: Vector2, d: float) -> bool:
	var n = a.sea if ship() else a.eco.nav
	if (goal.distance_to(to) > 1.5 or path.is_empty()) and a.budget > 0:
		a.budget -= 1
		goal = to
		path = n.path(position, n.spot(Vector3(to.x, 0, to.y)))
		if path.size() > 1: path.remove_at(0)
		if path.is_empty():
			order = "idle"
			target = null
	if path.is_empty():
		return false
	var next := path[0]
	var step := minf(p2().distance_to(next), st[7] * d)
	var v := p2().direction_to(next) * step
	if step > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), 0.25)
		if not shift(v):
			path.clear()
			return false
	if p2().distance_to(next) < 0.15:
		path.remove_at(0)
		# tujuan petak terisi: anggap sampai bila sudah paling dekat
		if path.is_empty() and order in ["move", "amove"] and to == dest and p2().distance_to(dest) < 2.0: order = "idle"
	return true

func animate(moving: bool) -> void:
	var k: float = swing / (st[4] * 0.4) if swing > 0.0 else 0.0
	body.position.y = absf(sin(t * 9.0)) * 0.08 if moving and not ship() else (sin(t * 1.7) * 0.07 if ship() else 0.0)
	body.scale.y = 1.0 + sin(t * 2.2) * 0.015
	body.position.z = (1.0 - k) * 0.25 * sin(k * PI) if swing > 0.0 and st[3] < 3.0 else 0.0
	body.rotation.x = lerpf(body.rotation.x, -0.35 if flash > 0.0 else (0.25 * k if swing > 0.0 else 0.0), 0.3)
	body.rotation.z = sin(t * 2.0) * 0.04 if ship() else 0.0
	arm.rotation.x = lerpf(arm.rotation.x, -2.2 * k if swing > 0.0 else (-1.4 if type == "zombie" else 0.0), 0.45)
	for i in legs.size():
		legs[i].rotation.x = lerpf(legs[i].rotation.x, sin(t * 10.0 + i * PI) * 0.6 if moving else 0.0, 0.4)
	Models.tekuk(legs)
	bar.visible = hp < max_hp and body.visible
	bar.scale.x = maxf(0.05, float(hp) / max_hp)
	bar.global_rotation.y = PI / 4

# serangan dan armor yang benar-benar dipakai (tanpa bonus sesaat: kritis, tombak vs kuda, terjangan)
func damage() -> float:
	var dmg: float = st[D.DMG] * atk * F.unit(team, type)[1] * (1.0 + 0.15 * F.age[team])
	if team == 0: dmg *= a.king_bonus
	if team == 0 and F.knows(0, "formasi") and a.form == 2: dmg *= 1.1
	return dmg

func defense() -> int:
	return int(st[D.ARMOR]) + plate + F.armor(team, a.form)

func strike() -> void:
	if not alive(target):
		return
	var dmg := damage()
	if type == "ketapel" and target.type == "bangunan": dmg *= 3.0
	if randf() < crit: dmg *= 2.0
	if type == "tombak" and target.type == "kuda": dmg *= 2.0
	if type == "kuda" and run > 1.0: dmg *= 1.6
	run = 0.0
	if st[3] > 3.0:
		a.shoot(self, target, int(dmg))
	elif p2().distance_to(target.p2()) - target.radius <= st[3] + 0.7:
		target.hurt(int(dmg), self)

func hurt(dmg: int, from) -> void:
	if hp <= 0:
		return
	hp -= maxi(1, dmg - defense())
	flash = 0.15
	if hp <= 0:
		if is_instance_valid(from) and from.has_meta("jiwa"):
			from.get_script().J.catat(from)
		a.die(self)
	elif target == null and st[2] > 0 and order != "move" and alive(from) and (from.ship() == ship() or st[3] > 3.0):
		target = from

# keadaan lengkap untuk simpan/muat; urutan 0-8 sama dengan simpanan lama
func snapshot() -> Array:
	return [type, team, p2(), hp, atk / get_meta("faktor", 1.0) * (1.25 if has_meta("lapar") else 1.0), plate, cargo.map(func(c): return c.snapshot()), level, chief,
		{"max_hp": max_hp, "stats": st.slice(D.HP, D.SPEED + 1), "crit": crit, "seen": has_meta("seen"), "jiwa": get_meta("jiwa", {}), "lahir": get_meta("lahir", 0)}]

# dipanggil pada unit baru: tampilan dipulihkan lewat upgrade, angka disalin persis
func restore(x: Array) -> void:
	if x.size() > 8:
		for i in x[7]:
			upgrade()
		if x[8]:
			promote()
	if x.size() > 9:
		var more: Dictionary = x[9]
		max_hp = more.max_hp
		for i in more.stats.size():
			st[D.HP + i] = more.stats[i]
		crit = more.crit
		if more.seen:
			set_meta("seen", true)
	if x.size() > 9 and x[9].get("jiwa", {}):
		set_meta("jiwa", x[9].jiwa.duplicate())
		J.label(self)
	if x.size() > 9 and x[9].get("lahir", 0) != 0:
		set_meta("lahir", x[9].lahir)
	hp = x[3]
	atk = x[4]
	plate = x[5]

# peningkatan diri (hanya dipanggil oleh mode survival)
func upgrade() -> void:
	if level >= 6 or ship() or type == "ketapel":
		return
	var kind: String = ["zirah", "panah" if st[3] > 3.0 else "pedang", "kritis"][level % 3]
	level += 1
	var y := 0.55 if type == "kuda" else 0.0
	var iron := Color(0.7, 0.73, 0.78)
	match kind:
		"zirah":
			st[5] += 3
			max_hp += 30
			hp += 30
			b(body, Vector3(0.36, 0.38, 0.05), Vector3(0, 1.0 + y, 0.23 + level * 0.004), iron)
			for x in [-0.28, 0.28]:
				b(body, Vector3(0.19, 0.09, 0.27), Vector3(x, 1.25 + y + level * 0.005, 0), iron)
		"pedang":
			st[2] = int(st[2] * 1.25)
			b(arm, Vector3(0.09, 0.04, 0.9), Vector3(0, -0.3, 0.5), Color(0.85, 0.92, 1.0))
		"panah":
			st[2] += 4
			st[3] += 1.0
			b(body, Vector3(0.15, 0.55, 0.15), Vector3(0.14, 1.1 + y, -0.32), Color(0.45, 0.22, 0.1))
		"kritis":
			crit += 0.15
			b(body, Vector3(0.06, 0.22, 0.22), Vector3(0, 1.74 + y, -0.03), Color(0.9, 0.1, 0.08))
	bake_body()

func promote() -> void:
	chief = true
	st[2] = int(st[2] * 1.3)
	max_hp = int(max_hp * 1.5)
	hp = max_hp
	crit += 0.1
	scale *= 1.25
	b(body, Vector3(0.05, 1.5, 0.05), Vector3(-0.2, 1.6, -0.34), Color(0.35, 0.2, 0.1))
	b(body, Vector3(0.55, 0.38, 0.03), Vector3(0.08, 2.15, -0.34), Color(0.95, 0.74, 0.2))
	item.name = "Panglima " + item.name
	bake_body()
