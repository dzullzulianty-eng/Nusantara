extends SceneTree
var fails := 0
func ok(n: String, v: bool) -> void:
	if not v: fails += 1
	print(n, ": ", "OK" if v else "GAGAL")
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s.png" % n)
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var ui = load("res://scripts/ui/game_ui.gd").new()
	ui.main = main
	root.add_child(ui)
	await create_timer(8.0).timeout
	ok("musuh aktif dengan penjaga", ui.ai != null and ui.ai.soldiers().size() >= 3)
	var w = main.get_children().filter(func(c): return c.get_script() == load("res://scripts/world/warga.gd"))[0]
	var poses := {}
	for x in w.list: poses[x.pose] = true
	ok("kegiatan warga beragam (%d)" % poses.size(), poses.size() >= 4)
	await shot("desa")
	var s = load("res://scripts/ui/faction_select.gd").new()
	s.layer = 9
	root.add_child(s)
	for i in 3: await process_frame
	await shot("pilih")
	quit(fails)
