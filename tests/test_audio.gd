extends SceneTree
var fails := 0
func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
	if not v: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var audio = load("res://scripts/ui/audio.gd").new()
	root.add_child(audio)
	await frames(3)
	var g: Dictionary = main.get_meta("g")
	audio.game = g
	await frames(3)
	for n in audio.SFX + ["musik_desa", "musik_perang"]:
		ok("suara " + n, audio.players.has(n))
	ok("sinyal pilihan tersambung", g.selection.selection_changed.is_connected(audio.speak.bind(false)))
	audio.cool.erase("ucap")
	g.selection.select([g.eco.units[0].item])
	ok("warga bersuara", audio.cool.has("ucap"))
	var ui = load("res://scripts/ui/game_ui.gd").new()
	ui.main = main
	root.add_child(ui)
	await frames(20)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://hud.png")
	quit(fails)
