extends "res://tests/base.gd"

func finish_house(eco) -> Dictionary:
	var h: Dictionary = eco.nodes.back()
	h.progress = 14
	eco.build_step(h)
	return h

func houses(eco) -> Array:
	return eco.nodes.filter(func(n): return n.has("site") and not n.has("id"))

func _initialize() -> void:
	Save.FILE = "user://uji_survival.dat"
	var a: Array = await game("survival", ["majapahit", "sunda"])
	var main = a[0]; var ui = a[1]; var g: Dictionary = a[2]
	var eco = g.eco; var army = g.army
	ok("mulai dengan 1 pekerja tanpa Pahlawan", eco.units.size() == 1 and army.own().is_empty())
	ok("tombol Latihan Perang disembunyikan", main.find_children("*", "Button", true, false).all(func(b): return b.text != "Latihan Perang"))

	# lahan rumah
	eco.stock.kayu = 99999
	for i in 12:
		eco.build_house()
		finish_house(eco)
	var hs := houses(eco)
	ok("bisa lebih dari 8 rumah (%d)" % hs.size(), hs.size() == 12)
	var clash := false
	for i in hs.size():
		for j in range(i + 1, hs.size()):
			if absf(hs[i].pos.x - hs[j].pos.x) < 3.0 and absf(hs[i].pos.z - hs[j].pos.z) < 3.0:
				clash = true
	ok("rumah tidak saling tindih", not clash)
	ok("warga tetap bisa ke lumbung", eco.units.all(func(u): return not eco.nav.path(u.position, eco.nav.spot(eco.store)).is_empty()))
	var cap: int = eco.capacity
	eco.collapse_house(hs[0])
	ok("rumah roboh mengurangi kapasitas", eco.capacity == cap - 5)
	ok("lahan bekas roboh bisa dipakai lagi", eco.find_plot() == D_slot(eco, 0))

	# gelombang pertama
	ui.surv.tick(ui, 0.01)
	ui.time = ui.next
	ui.surv.clock = 9.0
	ui.surv.tick(ui, 0.01)
	var zs: Array = army.list.filter(func(u): return u.type == "zombie")
	ok("gelombang 1 = %d zombie" % zs.size(), zs.size() == D.SURVIVAL_BASE_COUNT)
	ok("zombie diperkuat tiap gelombang", zs[0].max_hp > D.UNITS.zombie[D.HP])

	# keadaan yang harus bertahan setelah simpan-muat
	var z = zs[0]
	z.st[D.DMG] += 7
	z.hp -= 3
	var zombie := [z.max_hp, z.hp, z.st[D.DMG]]
	houses(eco).back()["zhp"] = 77
	var v = eco.units[0]
	v.order("kayu")
	v.set_meta("job", v.job); v.order(""); v.set_meta("hp", 11)
	ui.surv.conceal(v)
	var s = army.spawn("tombak", 0, Vector2(eco.store.x, eco.store.z + 6))
	for i in 3: s.upgrade()
	s.set_meta("seen", true)
	s.hp -= 5
	var soldier := [s.level, s.max_hp, s.hp, s.st[D.DMG], s.defense(), s.crit]
	var count := [houses(eco).size(), eco.capacity, army.list.size()]
	ok("simpan", Save.write(ui))
	main.free()
	await process_frame

	G.resume = true
	var b: Array = await game("survival", ["majapahit", "sunda"])
	eco = b[2].eco; army = b[2].army
	ok("jumlah rumah dan kapasitas", houses(eco).size() == count[0] and eco.capacity == count[1])
	ok("kerusakan rumah", houses(eco).any(func(h): return h.get("zhp", 0) == 77))
	ok("jumlah unit", army.list.size() == count[2])
	ok("kekuatan tambahan zombie", army.list.any(func(u): return u.type == "zombie" and [u.max_hp, u.hp, u.st[D.DMG]] == zombie))
	var s2 = army.own()[0]
	ok("peningkatan prajurit", [s2.level, s2.max_hp, s2.hp, s2.st[D.DMG], s2.defense(), s2.crit] == soldier and s2.has_meta("seen"))
	v = eco.units[0]
	ok("warga bersembunyi: tugas, HP, tetap sembunyi", v.get_meta("job", "") == "kayu" and v.get_meta("hp", 0) == 11 and not v.visible)
	done()

func D_slot(eco, i: int) -> Vector2:
	return eco.SLOTS[i]
