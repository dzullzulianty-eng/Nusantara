# simpan/muat pertandingan: peta dibuat ulang (deterministik), lalu keadaan dipasang lagi
extends RefCounted
const F = preload("res://scripts/factions.gd")
const G = preload("res://scripts/session.gd")
const Fx = preload("res://scripts/world/fx.gd")
const D = preload("res://scripts/data.gd")
const Survival = preload("res://scripts/world/survival.gd")
static var FILE := "user://simpan.dat" # uji memakai berkas lain agar simpanan asli aman

static func read() -> Dictionary:
	if not FileAccess.file_exists(FILE):
		return {}
	var f := FileAccess.open(FILE, FileAccess.READ)
	var d = f.get_var() if f else null
	return d if d is Dictionary and d.get("v", 0) == 1 else {}

static func key(n: Dictionary) -> String:
	return "%s %.1f %.1f" % [n.res, n.pos.x, n.pos.z]

static func _sky(ui):
	for c in ui.main.get_children():
		if "sun" in c:
			return c

static func write(ui) -> bool:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if ui.ended or not f:
		return false
	var g = ui.g
	var d := {"v": 1, "session": [G.mode, G.level, G.mission, G.faction, G.enemy], "tech": F.tech, "age": F.age, "era": [g.era.left, g.era.clock], "stock": g.eco.stock, "clock": _sky(ui).clock, "fog": g.fog.data, "ui": [ui.time, ui.wave, ui.next, ui.lives, ui.step, ui.had_balai], "res": {}}
	# warga yang bersembunyi: tugas aslinya ada di meta "job"
	d.units = g.eco.units.map(func(u): return [u.position, u.get_meta("job", u.job), u.carry, u.carry_res, u.get_meta("hp", D.VILLAGER_HP), u.prev, not u.visible])
	d.houses = g.eco.nodes.filter(func(n): return n.has("site") and not n.has("id")).map(func(n): return [n.pos, n.progress, n.get("zhp", D.HOUSE_HP)])
	d.builds = g.kingdom.sites.map(func(b): return [b.id, Vector2(b.pos.x, b.pos.z), b.node.rotation.y > 0.1, b.progress, not b.site, b.s.hp if b.has("s") else 0, b.get("queue", []), b.get("train", 0.0), b.get("rally")])
	for n in g.eco.nodes:
		if n.has("res"):
			d.res[key(n)] = [n.amount, n.get("pile", 0)]
	d.waktu = g.waktu.saat()
	d.level = g.bangunan.simpan()
	d.army = g.army.list.filter(func(u): return u.type != "bangunan").map(func(u): return u.snapshot())
	# hanya penyerang gelombang; musuh Latihan Perang tidak boleh menguras lumbung saat dimuat
	var saved: Array = g.army.list.filter(func(u): return u.type != "bangunan")
	d.raid = range(saved.size()).filter(func(i): return saved[i] in ui.raiders)
	d.king = ui.surv.king
	if ui.ai:
		var a = ui.ai
		d.ai = {"stock": a.stock, "clock": a.clock, "tech": a.tech, "made": a.made, "seen": a.seen, "units": a.units.map(func(u): return u.position), "sites": a.sites.map(func(s): return [s.id, Vector2(s.pos.x, s.pos.z), s.progress, not s.site or s.repair, s.s.hp])}
	f.store_var(d)
	return true

# satu unit beserta muatan kapalnya; simpanan lama hanya mencatat jenis muatan
static func _unit(g: Dictionary, x: Array, at: Vector2):
	var u = g.army.spawn(x[0], x[1], at)
	if u == null:
		return null
	u.restore(x)
	var land := Vector2(g.eco.store.x, g.eco.store.z + 4)
	for c in x[6]:
		var m = g.army.spawn(c, x[1], land) if c is String else _unit(g, c, land)
		if m:
			g.army.board(m, u)
	return u

