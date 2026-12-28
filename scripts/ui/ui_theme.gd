# Tema menu: kayu gelap dan emas
extends RefCounted
const GOLD := Color(0.96, 0.82, 0.46)

static func box(bg: Color, border := Color(0.72, 0.56, 0.24), pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(pad)
	return s

static func tex(n: String, m := 18, pad := 10) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://art/ui/%s.png" % n)
	s.set_texture_margin_all(m)
	s.set_content_margin_all(pad)
	return s

static func make() -> Theme:
	var t := Theme.new()
	for k in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(k, "Button", tex("btn_" + k, 12, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.5, 0.42))
	t.set_color("font_color", "Label", Color(0.97, 0.91, 0.74))
	t.set_stylebox("panel", "PanelContainer", tex("panel", 18, 22))
	t.set_stylebox("background", "ProgressBar", box(Color(0.1, 0.06, 0.03), Color(0.72, 0.56, 0.24), 0))
	t.set_stylebox("fill", "ProgressBar", box(Color(0.90, 0.68, 0.24), Color(0.96, 0.82, 0.46), 0))
	return t

# panel melayang: rata tengah, sedikit di bawah bar atas, di rasio layar apa pun
static func top_center(c: Control, top := 64.0) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER_TOP)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = top
	c.offset_bottom = top

# latar bergambar yang memenuhi layar; mengembalikan akar bertema
static func backdrop(layer: Node, shade: float) -> Control:
	var root := Control.new()
	root.theme = make()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load("res://art/%s.png" % ("menu_blur" if shade >= 0.5 else "menu_bg"))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(bg)
	# menutupi layar, menempel kiri-atas agar logo tidak pernah terpotong
	var fit := func():
		var s: Vector2 = bg.texture.get_size()
		bg.size = s * maxf(root.size.x / s.x, root.size.y / s.y)
	root.resized.connect(fit)
	fit.call_deferred()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.06, shade * (0.4 if shade >= 0.5 else 1.0))
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return root

static func text(p: Node, s: String, size: int, color = null) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.03))
	if color != null:
		l.add_theme_color_override("font_color", color)
	p.add_child(l)
	return l
