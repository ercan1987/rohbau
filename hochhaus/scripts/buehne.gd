class_name Buehne
extends Node3D
## Baustelle, Stadt, Himmel, Fernsehturm und der Kran
const ZIEL := 24.0
const OHNE := 6.0                 # Ohne Schatten rechnet der Renderer das Sonnenlicht anders dazu
var haus := ShaderMaterial.new()      # Licht für alles auf der Baustelle
var himmel := ShaderMaterial.new()
var stadt: Array[ShaderMaterial] = []
var platte := AnimatableBody3D.new()
var sonne := DirectionalLight3D.new()
var mast := MeshInstance3D.new()
var ausleger := MeshInstance3D.new()
var katze := MeshInstance3D.new()
var haken := MeshInstance3D.new()
var seile: Array[MeshInstance3D] = []
var gaffer: Array[Mensch] = []
const TAG := [Color("6f97c2"), Color("9ab0d2"), Color("cfc4d0")]
const NACHT := [Color("231f4a"), Color("32295c"), Color("4a3268")]

func _init() -> void:
	haus.shader = load("res://shaders/haus.gdshader"); himmel.shader = load("res://shaders/himmel.gdshader"); haus.set_shader_parameter("an", 1.0)
	platte.sync_to_physics = false; platte.collision_layer = 1; add_child(platte)
	_koerper(platte, Vector3(0, -.5, 0), Vector3(14, 1, 5)); var bo := StaticBody3D.new(); add_child(bo)
	_koerper(bo, Vector3(0, -1.5, 0), Vector3(60, 2, 8)); _koerper(bo, Vector3(-15.5, 5, 0), Vector3(1, 12, 8)); _koerper(bo, Vector3(16.5, 5, 0), Vector3(1, 12, 8))
	for b: PhysicsBody3D in [platte, bo]: var pm := PhysicsMaterial.new(); pm.friction = 1; b.physics_material_override = pm
	var k := Bau.new(); k.box(Vector3(0, -.42, 0), Vector3(14, .84, 5), Color("aeb1b0"), .05)
	for i in 14: k.box(Vector3(-6.5 + i, -.2, 2.53), Vector3(1.0, .34, .06), Color("f2c230") if i % 2 else Color("1e2340"), .01)
	var p := MeshInstance3D.new(); p.mesh = k.mesh(); p.material_override = haus; platte.add_child(p)
	# Boden, Straße, Zaun
	k = Bau.new(); k.box(Vector3(0, -1, -8), Vector3(240, 1, 44), Color("c49a62"), .02); k.box(Vector3(0, -1, 18), Vector3(240, .96, 9), Color("5d6270"), .02); k.box(Vector3(0, -1, 13), Vector3(240, 1.1, 1.6), Color("b9b3a8"), .02); k.box(Vector3(0, -1, 40), Vector3(240, 1, 36), Color("7fa35f"), .02)
	for i in 24: k.box(Vector3(-69 + i * 6, -.51, 18), Vector3(2.6, .02, .25), Color("f1ece0"), .005)
	for i in 34: k.box(Vector3(-49.5 + i * 3, .45, -9), Vector3(2.9, 2.0, .12), Color("e8763a") if i % 2 else Color("f4ead6"), .03); k.box(Vector3(-51 + i * 3, .45, -9.1), Vector3(.14, 2.3, .2), Color("6b4a38"), .02)
	for e in [[-13.5, -5, 1.6], [-15.4, -4, 1.1], [13.6, -6, 1.3]]: k.ball(Vector3(e[0], -.5, e[1]), Vector3(e[2] * 1.5, e[2], e[2]), Color("a9824f"), 12)
	for i in 4: k.box(Vector3(9.4, -.35 + i * .3, -4.2), Vector3(3.2 - (i % 2) * .3, .26, 1.6), Color("c98b4a").darkened(i * .05), .02)
	# Bauwagen
	k.box(Vector3(-15.5, 1.15, -5.5), Vector3(5, 2.5, 2.4), Color("2fa39a"), .06); k.box(Vector3(-15.5, 2.5, -5.5), Vector3(5.4, .2, 2.8), Color("f4ead6"), .05); k.box(Vector3(-14.6, 1.35, -4.28), Vector3(1.2, .9, .06), Bau.lampe("ffe9b0"), .03); k.box(Vector3(-16.6, .95, -4.28), Vector3(.9, 1.9, .08), Color("e8763a"), .03)
	for x in [-17.0, -14.0]: k.cyl(Vector3(x, -.1, -4.1), .42, .25, Color("1e2340"), 14, Basis(Vector3.RIGHT, PI / 2))
	# Lieferwagen
	k.box(Vector3(13.6, 1.45, 4.2), Vector3(4.6, 2.9, 2.6), Color("f4ead6"), .08); k.box(Vector3(10.3, .95, 4.2), Vector3(1.9, 2.1, 2.5), Color("2f6db0"), .22); k.box(Vector3(9.75, 1.4, 4.2), Vector3(.95, .9, 2.2), Color("9ad0dc"), .1); k.box(Vector3(13.6, 1.5, 5.52), Vector3(3.6, .7, .04), Color("e8482f"), .02)
	for x in [10.4, 12.6, 15.0]: k.cyl(Vector3(x, 0, 5.3), .48, .3, Color("1e2340"), 16, Basis(Vector3.RIGHT, PI / 2)); k.cyl(Vector3(x, 0, 5.58), .2, .06, Color("cfd6da"), 10, Basis(Vector3.RIGHT, PI / 2))
	# Fernsehturm: genau so hoch wie das Ziel
	var T := Vector3(11.6, -.5, -3.4); var h := ZIEL + .5
	for i in 8: var a := .9 - i * .085; k.lathe(T + Vector3(0, i * h * .087, 0), [[a, 0], [a - .085, h * .087]], Color("e8482f") if i % 2 else Color("f7f2e6"), 14)
	k.ball(T + Vector3(0, h * .74, 0), Vector3(1.75, 1.1, 1.75), Color("d5dde2"), 18); k.lathe(T + Vector3(0, h * .735, 0), [[1.78, 0], [1.78, .3]], Bau.lampe("ffd98a"), 18)
	k.lathe(T + Vector3(0, h * .78, 0), [[.3, 0], [.22, h * .1]], Color("e8482f"), 10); k.lathe(T + Vector3(0, h * .88, 0), [[.16, 0], [.05, h * .12], [0, h * .12]], Color("f7f2e6"), 8)
	var g := MeshInstance3D.new(); g.mesh = k.mesh(); g.material_override = haus; add_child(g)
	# Stadt in drei Schichten
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for s in 3:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/stadt.gdshader"); m.set_shader_parameter("tagfarbe", TAG[s]); m.set_shader_parameter("nachtfarbe", NACHT[s]); stadt.append(m)
		var b := Bau.new(); var z: float = [-32.0, -58.0, -96.0][s]; var x := -95.0 - s * 40
		while x < 95 + s * 40:
			var w := rng.randf_range(5, 11) * (1 + s * .3); var hh := rng.randf_range(5, 13) * (1 + s * .75); var c := Color(rng.randf(), 1, 0)
			b.box(Vector3(x + w * .5, hh * .5 - 1, z - rng.randf() * 6), Vector3(w, hh, 8), c, .02)
			var art := rng.randi() % 5; c.g = 0
			if art == 0: b.box(Vector3(x + w * .5, hh - 1 + w * .16, z - 3), Vector3(w * .98, w * .32, 7), c, .02, 1, Basis.IDENTITY, Vector2(.05, 1))
			elif art == 1: b.box(Vector3(x + w * .3, hh, z - 2), Vector3(w * .3, 2.4, 2), c, .02)
			elif art == 2: b.cyl(Vector3(x + w * .6, hh - 1, z - 2), 1.1, 2.6, c, 10); b.cyl(Vector3(x + w * .2, hh - 1, z - 2), .12, 5, c, 5)
			x += w + rng.randf_range(-.4, 1.6)
		var o := MeshInstance3D.new(); o.mesh = b.mesh(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	sonne.rotation_degrees = Vector3(-42, 38, 0); sonne.light_color = Color("ffe6c4"); sonne.shadow_enabled = true; sonne.directional_shadow_max_distance = 75; sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sonne.shadow_bias = .06; sonne.shadow_normal_bias = 1.5; add_child(sonne)
	_kran()
	var L := [["d8432f", "hut", "f0c09a"], ["2f7fb8", "haube", "8a5a3c"], ["f0b43c", "dutt", "eab98e"], ["4f8a4a", "stirnband", "c98d62"], ["8a5a9c", "professor", "f0c09a"]]
	for i in 5: var q := Mensch.new(L[i], haus); q.position.z = 9.2 + (i % 2) * .7; q.boden = -.5; q.von = -9.5 + i * 3.6; q.bis = q.von + 2.4; q.x = q.von + 1; q.ziel = q.x; add_child(q); gaffer.append(q)

func _koerper(b: Node3D, at: Vector3, s: Vector3) -> void: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; c.position = at; b.add_child(c)

func _gitter(k: Bau, l: float, hoch: bool, b: float, c: Color) -> void:
	var n := int(l / (b * 1.1)); var e := l / n
	for s in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(-.5, .5), Vector2(.5, .5)]:
		var p := Vector3(s.x * b, l * .5, s.y * b) if hoch else Vector3(l * .5, s.x * b, s.y * b)
		k.box(p, Vector3(.13, l, .13) if hoch else Vector3(l, .13, .13), c, .02)
	for i in n:
		var w := atan2(b, e) * (1 if i % 2 else -1); var g := sqrt(b * b + e * e)
		for z in [-.5, .5]: var p := Vector3(0, (i + .5) * e, z * b) if hoch else Vector3((i + .5) * e, 0, z * b); k.box(p, Vector3(.07, g, .07) if hoch else Vector3(g, .07, .07), c, .01, 1, Basis(Vector3.BACK, w))

