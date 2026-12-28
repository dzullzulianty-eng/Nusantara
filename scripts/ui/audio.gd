extends Node
const S = preload("res://scripts/settings.gd")
const SFX := ["alam","warga","bangun","tempur","kapal","klik","tebang","pahat","cangkul","warga_pilih","warga_perintah","pasukan_pilih","pasukan_perintah"]
const KERJA := {"kayu":"tebang","batu":"pahat","emas":"pahat","makanan":"cangkul"}
var game := {}
var players := {}
var cool := {}
var wait := 0.0
var war := 0.0
var linked := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Musik", "Efek", "Suara"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for n in ["musik_desa", "musik_perang"]:
		_load(n, "Musik", true)
	for n in SFX:
		_load(n, "Suara" if n == "warga" or n.ends_with("_pilih") or n.ends_with("_perintah") else "Efek", n == "alam")
	if players.has("musik_perang"):
		players.musik_perang.volume_db = -60.0
	S.load_file()
	S.apply(get_tree())
	get_tree().node_added.connect(_hook)

func _load(n: String, bus: String, loop: bool) -> void:
	var path := "res://audio/%s.wav" % n
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStreamWAV = load(path)
	var a := AudioStreamPlayer.new()
	a.bus = bus
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		a.autoplay = true
	a.stream = stream
	add_child(a)
	players[n] = a

func _hook(n: Node) -> void:
	if n is BaseButton:
		n.pressed.connect(play.bind("klik"))

func play(n: String, gap := 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if players.has(n) and now >= cool.get(n, 0.0):
		cool[n] = now + gap
		players[n].play()

# bunyi sederhana saat warga/prajurit dipilih atau diperintah
func speak(items: Array, ordered: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < cool.get("ucap", 0.0):
		return
	for it in items:
		var army: bool = it.has("mil") and is_instance_valid(it.mil) and it.mil.team == 0 and it.mil.type != "bangunan"
		if army or it.has("unit"):
			cool["ucap"] = now + 0.4
			play(("pasukan" if army else "warga") + ("_perintah" if ordered else "_pilih"))
			return

func _link() -> void:
	linked = true
	game.selection.selection_changed.connect(speak.bind(false))
	game.selection.commanded.connect(speak.bind(true))
	game.hud.role.connect(func(_job): speak(game.selection.selected, true))

func _fade(n: String, on: bool, d: float) -> void:
	if players.has(n):
		players[n].volume_db = move_toward(players[n].volume_db, 0.0 if on else -60.0, d * 30.0)

func _process(d: float) -> void:
	war -= d
	_fade("musik_desa", war <= 0.0, d)
	_fade("musik_perang", war > 0.0, d)
	if game.is_empty():
		return
	if not linked:
		_link()
	wait -= d
	if wait > 0.0 or get_tree().paused:
		return
	wait = 0.3
	var view := Vector2(game.camera.target.x, game.camera.target.z)
	for u in game.eco.units:
		if u.state == "Bekerja" and view.distance_to(Vector2(u.position.x, u.position.z)) < 30.0:
			play(KERJA.get(u.job, "bangun"), 0.9)
	if randf() < 0.04:
		play("warga", 8.0)
	for s in game.army.list:
		if s.type != "bangunan":
			if s.swing > 0.0:
				war = 8.0
				play("tempur", 0.5)
			if s.ship() and s.order != "idle":
				play("kapal", 2.0)
