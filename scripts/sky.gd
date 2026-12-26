class_name SkyCycle
extends Node3D
## Tag und Nacht: Sonne, Himmelsfarben, Nebel.
const DAY_LEN := 720.0          # Sekunden je Tag
const NIGHT_START := .70        # Feierabend für dich, Schichtbeginn für die Maschinen
const NIGHT_END := .98
var t := .06
var day := 1
var is_night := false
var meer := MeshInstance3D.new()
var sun := DirectionalLight3D.new()
var dome := MeshInstance3D.new()
var shadows := true
var grau := 0.0                  # Wolkendecke
var nebel := 0.0
var blitz := 0.0

func _ready() -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 56
	sun.shadow_bias = .06
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = 1.2
	add_child(sun)
	var s := SphereMesh.new(); s.radius = 900; s.height = 1800; s.radial_segments = 32; s.rings = 16
	dome.mesh = s
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); m.render_priority = -100
	dome.material_override = m
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin = 1000
	add_child(dome)
	var pl := PlaneMesh.new(); pl.size = Vector2(3200, 3200); meer.mesh = pl; meer.position.y = 22.5; meer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; meer.extra_cull_margin = 1000; var mm := ShaderMaterial.new(); mm.shader = load("res://shaders/meer.gdshader"); mm.set_shader_parameter("rel", DB.rel_array); meer.material_override = mm; add_child(meer)
	apply()

func advance(dt: float) -> void:
	t += dt / DAY_LEN
	if t >= 1: t -= 1; day += 1
	var n := t > NIGHT_START and t < NIGHT_END
	if n != is_night:
		is_night = n
		Bus.day_changed.emit(n)
	apply()

func _lerp3(k: Array, x: float) -> Color:
	for i in k.size() - 1:
		if x <= k[i + 1][0]:
			return (k[i][1] as Color).lerp(k[i + 1][1], clampf((x - k[i][0]) / (k[i + 1][0] - k[i][0]), 0, 1))
	return k[-1][1]

const TOP := [[0.0, Color("7f8fd8")], [.08, Color("3f8fe4")], [.5, Color("2f7fdc")], [.60, Color("5a6cc8")], [.68, Color("5a3a94")], [.76, Color("0c0d28")], [.93, Color("0c0d28")], [1.0, Color("7f8fd8")]]
const HOR := [[0.0, Color("ffc3a0")], [.08, Color("cdeaf6")], [.5, Color("d6ecf4")], [.60, Color("ffcf9a")], [.68, Color("ff7d86")], [.76, Color("33204f")], [.93, Color("33204f")], [1.0, Color("ffc3a0")]]
const AMB := [[0.0, Color("a8959f")], [.08, Color("b0c2d4")], [.5, Color("b0c4d6")], [.60, Color("b39fa6")], [.68, Color("8a6a92")], [.76, Color("3b3c66")], [.93, Color("3b3c66")], [1.0, Color("a8959f")]]
const SUN := [[0.0, Color("ffb27a")], [.1, Color("fff2dc")], [.5, Color("fff2dc")], [.62, Color("ff9e58")], [.72, Color("ff5f58")], [1.0, Color("ffb27a")]]

func apply() -> void:
	# Sonne läuft von 0 (Aufgang) bis .72 (Untergang)
	var a := t / .74 * PI
	var night := smoothstep(.70, .76, t) * (1.0 - smoothstep(.93, 1.0, t))
	var dir := Vector3(cos(a), maxf(sin(a), .12), .42).normalized() if t < .74 else Vector3(-1, .12, .42).normalized()
	if t > .93: dir = Vector3(1, .12, .42).normalized()
	var rs := RenderingServer
	# Wetter: Wolken nehmen Farbe und Licht, ein Blitz macht kurz alles hell
	var tg := 1.0 - night * .82; var ct := _lerp3(TOP, t).lerp(Color(.44, .49, .55) * tg, grau * .85); var cf := _lerp3(HOR, t).lerp(Color(.62, .66, .70) * tg, grau * .8); var ca := _lerp3(AMB, t) * (1.0 - grau * .26); var cs := _lerp3(SUN, t) * (1.0 - grau * .8)
	if blitz > 0: ct = ct.lerp(Color(.9, .93, 1), blitz * .7); cf = cf.lerp(Color(.9, .93, 1), blitz * .6); ca = ca.lerp(Color(1, 1, 1), blitz * .7)
	ct.a = 1; cf.a = 1; ca.a = 1; cs.a = 1
	rs.global_shader_parameter_set("g_top", ct); rs.global_shader_parameter_set("g_fog", cf);
	rs.global_shader_parameter_set("g_amb", ca); rs.global_shader_parameter_set("g_sun_col", cs)
	rs.global_shader_parameter_set("g_sun_dir", dir); rs.global_shader_parameter_set("g_night", night)
	# nachts dient das Richtungslicht als schwacher Mond
	var ld := dir if night < .5 else Vector3(.35, .8, -.4).normalized()
	sun.look_at_from_position(Vector3.ZERO, -ld, Vector3.UP)
	var str := 1.0 - smoothstep(.66, .74, t) if t < .8 else smoothstep(.96, 1.0, t)
	if t < .04: str = 1.0
	sun.light_color = _lerp3(SUN, t) if night < .5 else Color("7f9ae0")
	# Mit Schatten addiert der Kompatibilitäts-Renderer das Sonnenlicht erst nach der
	# Farbraumwandlung, dort wirkt es viel stärker. Deshalb zwei Stärken.
	var day_e := .13 if shadows else .55
	var moon_e := .02 if shadows else .12
	str *= 1.0 - grau * .85
	sun.light_energy = day_e * str if night < .5 else moon_e * smoothstep(.5, 1.0, night)
	sun.shadow_enabled = shadows

func clock() -> String:
	var h := fmod(6.0 + t / NIGHT_START * 14.0, 24.0) if t < NIGHT_START else fmod(20.0 + (t - NIGHT_START) / (1.0 - NIGHT_START) * 10.0, 24.0)
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 6) * 10]
