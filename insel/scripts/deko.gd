class_name Deko
extends Node3D
## Pflanzen, Zutaten zum Aufsaugen, Betonmischer, Boote, Vögel, ferne Inseln
var w: Welt
var mat := ShaderMaterial.new()
var pmat := ShaderMaterial.new()
var pflanzen: Array = []          # {n, p, art}
var zutaten: Array = []           # {art, p, n, weg}
var halme: MultiMeshInstance3D
var halm_p := PackedVector3Array()
var mischer := Node3D.new()
var trommel := MeshInstance3D.new()
var antenne := MeshInstance3D.new()
var boot := Node3D.new()
var voegel: Array = []
var _z := 0
const ZFARBE := {"pilz": "7ef0c8", "saft": "ff5f8f", "glut": "ff7a2a"}
const MISCHER := Vector2(1.5, 9.5)

static var netz := {}
func _n(k: Bau, m: Material, schatten := true) -> MeshInstance3D: var o := MeshInstance3D.new(); o.mesh = k.mesh(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return o

func bau(welt: Welt) -> void:
	w = welt; mat.shader = load("res://shaders/ding.gdshader"); pmat.shader = mat.shader; pmat.set_shader_parameter("wind", 1.0); var r := RandomNumberGenerator.new(); r.seed = 8
	# Kugelbäume in drei Sorten
	var sorten: Array = []
	for f: Array in [["ff9a76", "ffb38f", "8a4f5e"], ["5fb58a", "86cf9c", "7a5148"], ["e77fa3", "f5a3bb", "6d4660"]]:
		var k := Bau.new(); k.lathe(Vector3(0, -.4, 0), [[.24, 0], [.15, .7], [.1, 2.0], [.13, 2.6]], Color(f[2]), 9)
		k.ball(Vector3(0, 2.9, 0), Vector3(1.05, .95, 1.05), Color(f[0]), 16); k.ball(Vector3(.75, 2.35, .3), Vector3.ONE * .55, Color(f[1]), 12); k.ball(Vector3(-.7, 2.45, -.35), Vector3.ONE * .5, Color(f[1]), 12); k.ball(Vector3(-.1, 3.7, .2), Vector3.ONE * .5, Color(f[1]), 12)
		for i in 5: k.ball(Vector3(cos(i * 1.9) * 1.0, 2.9 + sin(i * 2.3) * .4, sin(i * 1.9) * 1.0), Vector3.ONE * .11, Color("fff0c9"), 6)
		sorten.append(k.mesh())
	var n := 0
	while n < 30:
		var x := r.randf_range(-19, 23.5); var z := r.randf_range(-19.5, 17); var y := w.boden(x, z); var p := Vector3(x, y, z)
		if y < 6.1 or w.stoff(p - Vector3(0, .1, 0)) != Welt.GRAS or w.normale(p).y < .85 or Vector2(x - 1.5, z - 9.5).length() < 5.5 or Vector2(x - 5, z - 3).length() < 4.5 or pflanzen.any(func(q: Dictionary) -> bool: return q.p.distance_to(p) < 2.4): n += 1 if r.randf() < .02 else 0; continue
		var o := MeshInstance3D.new(); o.mesh = sorten[n % 3]; o.material_override = pmat; o.position = p; o.rotation.y = r.randf() * TAU; o.scale = Vector3.ONE * r.randf_range(.65, 1.15); add_child(o); pflanzen.append({"n": o, "p": p, "art": "baum", "v": 0.0}); n += 1
	# Zutaten
	for e: Array in [["pilz", 9], ["saft", 10]]:
		n = 0; var versuch := 0
		while n < e[1] and versuch < 900:
			versuch += 1; var x := r.randf_range(-17, 20); var z := r.randf_range(-18, 15); var y := w.boden(x, z); var p := Vector3(x, y, z)
			if y < 5.7 or y > 11 or w.normale(p).y < .75 or zutaten.any(func(q: Dictionary) -> bool: return q.p.distance_to(p) < 2.2): continue
			_zutat(e[0], p); n += 1
	_zutat("saft", Vector3(6.2, w.boden(6.2, 7.0), 7.0)); _zutat("pilz", Vector3(-2.6, w.boden(-2.6, 5.4), 5.4)); _zutat("pilz", Vector3(-3.6, w.boden(-3.6, 6.4), 6.4))
	for p: Vector3 in [Vector3(-7, 8, -8), Vector3(-8.6, 8, -7), Vector3(-6, 8, -9.6), Vector3(-5.4, 8, -7.2), Vector3(-9, 8, -9)]: _zutat("glut", Vector3(p.x, (w.strahl(p, Vector3.DOWN, 5.0) as Vector3).y if w.strahl(p, Vector3.DOWN, 5.0) != null else 6.0, p.z))
	for q: Vector2 in [Vector2(-9.5, -1.5), Vector2(12.5, 5.5)]: _zutat("glut", Vector3(q.x, w.boden(q.x, q.y), q.y))
	# Grasbüschel
	var k := Bau.new(); for i in 5: k.ball(Vector3(cos(i * 1.26) * .07, .09, sin(i * 1.26) * .07), Vector3(.03, .15, .03), Color("76b85c"), 7, Basis(Vector3(sin(i * 1.26), 0, -cos(i * 1.26)), .35))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = k.mesh(); var ts: Array = []
	for i in 900: var x := r.randf_range(-19, 23.5); var z := r.randf_range(-19.5, 17); var y := w.boden(x, z); var p := Vector3(x, y, z); if y > 6.1 and w.stoff(p - Vector3(0, .1, 0)) == Welt.GRAS and w.normale(p).y > .8: ts.append(Transform3D(Basis(Vector3.UP, r.randf() * 6).scaled(Vector3.ONE * r.randf_range(.7, 1.5)), p)); halm_p.append(p)
	mm.instance_count = ts.size(); for i in ts.size(): mm.set_instance_transform(i, ts[i])
	halme = MultiMeshInstance3D.new(); halme.multimesh = mm; halme.material_override = pmat; halme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(halme)
	_mischer(); _boote(); _fern(r)
	k = Bau.new(); k.cyl(Vector3.ZERO, .05, 1.7, Color("e8e2d8"), 8); k.lathe(Vector3(0, 1.3, .1), [[0, 0], [.35, .06], [.55, .2]], Color("ff7a5c"), 16, Basis(Vector3.RIGHT, 1.0)); k.ball(Vector3(0, 1.75, 0), Vector3.ONE * .1, Bau.lampe("ff5f5f"), 8); k.cyl(Vector3.ZERO, .3, .15, Color("6b6478"), 12)
	antenne.mesh = k.mesh(); antenne.material_override = mat; antenne.position = Vector3(-15.5, w.boden(-15.5, 11.4), 11.4); add_child(antenne)
	k = Bau.new(); k.ball(Vector3(0, .17, 0), Vector3(.17, .16, .2), Color("fdf6ea"), 10); k.ball(Vector3(0, .32, .1), Vector3.ONE * .1, Color("fdf6ea"), 9); k.ball(Vector3(0, .31, .21), Vector3(.03, .025, .06), Color("ff9a3a"), 6); k.ball(Vector3(0, .2, -.2), Vector3(.08, .03, .1), Color("5f7f9a"), 7)
	for s in [-.05, .05]: k.ball(Vector3(s, .35, .18), Vector3.ONE * .018, Color("2b2640"), 5)
	var vm := k.mesh(); for i in 6: var o := MeshInstance3D.new(); o.mesh = vm; o.material_override = mat; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.position = Vector3(r.randf_range(-10, 10), 9, r.randf_range(6, 14)); add_child(o); voegel.append({"n": o, "z": Vector3.ZERO, "t": randf() * 3, "h": 0.0})

func _zutat(art: String, p: Vector3) -> void:
	if not netz.has(art):
		var k := Bau.new(); var c := ZFARBE[art] as String
		match art:
			"pilz": for e in [[0, 0, 1.0], [.28, .1, .65], [-.2, .22, .5]]: var s: float = e[2]; k.lathe(Vector3(e[0], 0, e[1]), [[.07 * s, 0], [.05 * s, .4 * s], [.06 * s, .5 * s]], Color("f4ecdf"), 8); k.lathe(Vector3(e[0], .4 * s, e[1]), [[.1 * s, 0], [.3 * s, .02], [.27 * s, .16 * s], [.13 * s, .27 * s], [0, .3 * s]], Bau.lampe(c), 12)
			"saft": k.ball(Vector3(0, .1, 0), Vector3(.28, .14, .28), Color("4f9c6b"), 10); for e in [[0, .34, 0, .24], [.22, .24, .1, .16], [-.18, .26, .12, .17], [.02, .24, -.2, .15]]: k.ball(Vector3(e[0], e[1], e[2]), Vector3.ONE * e[3], Color(c), 12); k.ball(Vector3(e[0] - .07, e[1] + e[3] * .6, e[2] + .08), Vector3.ONE * e[3] * .2, Color("ffe3ec"), 6)
			"glut": for e in [[0, 0, .0, .55], [.2, .08, .5, .36], [-.18, .05, -.45, .4]]: k.lathe(Vector3(e[0], -.05, e[1]), [[.13, 0], [.16, e[3] * .5], [.08, e[3] * .9], [0, e[3]]], Bau.lampe(c), 9, Basis(Vector3.BACK, -e[2]))
		netz[art] = k.mesh()
	var o := MeshInstance3D.new(); o.mesh = netz[art]; o.material_override = mat; o.position = p; o.rotation.y = p.x * 3; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); zutaten.append({"art": art, "p": p, "n": o, "weg": 0.0, "zug": 0.0})

