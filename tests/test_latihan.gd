# musuh Latihan Perang tidak menjadi penyerang setelah simpan lalu muat
extends "res://tests/base.gd"

func _init() -> void:
	run()

func run() -> void:
	Save.FILE = "user://uji_latihan.dat"
	var a := await game("bertahan")
	var ui = a[1]
	var g: Dictionary = a[2]
	var raider = g.army.spawn("tombak", 1, Vector2(g.eco.store.x + 20, g.eco.store.z))
	ui.raiders.append(raider)
	g.army.drill(Vector2(g.eco.store.x, g.eco.store.z))
	ok("latihan memunculkan musuh", g.army.list.filter(func(u): return u.team == 1).size() > 1)
	ok("tersimpan", Save.write(ui))
	var data := Save.read()
	a[0].queue_free()
	await process_frame
	var b := await game("bertahan")
	Save.restore(b[1], data)
	ok("hanya penyerang asli yang dipulihkan sebagai penyerang", b[1].raiders.size() == 1)
	done()
