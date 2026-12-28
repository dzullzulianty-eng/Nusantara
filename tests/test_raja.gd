# lumbung, 8 menit, 6 zombie, sifat unik, batas jarak, raja, simpan/muat
extends "res://tests/base.gd"

func _initialize() -> void:
	Save.FILE = "user://uji_raja.dat"
	var a := await game("survival")
	var ui = a[1]; var g: Dictionary = a[2]
	var eco = g.eco; var army = g.army
	ok("lumbung berdiri sejak awal", eco.nav.grid.is_point_solid(eco.nav.cell(eco.store)))
	ui.surv.tick(ui, 0.01)
	ok("gelombang pertama 8 menit", ui.next == 480.0 and D.SURVIVAL_GAP == 480.0)
	var home := Vector2(eco.store.x, eco.store.z)
	for i in 8: army.spawn("tombak", 0, home + Vector2(i - 4, 6))
	ui.surv.tick(ui, 0.01)
	var names: Array = army.own().map(func(u): return u.get_meta("jiwa").nama)
	ok("nama tiap prajurit berbeda", names.size() == 8 and names.all(func(n): return names.count(n) == 1))
	var s = army.own()[0]
	s.command("move", home + Vector2(60, 0))
	ok("perintah dibatasi dekat desa", s.dest.distance_to(home) <= D.SURVIVAL_LEASH + 0.1)
	var dmg: int = s.st[D.DMG]
	for i in 3: s.J.catat(s)
	ok("menguat setelah 3 zombie", s.st[D.DMG] == dmg + 2)
	var raja: Dictionary = s.J.pilih_raja(9, eco.stock, 1, 8, 0)
	ok("raja terpilih", raja.suara >= 3 and raja.hasil.contains("suara"))
	ui.surv.king = raja
	var jiwa: Dictionary = s.get_meta("jiwa").duplicate()
	ok("simpan", Save.write(ui))
	var data := Save.read()
	a[0].free()
	await process_frame
	var b := await game("survival")
	Save.restore(b[1], data)
	ok("raja tersimpan", b[1].surv.king.nama == raja.nama)
	ok("nama dan sifat tersimpan", b[2].army.own().any(func(u): return u.get_meta("jiwa", {}) == jiwa))
	done()