func _mischer() -> void:
	var k := Bau.new(); var g := Color("ffb52e"); var t := Color("2b2640"); var W := Color("fdf6ea")
	k.box(Vector3(0, .75, 0), Vector3(1.9, .3, 4.6), t, .12, 2); k.box(Vector3(0, 1.45, 1.75), Vector3(1.8, 1.5, 1.2), g, .42, 3); k.box(Vector3(0, 1.7, 2.12), Vector3(1.4, .7, .6), Color("9fdce4"), .25, 3); k.box(Vector3(0, .95, 2.38), Vector3(1.5, .25, .16), W, .07, 2)
	for s in [-.6, .6]: k.ball(Vector3(s, 1.1, 2.36), Vector3(.15, .15, .08), Bau.lampe("fff0b8"), 9)
	for z in [-1.5, 0.0, 1.6]: for s in [-1.0, 1.0]: k.lathe(Vector3(s * 1.0 - .17, .5, z), [[0, 0], [.4, 0], [.5, .08], [.5, .26], [.4, .34], [0, .34]], t, 16, Basis(Vector3.BACK, -PI / 2)); k.lathe(Vector3(s * 1.0 - .2, .5, z), [[0, 0], [.2, 0], [.2, .4], [0, .4]], W, 10, Basis(Vector3.BACK, -PI / 2))
	k.box(Vector3(0, 1.25, -1.9), Vector3(1.2, .9, .2), g, .08, 2); k.lathe(Vector3(0, 2.75, -2.15), [[.22, 0], [.5, .4], [.55, .45]], g, 14); mischer.add_child(_n(k, mat))
	k = Bau.new(); k.lathe(Vector3(0, -1.5, 0), [[0, 0], [.45, .03], [.95, .7], [1.05, 1.4], [.85, 2.2], [.45, 2.9], [.42, 3.1], [0, 3.05]], Color("ff7a5c"), 22)
	for i in 26: var a := i * .62; var y := -1.0 + i * .085; var rr := 1.04 - pow(maxf(0, y + .1) / 1.7, 2.0) * .55 - pow(maxf(0, -y - .4), 2.0) * .3; k.ball(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(.14, .08, .14), W, 12)
	trommel.mesh = k.mesh(); trommel.material_override = mat; trommel.position = Vector3(0, 2.0, -.55); trommel.rotation.x = -1.05; mischer.add_child(trommel)
	mischer.position = Vector3(MISCHER.x, w.boden(MISCHER.x, MISCHER.y), MISCHER.y); mischer.rotation.y = -.7; add_child(mischer)

