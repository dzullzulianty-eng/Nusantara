extends "res://tests/base.gd"
func _initialize() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 5: await process_frame
	F.ids[0] = "majapahit"
	m.get_meta("start").call("")
	var g: Dictionary = m.get_meta("g")
	for k in g.eco.stock: g.eco.stock[k] = 2000
	var v: Vector2 = g.map.VILLAGE
	g.eco._site(g.eco.find_plot(), true)
	var rumah: Dictionary = g.bangunan.semua().back()
	var kap: int = g.eco.capacity
	for i in 3: ok("naik level", g.bangunan.tingkatkan(rumah))
	ok("maksimal 4", rumah.lvl == 4 and not g.bangunan.tingkatkan(rumah))
	ok("kapasitas +6", g.eco.capacity == kap + 6)
	ok("level tersimpan", g.bangunan.simpan().size() == 1)
	g.selection.select([rumah])
	g.camera.focus_on(rumah.pos)
	for i in 40: await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/s.png")
	quit(fails)
