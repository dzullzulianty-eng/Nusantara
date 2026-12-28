extends Node3D
# pagi -> siang -> sore -> malam; jam diatur oleh kalender (waktu.gd): arah, warna, energi, langit
const KEYS := [
	[Vector3(-30,-55,0), Color(1.0,0.80,0.62), 1.8, Color(0.76,0.73,0.72)],
	[Vector3(-56,-25,0), Color(1.0,0.95,0.86), 2.1, Color(0.62,0.75,0.83)],
	[Vector3(-28,20,0), Color(1.0,0.66,0.40), 1.85, Color(0.81,0.65,0.53)],
	[Vector3(-50,60,0), Color(0.50,0.62,0.95), 1.1, Color(0.2,0.27,0.45)]]
static var malam := 0.0
var sun := DirectionalLight3D.new()
var env := Environment.new()
var clock := 150.0
var wait := 0.0

func atur_jam(jam: float) -> void:
	if jam < 6.0:
		jam += 24.0
	var tabel: Array = preload("res://scripts/world/waktu.gd").LANGIT
	for i in range(1, tabel.size()):
		if jam <= tabel[i][0]:
			clock = remap(jam, tabel[i - 1][0], tabel[i][0], tabel[i - 1][1], tabel[i][1]) * 180.0
			return

func _ready() -> void:
	add_to_group("langit")
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 190.0
	add_child(sun)
	sun.add_to_group("sun")
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 1.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.45
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 132.0
	env.fog_depth_end = 290.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_apply()

func _apply() -> void:
	var u := fposmod(clock / 180.0, 4.0)
	malam = smoothstep(2.4, 2.9, u) * (1.0 - smoothstep(3.4, 3.9, u))
	var i := int(u)
	var a: Array = KEYS[i]
	var b: Array = KEYS[(i + 1) % 4]
	var f := smoothstep(0.0, 1.0, u - i)
	var sky: Color = a[3].lerp(b[3], f)
	sun.rotation_degrees = a[0].lerp(b[0], f)
	sun.light_color = a[1].lerp(b[1], f)
	sun.light_energy = lerpf(a[2], b[2], f)
	env.background_color = sky
	env.fog_light_color = sky
	env.ambient_light_color = sky.lerp(Color(0.52,0.62,0.74), 0.55)

func _process(d: float) -> void:
	clock += d
	wait -= d
	if wait <= 0.0:
		wait = 0.25
		_apply()