func _kran() -> void:
	var gelb := Color("f2b21e"); var k := Bau.new(); _gitter(k, 70, true, 1.3, gelb); mast.mesh = k.mesh(); k = Bau.new()
	_gitter(k, 25, false, .9, gelb); k.box(Vector3(-3.4, 0, 0), Vector3(6.5, .3, 1.0), gelb, .04); k.box(Vector3(-5.6, -.9, 0), Vector3(1.8, 1.7, 1.2), Color("8d9196"), .06); k.box(Vector3(.2, -1.25, .85), Vector3(1.5, 1.6, 1.3), Color("e8482f"), .12); k.box(Vector3(.3, -1.1, 1.51), Vector3(1.1, .9, .06), Bau.lampe("bfe3ee"), .04)
	k.box(Vector3(0, 1.9, 0), Vector3(.7, 3.4, .7), gelb, .04, 1, Basis.IDENTITY, Vector2(.3, .3))
	for e in [[Vector3(0, 3.5, 0), Vector3(17, .4, 0)], [Vector3(0, 3.5, 0), Vector3(-5.6, .2, 0)]]: var d: Vector3 = e[1] - e[0]; k.box((e[0] + e[1]) * .5, Vector3(d.length(), .06, .06), Bau.TINTE, .01, 1, Basis(Vector3.BACK, atan2(d.y, d.x)))
	ausleger.mesh = k.mesh(); k = Bau.new(); k.box(Vector3(0, -.62, 0), Vector3(1.3, .35, 1.2), Color("e8482f"), .06); katze.mesh = k.mesh()
	k = Bau.new(); k.box(Vector3.ZERO, Vector3(.55, .6, .4), Color("e8482f"), .1); k.box(Vector3(0, 0, .21), Vector3(.56, .16, .02), Color("f7f2e6"), .005); k.lathe(Vector3(0, -.62, 0), [[.2, 0], [.27, .07], [.2, .14]], Color("3a3f4a"), 12, Basis(Vector3.RIGHT, PI / 2)); haken.mesh = k.mesh()
	k = Bau.new(); k.box(Vector3(0, -.5, 0), Vector3(.05, 1, .05), Bau.TINTE, .005); var sm := k.mesh()
	for i in 4: var s := MeshInstance3D.new(); s.mesh = sm; seile.append(s)
	for o: MeshInstance3D in [mast, ausleger, katze, haken] + seile: o.material_override = haus; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(o)
	mast.position = Vector3(-11.2, -60, -2.6); mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func spanne(o: Node3D, a: Vector3, b: Vector3, dick := 1.0) -> void:
	var d := a - b; var l := maxf(.01, d.length()); o.position = a; var y := d / l; var x := y.cross(Vector3.BACK).normalized() if absf(y.z) < .99 else Vector3.RIGHT
	o.basis = Basis(x * dick, y * l, x.cross(y) * dick)