static func restore(ui, d: Dictionary) -> void:
	var g = ui.g
	var eco = g.eco
	var k = g.kingdom
	F.tech = d.tech
	F.age = d.age
	_sky(ui).clock = d.clock
	for h in d.houses:
		var old: Array = eco.nodes.filter(func(n): return n.has("site") and not n.has("id") and n.pos.distance_to(h[0]) < 0.1)
		if old.is_empty():
			eco._site(Vector2(h[0].x, h[0].z), false)
			old = [eco.nodes.back()]
		if old[0].site:
			old[0].progress = h[1] - 1
			eco.build_step(old[0])
		if h.size() > 2 and h[2] < D.HOUSE_HP:
			old[0]["zhp"] = h[2]
	for b in d.builds:
		var r: Rect2i = k.rect_at(b[0], b[1], b[2])
		k._solid(b[0], r, b[2], 1)
		k.at = b[1]
		k._raise(b[0], r, b[2])
		var s: Dictionary = k.sites.back()
		var f: float = float(b[3]) / k.DATA[b[0]][5]
		s.progress = b[3]
		s.hp = b[5]
		if b[4]:
			s.stage = 3
			k._finish(s)
			f = 1.0
		else:
			s.stage = 2 if f >= 0.65 else (1 if f >= 0.25 else 0)
		Fx.rise(s.node, f)
		if s.has("s"):
			s.s.hp = b[5]
		if b[6]:
			s.queue = b[6]
			s.train = b[7]
		if b[8] != null:
			s.rally = b[8]
	if F.knows(0, "monumen"):
		eco.capacity += 10 # diberikan saat riset, jadi tidak ikut terbangun ulang
	for n in eco.nodes.duplicate():
		if not n.has("res"):
			continue
		var q = d.res.get(key(n))
		if q != null:
			n.amount = q[0]
			n.pile = q[1]
			if n.amount < 40:
				Fx.chip(n, eco)
			continue
		n.gone = true
		eco.nodes.erase(n)
		eco.selectables.erase(n)
		eco.nav.block(eco.nav.cell(n.pos), -1)
		if n.has("mm"):
			var full: Transform3D = n.mm.get_instance_transform(n.i)
			n.mm.set_instance_transform(n.i, Transform3D(Basis.from_scale(Vector3.ZERO), n.pos))
			if n.res == "kayu":
				eco.get_tree().create_timer(150.0, false).timeout.connect(eco._regrow.bind(n, full))
		elif n.has("node"):
			n.node.hide()
	while eco.units.size() < d.units.size():
		eco.spawn()
	while eco.units.size() > d.units.size():
		var v = eco.units.pop_back()
		eco.selectables.erase(v.item)
		v.item.gone = true
		v.hide()
		v.set_process(false)
	for i in d.units.size():
		var u = eco.units[i]
		var s: Array = d.units[i]
		u.order(s[1])
		u.position = s[0]
		u.item.pos = s[0]
		u.carry = s[2]
		u.carry_res = s[3]
		if s.size() > 4:
			u.set_meta("hp", s[4])
			u.prev = s[5]
			if s[6]:
				u.set_meta("job", s[1])
				u.order("")
				Survival.conceal(u)
	eco.stock.merge(d.stock, true)
	for h in g.army.list.filter(func(q): return q.type == "pahlawan" and q.team == 0):
		g.army.die(h)
	if d.has("waktu"):
		g.waktu.atur(d.waktu)
	g.bangunan.muat(d.get("level", []))
	for i in d.army.size():
		var x: Array = d.army[i]
		var u = _unit(g, x, x[2])
		if u and x[1] == 1 and not ui.ai and (not d.has("raid") or i in d.raid): # simpanan lama tanpa "raid"
			ui.raiders.append(u)
	if ui.ai and d.has("ai"):
		var a = ui.ai
		a.stock.merge(d.ai.stock, true)
		a.clock = d.ai.clock
		a.tech = d.ai.tech
		a.made = d.ai.made
		a.seen = d.ai.seen
		for x in d.ai.sites:
			var found: Array = a.sites.filter(func(s): return s.id == x[0] and Vector2(s.pos.x, s.pos.z).distance_to(x[1]) < 0.1)
			var s: Dictionary = found[0] if found else a._add_building(x[0], x[1], x[3])
			if found.is_empty():
				if x[3]:
					s.progress = k.DATA[x[0]][5]
					if x[0] == "rumah":
						a.capacity += 5
					if x[0] == "sawah":
						a._farm(s.pos)
					if x[0] == "menara":
						s.s.reach = 9.0
						s.s.dmg = 10
				else:
					s.progress = x[2]
					Fx.rise(s.node, float(x[2]) / k.DATA[x[0]][5])
			s.s.hp = x[4]
		while a.units.size() < d.ai.units.size():
			a.spawn_worker()
		for i in d.ai.units.size():
			a.units[i].position = d.ai.units[i]
	ui.surv.king = d.get("king", {})
	var v: Array = d.ui
	ui.time = v[0]
	ui.wave = v[1]
	ui.next = v[2]
	ui.lives = v[3]
	ui.step = v[4]
	ui.had_balai = v[5]
	if d.has("era"): # biaya naik zaman sudah dibayar, hitung mundurnya dilanjutkan
		g.era.left = d.era[0]
		g.era.clock = d.era[1]
	g.fog.data = d.fog
	g.fog.lit.clear()
	for i in range(1, g.fog.data.size(), 2):
		if g.fog.data[i] == 0:
			g.fog.lit.append(i)
	g.fog.refresh()
