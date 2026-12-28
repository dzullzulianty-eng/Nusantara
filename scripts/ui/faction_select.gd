# Pemilihan karakter ala RTS klasik: tokoh 3D, bonus, lawan, tingkat kesulitan
extends CanvasLayer
signal done(level: String)
const T = preload("res://scripts/ui/ui_theme.gd")
const F = preload("res://scripts/factions.gd")
const G = preload("res://scripts/session.gd")
const Models = preload("res://scripts/economy/models.gd")
const LEVEL := ["mudah","normal","sulit"]
var mine: String = G.faction
var foe: String = G.enemy
var level := "normal"
var cross := false
var photos := {}
var big: TextureRect
var info: Label
var cards := {}
var foe_b: Button
var mode_b: Button
var level_b: Button

func btn(p: Node, text: String, f: Callable, size := Vector2(230, 70)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(f)
	p.add_child(b)
	return b

func _ready() -> void:
	var root := T.backdrop(self, 0.6)
	var mid := CenterContainer.new()
	root.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	mid.add_child(all)
	T.text(all, "Pilih Karakter", 38, T.GOLD)
	var row := HBoxContainer.new()
	all.add_child(row)
	var list := VBoxContainer.new()
	row.add_child(list)
	for id in F.DATA:
		var b := btn(list, "", func():
			mine = id
			refresh(), Vector2(300, 112))
		photos[id] = photo(id)
		b.icon = photos[id]
		b.add_theme_constant_override("icon_max_width", 80)
		cards[id] = b
	var frame := PanelContainer.new()
	row.add_child(frame)
	big = TextureRect.new()
	big.custom_minimum_size = Vector2(360, 420)
	big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(big)
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 440
	row.add_child(side)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 22)
	side.add_child(info)
	var bottom := HBoxContainer.new()
	all.add_child(bottom)
	foe_b = btn(bottom, "", func():
		var o := foes()
		foe = o[(o.find(foe) + 1) % o.size()]
		refresh())
	mode_b = btn(bottom, "", func():
		cross = not cross
		refresh())
	level_b = btn(bottom, "", func():
		level = LEVEL[(LEVEL.find(level) + 1) % 3]
		refresh())
	btn(bottom, "Kembali", finish.bind(""))
	btn(bottom, "⚔ Mulai Perang", func(): finish(level))
	refresh()

func foes() -> Array:
	return F.DATA.keys().filter(func(k): return k != mine) if cross else F.DATA[mine].sezaman

func finish(l: String) -> void:
	G.faction = mine
	G.enemy = foe
	done.emit(l)

func refresh() -> void:
	if not foe in foes():
		foe = foes()[0]
	for id in cards:
		cards[id].text = "%s%s\n%s" % ["▶ " if id == mine else "", F.TOKOH[id][0], F.DATA[id].nama]
	var d: Dictionary = F.DATA[mine]
	info.text = "%s\n%s · %s\n%s\n\n%s\n\nPasukan unik: %s\nKeahlian: %s (%s)" % [F.TOKOH[mine][0], F.TOKOH[mine][1], d.nama, d.periode, d.info.replace(" | ", "\n"), ", ".join(d.unik.values()), d.spesial[0], d.spesial[1]]
	foe_b.text = "Lawan: " + F.DATA[foe].nama
	mode_b.text = "Lintas Zaman" if cross else "Sezaman"
	level_b.text = "Musuh: " + level.capitalize()
	big.texture = photos[mine]
	var h: Array = F.HERO[mine]
	info.text += "\n\nKelebihan: %s\nHP %d · serang %d · armor %d · laju %.1f" % [h[5], h[0], h[1], h[3], h[4]]

# gambar tokoh; file .jpg milik sendiri diutamakan
func photo(id: String) -> Texture2D:
	var file := "res://art/tokoh/%s.jpg" % id
	return load(file if ResourceLoader.exists(file) else "res://art/tokoh/%s.png" % id)
