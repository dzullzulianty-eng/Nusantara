# dasar semua uji: pencatat hasil dan pembuat permainan
extends SceneTree
const G = preload("res://scripts/session.gd")
const F = preload("res://scripts/factions.gd")
const D = preload("res://scripts/data.gd")
const Save = preload("res://scripts/save.gd")
var fails := 0

func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
	if not v: fails += 1

# permainan lengkap dengan UI; semua gerak otomatis dimatikan agar hasil uji tetap
func game(mode: String, ids := ["majapahit", "sunda"], level := "") -> Array:
	G.mode = mode
	G.level = level
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 3: await process_frame
	F.ids = ids
	var ui = load("res://scripts/ui/game_ui.gd").new()
	ui.main = main
	main.add_child(ui)
	ui.set_process(false)
	var g: Dictionary = ui.g
	g.army.set_process(false)
	for u in g.eco.units: u.set_process(false)
	return [main, ui, g]

func done() -> void:
	DirAccess.remove_absolute(Save.FILE)
	print("GAGAL: ", fails)
	quit(fails)