func _boote() -> void:
	var k := Bau.new(); k.ball(Vector3(0, .25, 0), Vector3(1.25, .75, 2.2), Color("ff7a5c"), 20); k.box(Vector3(0, .82, 0), Vector3(1.7, .12, 3.2), Color("f3d69c"), .05); k.box(Vector3(0, 1.4, -.3), Vector3(1.1, 1.1, 1.2), Color("fdf6ea"), .35, 3); k.ball(Vector3(0, 1.5, .28), Vector3(.35, .28, .1), Color("7fd0dc"), 12); k.cyl(Vector3(0, 1.8, -.6), .2, .8, Color("2fa9a0"), 12); k.ball(Vector3(0, 1.0, 1.9), Vector3.ONE * .14, Bau.lampe("ffe27a"), 8)
	for i in 5: for s in [-1.0, 1.0]: k.lathe(Vector3(s * (1.2 - absf(i - 2) * .12), .5, -1.2 + i * .6), [[.1, -.06], [.2, 0], [.1, .06]], Color("2b2640"), 9, Basis(Vector3.BACK, PI / 2))
	boot.add_child(_n(k, mat)); boot.position = Vector3(16, Welt.WASSER - .15, 60); boot.visible = false; add_child(boot)
	var b := _n(k, mat); b.scale = Vector3.ONE * .6; b.position = Vector3(20.6, Welt.WASSER - .1, -9.6); b.rotation.y = 1.0; add_child(b)
