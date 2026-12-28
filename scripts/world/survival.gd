# Mode survival: gelombang zombie, prajurit menyerang otomatis, warga berlindung
extends RefCounted
const D = preload("res://scripts/data.gd")
const S = preload("res://scripts/settings.gd")
const J = preload("res://scripts/world/desa_survival.gd")
var clock := 0.0
var king := {}
var panen := 0.0
var groan := 0.0
var known := {}  # prajurit hidup: id -> [unit, posisi terakhir]
var sound: AudioStreamPlayer

func growl(ui, pitch: float) -> void:
	if not sound:
		sound = AudioStreamPlayer.new()
		sound.stream = load("res://audio/zombie.wav")
		sound.bus = "Efek" if AudioServer.get_bus_index("Efek") >= 0 else "Master"
		ui.add_child(sound)
	sound.pitch_scale = pitch
	sound.play()

func pos(v) -> Vector2:
	return Vector2(v.position.x, v.position.z)

static func conceal(v) -> void:
	v.hide()
	v.item.hidden = true
	v.set_process(false)

func tick(ui, d: float) -> void:
	var eco = ui.g.eco
	var army = ui.g.army
	var home := Vector2(eco.store.x, eco.store.z)
	if ui.wave == 0:
		ui.next = maxf(ui.next, D.SURVIVAL_PREP)  # waktu persiapan
	var zs: Array = army.list.filter(func(u): return u.type == "zombie" and u.hp > 0)
	if ui.time >= ui.next:
		ui.wave += 1
		if ui.wave == 2: S.raih("gelombang1")
		if ui.wave == 6: S.raih("gelombang5")
		ui.next = ui.time + D.SURVIVAL_GAP
		for u in army.own():
			if u.has_meta("seen") or u.level > 0:
				u.upgrade()
			u.set_meta("seen", true)
		var from := home + Vector2.from_angle(randf() * TAU) * D.SURVIVAL_DISTANCE
		for i in mini(D.SURVIVAL_BASE_COUNT + (ui.wave - 1) * D.SURVIVAL_PER_WAVE, D.SURVIVAL_MAX_ZOMBIES - zs.size()):
			var z = army.spawn("zombie", 1, (home * 2.0 - from if ui.wave >= 3 and i % 2 else from) + Vector2(randf_range(-5, 5), randf_range(-5, 5)))
			if z:
				z.max_hp = int(z.max_hp * (1.0 + D.SURVIVAL_HP_PER_WAVE * ui.wave))
				z.hp = z.max_hp
				z.st[D.DMG] += ui.wave / 2
		growl(ui, 0.7)
	army.home = home
	army.leash = D.SURVIVAL_LEASH
	army.king_bonus = 1.2 if king.get("kebijakan", "") == "perang" else 1.0
	for u in army.own():
		if not u.ship() and u.type != "ketapel" and not u.has_meta("jiwa"):
			J.beri_jiwa(army, u)
	groan -= d
	if groan <= 0.0 and not zs.is_empty():
		groan = randf_range(2.0, 5.0)
		growl(ui, randf_range(0.8, 1.3))
	var left: int = ui.maf()
	ui.text.text = "Survival · Gelombang %d · Zombie %d · Warga %d · Prajurit %d · berikutnya %d:%02d%s" % [ui.wave, zs.size(), eco.units.size(), army.own().size(), left / 60, left % 60, " · Raja " + king.nama if king else ""]
	clock -= d
	if clock > 0.0:
		return
	clock = 0.4
	for id in known.keys():
		var k: Array = known[id]
		if not is_instance_valid(k[0]) or k[0].hp <= 0:
			army.spawn("zombie", 1, k[1])
			known.erase(id)
	for u in army.own():
		if not u.ship() and u.type != "ketapel":
			known[u.get_instance_id()] = [u, u.p2()]
	var chief: bool = army.own().any(func(u): return u.chief)
	if not chief:
		var top = null
		for u in army.own():
			if u.level > 0 and (top == null or u.level * 100 + u.max_hp + u.st[2] * 5 > top.level * 100 + top.max_hp + top.st[2] * 5):
				top = u
		if top:
			top.promote()
	var houses: Array = eco.nodes.filter(func(n): return n.get("name", "") == "Rumah")
	var builds: Array = houses + ui.g.kingdom.sites.filter(func(n): return not n.site and n.id != "sawah")
	for h in houses:
		var at_h := Vector2(h.pos.x, h.pos.z)
		var hits: int = zs.filter(func(z): return z.p2().distance_to(at_h) < 3.8).size()
		if hits > 0:
			h["zhp"] = h.get("zhp", D.HOUSE_HP) - hits * D.SURVIVAL_HOUSE_DAMAGE
			if h.zhp <= 0:
				eco.collapse_house(h)
	for z in zs:
		var prey = null
		var best := 1e9
		for v in eco.units:
			var q: float = z.p2().distance_to(pos(v))
			if q < best:
				best = q
				prey = v
		# di dalam rumah lebih aman, tetapi zombie di depan pintu bisa mendobrak
		if prey and best < (1.6 if prey.visible else 3.8):
			var hp: int = prey.get_meta("hp", D.VILLAGER_HP) - (3 if prey.visible else 1)
			prey.set_meta("hp", hp)
			if hp <= 0:
				eco.units.erase(prey)
				eco.selectables.erase(prey.item)
				prey.item.gone = true
				prey.hide()
				prey.set_process(false)
				army.spawn("zombie", 1, pos(prey))
		elif z.target == null:
			var goal: Vector2 = pos(prey) if prey else home
			if best >= 16.0:
				var bd := 1e9
				for n in builds:
					var q: float = z.p2().distance_to(Vector2(n.pos.x, n.pos.z))
					if q < bd:
						bd = q
						goal = Vector2(n.pos.x, n.pos.z)
			if z.order == "idle" or z.dest.distance_to(goal) > 2.0:
				z.command("amove", goal)
	for s in army.own():
		if s.has_meta("jiwa"):
			J.pikir(army, s, zs, home)
	var damaged: Array = houses.filter(func(h): return h.get("zhp", D.HOUSE_HP) < D.HOUSE_HP)
	panen += 0.4
	if panen >= 10.0:
		panen = 0.0
		if king.get("kebijakan", "") == "pangan":
			eco.stock.makanan += 3 + king.mampu / 2
		elif king.get("kebijakan", "") == "benteng":
			for h in damaged:
				h.zhp = mini(D.HOUSE_HP, h.zhp + king.mampu * 2)
	if eco.units.size() >= 5 and houses.size() >= 2 and zs.is_empty() and (king.is_empty() or ui.wave >= king.wave + 3):
		king = J.pilih_raja(eco.units.size(), eco.stock, ui.wave, army.own().size(), damaged.size())
		S.raih("raja")
		ui.get_tree().paused = true
		ui.overlay("Warga memilih %s sebagai raja!\n\n%s" % [king.nama, king.hasil], [["Lanjut", ui.resume]])
	var shelters: Array = builds.filter(func(n): return not n.get("id", "") in ["dinding", "gerbang"])
	for v in eco.units:
		var at := pos(v)
		if zs.any(func(z): return z.p2().distance_to(at) < 11.0):
			if not v.visible:
				if shelters.any(func(h): return at.distance_to(Vector2(h.pos.x, h.pos.z)) < h.get("radius", 2.0) + 1.8):
					continue
				v.show()  # tempat berlindung roboh
				v.item.hidden = false
				v.set_process(true)
			if not v.has_meta("job"):
				v.set_meta("job", v.job)
				v.order("")
			var house := {}
			for h in shelters:
				if house.is_empty() or v.position.distance_to(h.pos) < v.position.distance_to(house.pos):
					house = h
			if not house.is_empty() and at.distance_to(Vector2(house.pos.x, house.pos.z)) < house.get("radius", 2.0) + 1.8:
				conceal(v)
			elif v.path.is_empty():
				var to: Vector3 = house.pos if not house.is_empty() else v.position + (v.position - Vector3(zs[0].position)).normalized() * 8.0
				v.path = eco.nav.path(v.position, eco.nav.spot(to))
		elif v.has_meta("job"):
			v.show()
			v.item.hidden = false
			v.set_process(true)
			v.order(v.get_meta("job"))
			v.remove_meta("job")
	# kalah bila semua bangunan dan prajurit habis
	if not builds.is_empty() or not army.own().is_empty():
		ui.had_balai = true
	elif ui.had_balai or eco.units.is_empty():
		ui.finish(false)
