extends SceneTree
var fails := 0
func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
	if not v: fails += 1
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var eco = main.get_meta("g").eco
	eco.stock.makanan = 50
	eco.train()
	var u = eco.units.back()
	ok("warga baru langsung bekerja", u.job != "")
	u.order("kayu")
	u.order("bangun")
	for i in 40: u.step(0.1)
	ok("pembangun kembali ke kerja lama", u.job == "kayu")
	quit(fails)
