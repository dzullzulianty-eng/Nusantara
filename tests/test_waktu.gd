extends "res://tests/base.gd"
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var w
	for c in main.get_children():
		if c.has_method("jam_berlalu"): w = c
	ok("modul waktu aktif", w != null)
	var a = w.g.army
	var v: Vector2 = w.g.map.VILLAGE
	var p = a.spawn("pahlawan", 0, v)
	var s = a.spawn("pedang", 0, v + Vector2(5, 5))
	w.g.eco.stock.emas = 100
	for i in 24 * 32: w.jam_berlalu()
	ok("gaji dipotong", w.g.eco.stock.emas < 100)
	ok("usia tampil", " th" in s.item.name)
	w.g.selection.selected = [p.item]
	w.ikuti()
	ok("prajurit mengikuti", s.order == "move")
	w.g.kingdom.sites.append({"id": "pasar", "site": false, "pos": Vector3(v.x, 1, v.y)})
	var e: int = w.g.eco.stock.emas
	w.pasar()
	ok("pajak pasar", w.g.eco.stock.emas == e + 8 and w.lapak.size() == 1)
	w.atur(w.unix)
	var x: Array = s.snapshot()
	ok("usia tersimpan", x[9].lahir == s.get_meta("lahir"))
	s.set_meta("lahir", w.unix - 50 * 31557600)
	w.jam_berlalu()
	ok("prajurit tua melemah", s.get_meta("faktor") == 0.85)
	w.atur(w.unix - posmod(w.unix, 86400) + 22 * 3600 + 1800)
	ok("menit tersimpan", posmod(w.saat(), 3600) == 1800)
	var langit = get_first_node_in_group("langit")
	w._process(0.0)
	langit._apply()
	ok("jam 22 malam", langit.malam > 0.5)
	w.atur(w.unix - posmod(w.unix, 86400) + 12 * 3600)
	w._process(0.0)
	langit._apply()
	ok("jam 12 siang", langit.malam < 0.1)
	quit(fails)