func _fern(r: RandomNumberGenerator) -> void:
	var k := Bau.new()
	for i in 9:
		var a := TAU * i / 9 + r.randf() * .4; var d := r.randf_range(75, 105); var p := Vector3(cos(a) * d, 3.5, sin(a) * d); var s := r.randf_range(6, 13); k.ball(p, Vector3(s * 1.5, s * .7, s), Color("b79ac0").lerp(Color("8fb5b0"), r.randf()), 14); k.ball(p + Vector3(s, -1, s * .4), Vector3(s, s * .4, s * .8), Color("a893bf"), 12)
		# Halb fertige Riesenbauten der Baufirma
		if i % 3 == 0: k.lathe(p + Vector3(0, s * .5, 0), [[s * .45, 0], [s * .42, s * .5], [s * .3, s * .85]], Color("d9cfd6"), 14); k.box(p + Vector3(s * .3, s * 1.1, 0), Vector3(.5, s * 1.6, .5), Color("e8a860"), .1); k.box(p + Vector3(s * .7, s * 1.85, 0), Vector3(s * 1.5, .4, .4), Color("e8a860"), .1)
		elif i % 3 == 1: for j in 9: var q := PI * j / 8; if j != 5: k.ball(p + Vector3(cos(q) * s * .8, s * .3 + sin(q) * s, 0), Vector3.ONE * s * .2, Color("d9cfd6"), 8)
	add_child(_n(k, mat, false))

func schritt(dt: float, du: Vector3, nacht: float) -> void:
	# Je Bild nur ein paar Pflanzen prüfen: ohne Boden plumpsen sie herunter
	for j in 3:
		_z = (_z + 1) % (pflanzen.size() + zutaten.size()); var e: Dictionary = pflanzen[_z] if _z < pflanzen.size() else zutaten[_z - pflanzen.size()]
		if w.abstand(e.p + Vector3(0, .02, 0)) > .12:
			var h: Variant = w.strahl(e.p, Vector3.DOWN, 20.0)
			if h != null: e.p = h
		elif w.abstand(e.p + Vector3(0, .5, 0)) < -.1: e.p.y += .4
	for e: Dictionary in pflanzen: e.n.position = e.n.position.lerp(e.p, minf(1, dt * 5))
	for e: Dictionary in zutaten:
		if e.weg > 0: e.weg -= dt; e.n.visible = e.weg <= 0; e.n.scale = Vector3.ZERO
		else: e.n.position = e.n.position.lerp(e.p, minf(1, dt * 6)); e.n.scale = e.n.scale.lerp(Vector3.ONE * (1 + sin(Time.get_ticks_msec() * .003 + e.p.x) * .05), minf(1, dt * 3))
	for v: Dictionary in voegel:
		v.t -= dt; var o: Node3D = v.n; var nah := o.position.distance_to(du) < 2.2
		if v.t < 0 or (nah and v.h <= 0): v.t = randf_range(.6, 3.0); var a := randf() * TAU if not nah else atan2(o.position.x - du.x, o.position.z - du.z) + randf_range(-.6, .6); v.z = Vector3(sin(a), 0, cos(a)) * randf_range(.4, 1.0) * (2.4 if nah else 1.0); v.h = .35 if not nah else .6; v.g = v.h; o.rotation.y = a
		if v.h > 0:
			v.h -= dt; var n: Vector3 = o.position + v.z * dt * 2.2; var h: float = w.boden(n.x, n.z, minf(24, o.position.y + 3))
			if h > 5.3: o.position = Vector3(n.x, h + sin(clampf(v.h / v.g, 0, 1) * PI) * v.g * 1.4, n.z)
		else: o.position.y = w.boden(o.position.x, o.position.z, minf(24, o.position.y + 1.5))
	boot.position.y = Welt.WASSER - .15 + sin(Time.get_ticks_msec() * .0012) * .1; boot.rotation.z = sin(Time.get_ticks_msec() * .0009) * .05
func maehe(p: Vector3, r: float) -> void:
	for i in halm_p.size(): if halm_p[i].distance_squared_to(p) < r * r: halm_p[i].y = -50; halme.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), Vector3(0, -50, 0)))
