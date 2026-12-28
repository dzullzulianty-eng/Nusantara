extends CanvasLayer
signal done
const T = preload("res://scripts/ui/ui_theme.gd")
const F = preload("res://scripts/factions.gd")
const S = preload("res://scripts/settings.gd")
const G = preload("res://scripts/session.gd")
const Save = preload("res://scripts/save.gd")
var box := VBoxContainer.new()
var side := PanelContainer.new()
var skala := 0.765

func _ready() -> void:
	S.load_file()
	var root := T.backdrop(self, 0.0)
	root.add_child(side)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.add_theme_constant_override("separation", 6)
	side.add_child(box)
	var slogan := TextureRect.new()
	slogan.texture = load("res://art/ui/slogan.png")
	slogan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(slogan)
	slogan.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	slogan.offset_left = 8
	slogan.offset_right = 389
	slogan.offset_top = -120
	slogan.offset_bottom = -27
	home()

# tiap halaman: menu utama polos seperti rancangan, submenu di atas panel
func clear(title: String) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var main := title == ""
	var st: StyleBox = StyleBoxEmpty.new() if main else T.tex("panel", 18, 16)
	side.add_theme_stylebox_override("panel", st)
	if not main:
		T.text(box, title, 30, T.GOLD)
	side.set_anchors_preset(Control.PRESET_TOP_RIGHT if main else Control.PRESET_CENTER_RIGHT)
	side.grow_vertical = Control.GROW_DIRECTION_END if main else Control.GROW_DIRECTION_BOTH
	# ikuti skala latar agar tombol utama tepat di posisi rancangan pada rasio apa pun
	var vp := get_viewport().get_visible_rect().size
	skala = maxf(vp.x / 1672.0, vp.y / 941.0)
	side.offset_right = minf(1648.0 * skala - vp.x, -16.0) if main else -20.0
	side.offset_left = side.offset_right
	side.offset_top = minf(328.0 * skala, vp.y - 402.0) if main else 0.0
	side.offset_bottom = side.offset_top
	box.modulate.a = 0.0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.25)

func btn(text: String, f: Callable, on := true, ikon := "", merah := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not on
	b.focus_mode = Control.FOCUS_NONE
	var tall := merah or "\n" in text
	b.custom_minimum_size = Vector2(475.0 * skala if ikon else 400.0, 70 if tall else 58)
	b.add_theme_font_size_override("font_size", 19 if "\n" in text else (30 if merah else 26))
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	for k in ["normal", "hover", "pressed", "disabled"]:
		var n := "plat_merah" if (merah and k != "disabled") or k == "pressed" else "plat_gelap"
		var st := StyleBoxTexture.new()
		st.texture = load("res://art/ui/%s.png" % n)
		st.texture_margin_left = 42 if n == "plat_merah" else 41
		st.texture_margin_right = 61
		st.content_margin_left = 34
		st.content_margin_right = 52
		if k == "disabled": st.modulate_color = Color(0.55, 0.55, 0.55)
		b.add_theme_stylebox_override(k, st)
	if ikon:
		b.icon = load("res://art/ui/ik_%s.png" % ikon)
		b.add_theme_constant_override("icon_max_width", 46 if merah else 38)
		b.expand_icon = false
	b.pressed.connect(f)
	box.add_child(b)
	return b

func home() -> void:
	clear("")
	btn("Mulai Game", start, true, "pedang", true)
	btn("Mode Kampanye", campaign, true, "benteng")
	btn("Mode Sandbox", go.bind("sandbox"), true, "peta")
	btn("Prestasi", awards, true, "piala")
	btn("Pengaturan", func():
		clear("Pengaturan")
		S.rows(box, get_tree())
		btn("Kembali", home), true, "gerigi")
	btn("Keluar", func(): get_tree().quit(), true, "pintu")

func awards() -> void:
	clear("Prestasi %d/%d" % [S.PRESTASI.filter(func(p): return got(p[0])).size(), S.PRESTASI.size()])
	for p in S.PRESTASI:
		var l := T.text(box, "%s %s\n%s" % ["★" if got(p[0]) else "☆", p[1], p[2]], 20, T.GOLD if got(p[0]) else Color(0.72, 0.66, 0.56))
		l.custom_minimum_size.x = 420
	btn("Kembali", home)

func got(k: String) -> bool:
	return S.data.prestasi.has(k) or (k == "kampanye" and int(S.data.mission) >= G.MISSIONS.size())

func start() -> void:
	clear("Pilih Mode")
	var saved: Dictionary = Save.read()
	if not saved.is_empty():
		btn("Lanjutkan Permainan", func():
			var x: Array = saved.session
			G.level = x[1]
			G.mission = x[2]
			G.faction = x[3]
			G.enemy = x[4]
			G.resume = true
			go(x[0], x[1]), true, "", true)
	btn("Tutorial (pemain baru)", go.bind("tutorial"))
	btn("Pertempuran Bebas", battle)
	btn("Survival Zombie", go.bind("survival"))
	btn("Mode Bertahan", go.bind("bertahan"))
	btn("Pembangunan Kerajaan", go.bind("bangun"))
	var k := btn("Kerajaan: %s" % F.DATA[G.faction].nama, choose)
	k.icon = load("res://art/lambang_%s.png" % G.faction)
	k.add_theme_constant_override("icon_max_width", 40)
	btn("Kembali", home)

func campaign() -> void:
	clear("Kampanye (skenario rekaan)")
	for i in G.MISSIONS.size():
		var m: Array = G.MISSIONS[i]
		var pick := func():
			G.mission = i
			go("kampanye", m[3])
		btn("%d. %s · %s\n%s" % [i + 1, m[0], F.DATA[m[1]].nama, m[5]], pick, i <= int(S.data.mission))
	btn("Kembali", home)

func battle() -> void:
	var p = preload("res://scripts/ui/faction_select.gd").new()
	p.layer = 3
	add_child(p)
	var level: String = await p.done
	p.queue_free()
	if level:
		go("bebas", level)
	else:
		home()

func choose() -> void:
	battle()

func go(mode: String, level := "") -> void:
	G.mode = mode
	G.level = level
	var m: Array = G.MISSIONS[G.mission]
	F.ids = [m[1], m[2]] if mode == "kampanye" else [G.faction, G.enemy]
	done.emit()
