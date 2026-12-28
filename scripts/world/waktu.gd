extends Node3D
# Kalender Masehi, gaji & usia prajurit, pedagang pasar, pasukan pengikut panglima
const Models = preload("res://scripts/economy/models.gd")
const DETIK_PER_JAM := 15.0  # 1 hari = 6 menit, satu kalender dengan langit
# [jam, posisi siklus langit]: pagi 06, siang 12, sore 17, malam 19-04
const LANGIT := [[6.0,0.0],[12.0,1.0],[17.0,2.0],[19.0,2.9],[28.0,3.4],[30.0,4.0]]
const GAJI := 2
const BULAN := ["Januari","Februari","Maret","April","Mei","Juni","Juli","Agustus","September","Oktober","November","Desember"]
var g: Dictionary
var unix := 0
var sisa := 0.0
var ikut := 0.0
var label := Label.new()
var lapak := {}  # posisi pasar -> Node3D
var kabar_sisa := 0
var hari := 1
var kabar := ""
var warga: Array = []  # pedagang berjalan
var detik := 0.0

func _ready() -> void:
	unix = Time.get_unix_time_from_datetime_string("1293-01-01T06:00:00")
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = 72
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.62))
	label.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	label.add_theme_constant_override("outline_size", 6)

func _process(d: float) -> void:
	sisa += d
	while sisa >= DETIK_PER_JAM:
		sisa -= DETIK_PER_JAM
		jam_berlalu()
	var t := Time.get_datetime_dict_from_unix_time(unix)
	label.text = "%d %s %d M · %02d.%02d%s" % [t.day, BULAN[t.month - 1], t.year, t.hour, int(sisa / DETIK_PER_JAM * 6) * 10, kabar]
	get_tree().call_group("langit", "atur_jam", t.hour + sisa / DETIK_PER_JAM)
	for l in lapak.values():
		l.visible = t.hour >= 6 and t.hour < 18
	detik += d
	for o in warga.filter(is_instance_valid):
		var f: float = detik * 0.8 + o.get_meta("fase")
		o.position = o.get_meta("asal") + Vector3(sin(f) * 0.7, absf(sin(f * 5.0)) * 0.05, 0)
		o.rotation.y = PI / 2 if cos(f) > 0.0 else -PI / 2
	ikut -= d
	if ikut <= 0.0:
		ikut = 0.6
		ikuti()

func prajurit() -> Array:
	return g.army.own().filter(func(s): return s.hp > 0 and not s.ship())

func jam_berlalu() -> void:
	unix += 3600
	for s in prajurit():
		if not s.has_meta("lahir"):
			s.set_meta("lahir", unix - randi_range(18, 30) * 31557600)
		var umur := int((unix - s.get_meta("lahir")) / 31557600)
		# 26-45 berpengalaman (+10%), di atas 45 melemah (-15%)
		var f := 0.85 if umur > 45 else (1.1 if umur > 25 else 1.0)
		s.atk *= f / s.get_meta("faktor", 1.0)
		s.set_meta("faktor", f)
		s.item.name = s.item.name.get_slice(" · ", 0) + " · %d th" % umur
	var t := Time.get_datetime_dict_from_unix_time(unix)
	kabar_sisa -= 1
	if kabar_sisa <= 0:
		kabar = ""
	if t.day != hari:
		hari = t.day
		gaji()
	if t.hour >= 6 and t.hour < 18:
		pasar()

func gaji() -> void:
	var belum := 0
	for s in prajurit():
		var bayar: bool = g.eco.stock.emas >= GAJI
		if bayar:
			g.eco.stock.emas -= GAJI
		else:
			belum += 1
		# belum digaji = semangat turun (serang -20%)
		if bayar == s.has_meta("lapar"):
			s.atk *= 1.25 if bayar else 0.8
			if bayar: s.remove_meta("lapar")
			else: s.set_meta("lapar", true)
	kabar = "\n%d prajurit belum digaji" % belum if belum else "\nUpah harian dibayar"
	kabar_sisa = 4

func pasar() -> void:
	var ada := []
	for s in g.kingdom.sites:
		if s.id != "pasar" or s.site:
			continue
		ada.append(s.pos)
		if not lapak.has(s.pos):
			lapak[s.pos] = buat_lapak(s.pos)
		g.eco.stock.emas += 8 * s.get("lvl", 1)  # pajak per jam buka (06-18)
	for p in lapak.keys():
		if not p in ada:
			lapak[p].queue_free()
			lapak.erase(p)

func buat_lapak(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	for i in 3:
		var p := Vector3((i - 1) * 1.6, 0, 3.0)
		var baju: Color = [Color(0.6, 0.15, 0.1), Color(0.15, 0.35, 0.45), Color(0.45, 0.35, 0.1)][i]
		var o := Node3D.new()
		n.add_child(o)
		o.position = p
		o.set_meta("asal", p)
		o.set_meta("fase", i * 2.1)
		warga.append(o)
		Models.capsule(o, 0.22, 0.9, Vector3(0, 0.65, 0), baju)
		Models.capsule(o, 0.17, 0.34, Vector3(0, 1.3, 0), Color(0.62, 0.42, 0.28))
		Models.tube(n, 0.55, 0.55, 0.3, p + Vector3(0, 0.2, 0.6), Color(0.5, 0.34, 0.16))
		Models.capsule(n, 0.18, 0.4, p + Vector3(0, 0.45, 0.6), Color(0.85, 0.55, 0.1))
	return n

func ikuti() -> void:
	var p = null
	for it in g.selection.selected:
		if it.has("mil") and it.mil in prajurit() and (it.mil.type == "pahlawan" or it.mil.chief):
			p = it.mil
			break
	if p == null:
		return
	var depan := Vector2(sin(p.rotation.y), cos(p.rotation.y))
	var i := 0
	for s in prajurit():
		if s == p or s.chief or s.type == "pahlawan" or is_instance_valid(s.target):
			continue
		var tuju: Vector2 = p.p2() - depan * (2.0 + (i / 5) * 1.3) + depan.orthogonal() * ((i % 5) - 2) * 1.3
		i += 1
		if s.p2().distance_to(tuju) > 1.5:
			s.command("move", tuju)

# waktu lengkap termasuk pecahan jam, untuk disimpan
func saat() -> int:
	return unix + int(sisa / DETIK_PER_JAM * 3600.0)

func atur(u: int) -> void:
	unix = u - posmod(u, 3600)
	sisa = posmod(u, 3600) / 3600.0 * DETIK_PER_JAM
	hari = Time.get_datetime_dict_from_unix_time(unix).day
	kabar = ""
