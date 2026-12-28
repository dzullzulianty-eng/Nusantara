extends "res://tests/base.gd"

func _initialize() -> void:
	Save.FILE = "user://uji_pahlawan.dat"
	# tutorial: Pahlawan tidak meloloskan langkah rekrut
	var a: Array = await game("tutorial", ["sunda", "majapahit"])
	var main = a[0]; var ui = a[1]; var g: Dictionary = a[2]
	var army = g.army
	var home := Vector2(g.eco.store.x, g.eco.store.z + 5)
	var hero = army.spawn("pahlawan", 0, home)
	ui.step = 5
	ui.tutorial()
	ok("Pahlawan saja tidak meloloskan rekrut", ui.step == 5)
	var man = army.spawn("tombak", 0, home + Vector2(2, 0))
	ui.tutorial()
	ok("prajurit hasil rekrut meloloskan", ui.step == 6)
	hero.command("move", home + Vector2(5, 0))
	ui.tutorial()
	ok("gerak Pahlawan tidak meloloskan langkah 7", ui.step == 6)

	# Sri Baduga memanah kapal, Pahlawan jarak dekat tidak
	var lake: Vector2 = g.map.LAKE
	var ship = army.spawn("perang", 1, lake)
	var shore = army.spawn("pahlawan", 0, lake + Vector2(11.5, 0))
	army.tick(0.001)
	ok("Sri Baduga menyasar kapal (jarak %.1f)" % shore.p2().distance_to(ship.p2()), army.nearest(shore) == ship)
	F.ids = ["majapahit", "sunda"]
	var gajah = army.spawn("pahlawan", 0, lake + Vector2(11.5, 1))
	army.tick(0.001)
	ok("Gajah Mada tidak menyasar kapal", army.nearest(gajah) != ship)

	# info menampilkan angka yang dipakai bertempur
	g.selection.select([gajah.item])
	g.hud._process(0.0)
	var h: Array = D.HERO.majapahit
	ok("info memakai angka Pahlawan", "Serang %d" % gajah.damage() in g.hud.label.text and "Armor %d" % h[3] in g.hud.label.text and gajah.damage() >= h[1])
	var before := [man.damage(), man.defense(), man.st[D.RANGE], man.crit]
	for i in 3: man.upgrade()
	ok("peningkatan menaikkan serang, armor, kritis", man.damage() > before[0] and man.defense() == before[1] + 3 and man.crit > before[3])
	g.selection.select([man.item])
	g.hud._process(0.0)
	ok("info menampilkan hasil peningkatan", "Tingkat 3" in g.hud.label.text and "Armor %d" % man.defense() in g.hud.label.text)
	for i in 9: man.upgrade()
	ok("tingkat maksimum 6", man.level == 6)
	man.promote()
	var was: Array = man.snapshot()
	var copy = army.spawn("tombak", 0, home + Vector2(4, 0))
	copy.restore(was)
	ok("salinan unit sama persis", [copy.max_hp, copy.hp, copy.damage(), copy.defense(), copy.crit, copy.level, copy.chief] == [man.max_hp, man.hp, man.damage(), man.defense(), man.crit, man.level, man.chief])

	# naik zaman yang sedang berjalan, muatan kapal, dan bonus monumen ikut tersimpan
	main.free()
	await process_frame
	a = await game("bangun")
	ui = a[1]; g = a[2]
	g.era.set_process(false)
	g.era.left = 12.5
	F.tech[0]["monumen"] = true
	g.eco.capacity += 10
	var cap: int = g.eco.capacity
	var boat = g.army.spawn("angkut", 0, g.map.LAKE)
	var cargo = g.army.spawn("pedang", 0, home)
	cargo.upgrade()
	cargo.hp -= 9
	var kept := [cargo.level, cargo.hp, cargo.defense()]
	g.army.board(cargo, boat)
	ok("simpan", Save.write(ui))
	a[0].free()
	await process_frame
	G.resume = true
	a = await game("bangun")
	g = a[2]
	ok("naik zaman dilanjutkan (%.1f dtk)" % g.era.left, g.era.left > 11.0 and g.era.left <= 12.5)
	ok("bonus Monumental tetap", g.eco.capacity == cap)
	var boats: Array = g.army.own().filter(func(u): return u.type == "angkut")
	var c = boats[0].cargo[0] if boats and boats[0].cargo else null
	ok("muatan kapal tetap utuh", c != null and [c.level, c.hp, c.defense()] == kept)
	done()