func kran(y: float, h: Vector3, teil_a: Vector3, teil_b: Vector3, dran: bool) -> void:
	mast.position.y = y - 70 + .2; ausleger.position = Vector3(-11.2, y, -2.6); ausleger.rotation.y = -.13; katze.position = Vector3(h.x, y, lerpf(-2.6, .6, (h.x + 11.2) / 25)); haken.position = h
	for i in 2: spanne(seile[i], katze.position + Vector3(-.3 + i * .6, -.7, 0), h + Vector3(-.2 + i * .4, .25, 0)); seile[i + 2].visible = dran
	if dran: spanne(seile[2], h + Vector3(0, -.45, 0), teil_a); spanne(seile[3], h + Vector3(0, -.45, 0), teil_b)

func licht(n: float, sturm: float, hoch: float, mats: Array) -> void:
	for m: ShaderMaterial in [haus] + mats: m.set_shader_parameter("nacht", n); m.set_shader_parameter("dunst", Color("fbd6ae").lerp(Color("5a3468"), n)); m.set_shader_parameter("sonne", lerpf(.30, .08, n) * (1.0 if sonne.shadow_enabled else OHNE))
	sonne.light_color = Color("ffe2b8").lerp(Color("9ab0ff"), n)
	himmel.set_shader_parameter("nacht", n); himmel.set_shader_parameter("sturm", sturm); himmel.set_shader_parameter("hoch", hoch)
	for m in stadt: m.set_shader_parameter("nacht", n)
