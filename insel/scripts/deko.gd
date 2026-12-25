class_name Deko
extends Node3D
## Pflanzen und Zutaten (als Sammelnetze je Insel), Fahrzeuge, Lava, Tiere, Möbel, ferne Inseln
var w: Welt
var mat := ShaderMaterial.new()
var pmat := ShaderMaterial.new()
var lava_mat := ShaderMaterial.new()
var dinge: Array = []             # {art, p, a (Ort jetzt), d, s, g, i, weg, zug, roh}
var gruppen := {}                 # "Insel/Netz" -> {mm, n, t}
var halme: Array[MultiMeshInstance3D] = []
var halm_p: Array[PackedVector3Array] = []
var mischer := Fahrzeug.new()
var kahn := Fahrzeug.new()
var trommel := MeshInstance3D.new()
var antenne := MeshInstance3D.new()
var schluessel := MeshInstance3D.new()
var boot := Node3D.new()
var bogen := MeshInstance3D.new()
var voegel: Array = []
var schafe: Array = []
var fische: Array = []
var moebel: Array = []            # {n, art, m, p}
var lava: Array[Vector3] = []     # Weg des Lavastroms
var lava_kalt := 0.0
var leck := Vector3.ZERO
var _z := 0
static var netz := {}
const ZFARBE := {"pilz": "7ef0c8", "saft": "ff5f8f", "glut": "ff7a2a", "honig": "ffb52e", "watte": "fdf6ff"}
const MISCHER := Vector2(1.5, 9.5)
const SCHLUESSEL := Vector2(4.4, 11.2)      # verbuddelt neben dem Mischer
var blasen: Array = []            # schwebende Beerenblasen zum Platzfahren {n, p, weg}
var geplatzt := 0
var regen := 0.0
const INSELN := [Vector2(0, 0), Vector2(-33, -27), Vector2(32, 28), Vector2(35, -33), Vector2(20, -16)]

func _n(k: Bau, m: Material, schatten := true) -> MeshInstance3D: var o := MeshInstance3D.new(); o.mesh = k.mesh(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return o
func insel(p: Vector3) -> int:
	var b := 0; var bd := 1e9
	for i in INSELN.size(): var d := Vector2(p.x, p.z).distance_to(INSELN[i]) - (8.0 if i == 0 else 0.0); if d < bd: bd = d; b = i
	return b

func bau(welt: Welt) -> void:
	w = welt; mat.shader = load("res://shaders/ding.gdshader"); pmat.shader = mat.shader; pmat.set_shader_parameter("wind", 1.0); lava_mat.shader = load("res://shaders/lava.gdshader"); var r := RandomNumberGenerator.new(); r.seed = 8
	_pflanzennetze()
	_streue(r, "baum", ["b0", "b1", "b2"], 30, Vector2(2, -1), 21, [Welt.GRAS], 2.4); _streue(r, "baum", ["b3", "b4"], 20, INSELN[2], 16, [Welt.MOOR], 2.6); _streue(r, "baum", ["b2", "b5"], 7, INSELN[3], 7, [Welt.ZUCKER], 2.2); _streue(r, "baum", ["b6"], 13, INSELN[1], 15, [Welt.ASCHE], 2.6)
	_streue(r, "pilz", ["pilz"], 10, Vector2(1, -1), 18, [], 2.2); _streue(r, "saft", ["saft"], 11, Vector2(1, -1), 18, [], 2.2); _streue(r, "pilz", ["pilz"], 8, INSELN[2], 15, [], 2.2); _streue(r, "honig", ["honig"], 13, INSELN[2], 15, [], 2.0); _streue(r, "glut", ["glut"], 14, INSELN[1], 14, [], 2.0); _streue(r, "saft", ["saft"], 4, INSELN[3], 7, [Welt.ZUCKER], 2.0)
	for e: Array in [["saft", 6.2, 7.0], ["pilz", -2.6, 5.4], ["pilz", -3.6, 6.4], ["glut", -9.5, -1.5], ["glut", 12.5, 5.5], ["honig", -12.0, 3.0], ["honig", 9.0, -9.5]]: _ding(e[0], e[0], Vector3(e[1], w.boden(e[1], e[2]), e[2]), r.randf() * 6, 1.0)
	for p: Vector3 in [Vector3(-7, 8, -8), Vector3(-8.6, 8, -7), Vector3(-6, 8, -9.6), Vector3(-5.4, 8, -7.2), Vector3(-9, 8, -9)]: var h: Variant = w.strahl(p, Vector3.DOWN, 5.0); if h != null: _ding("glut", "glut", h, r.randf() * 6, 1.0)
	_fertig(); _gras(r); _mischer(); _boote(); _fern(r); _lava(); _tiere(r)
	var k := Bau.new(); k.cyl(Vector3.ZERO, .05, 1.7, Color("e8e2d8"), 8); k.lathe(Vector3(0, 1.3, .1), [[0, 0], [.35, .06], [.55, .2]], Color("ff7a5c"), 16, Basis(Vector3.RIGHT, 1.0)); k.ball(Vector3(0, 1.75, 0), Vector3.ONE * .1, Bau.lampe("ff5f5f"), 8); k.cyl(Vector3.ZERO, .3, .15, Color("6b6478"), 12)
	antenne.mesh = k.mesh(); antenne.material_override = mat; antenne.position = Vector3(-15.5, w.boden(-15.5, 11.4), 11.4); add_child(antenne)
	k = Bau.new(); var g := Bau.lampe("ffd34d"); k.lathe(Vector3(0, .38, 0), [[.1, -.05], [.2, -.05], [.24, 0], [.2, .05], [.1, .05]], g, 18, Basis(Vector3.RIGHT, PI / 2)); k.cyl(Vector3(0, -.3, 0), .05, .5, g, 9); k.box(Vector3(.12, -.22, 0), Vector3(.2, .08, .07), g, .02); k.box(Vector3(.1, -.06, 0), Vector3(.15, .08, .07), g, .02)
	schluessel.mesh = k.mesh(); schluessel.material_override = mat; schluessel.visible = false; schluessel.position = Vector3(SCHLUESSEL.x, w.boden(SCHLUESSEL.x, SCHLUESSEL.y) - .75, SCHLUESSEL.y); add_child(schluessel); _blasen()
	# Regenbogen über dem Archipel
	var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var F := [Color("ff6a6a"), Color("ffb04d"), Color("ffe36b"), Color("7fd87a"), Color("6bb8f5"), Color("a98af0")]
	for j in 6: for i in 41: var a := PI * i / 40; for s in 2: var R := 27.0 - (j + s) * .8; v.append(Vector3(cos(a) * R, sin(a) * R, 0)); c.append(Color(F[j], .62 * smoothstep(0, .25, sin(a) + .08)))
	for j in 6: for i in 40: var o := j * 82 + i * 2; ix.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_COLOR] = c; A[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.vertex_color_use_as_albedo = true; bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bogen.mesh = am; bogen.material_override = bm; bogen.position = Vector3(17, 5, -20); bogen.rotation.y = .72; bogen.visible = false; bogen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bogen)

# ---------- Beerenblasen ----------
func _blasen() -> void:
	var k := Bau.new(); k.ball(Vector3.ZERO, Vector3.ONE * .95, Color("ff7fa8"), 16); k.ball(Vector3(-.34, .42, .62), Vector3(.22, .16, .1), Color("fff0f5"), 8, Basis(Vector3.RIGHT, -.5)); for i in 6: k.ball(Vector3(cos(i * 1.05) * .9, sin(i * 2.1) * .3, sin(i * 1.05) * .9), Vector3.ONE * .2, Color("ff5f8f"), 7)
	var m := k.mesh(); var P: Array[Vector3] = []
	for i in 240:      # gut verteilt, nur auf flachem Boden
		if P.size() >= 7: break
		var a := i * 2.4 + .9; var d := 8.0 + fmod(i * 1.7, 7.5); var q := Vector2(2 + cos(a) * d, 1 + sin(a) * d); var y := w.boden(q.x, q.y)
		if y < 5.5 or y > 8.2 or w.normale(Vector3(q.x, y, q.y)).y < .88 or q.distance_to(MISCHER) < 5 or P.any(func(o: Vector3) -> bool: return Vector2(o.x, o.z).distance_to(q) < 6.5): continue
		P.append(Vector3(q.x, y + 1.35, q.y))
	for p in P: var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mat; o.position = p; o.visible = false; o.visibility_range_end = 80; add_child(o); blasen.append({"n": o, "p": p, "weg": 0.0})
## Liefert die Orte der Blasen, die gerade geplatzt sind
func blasen_schritt(dt: float, t: float, an: bool, wo: Vector3, weit: float) -> Array[Vector3]:
	var L: Array[Vector3] = []
	for i in blasen.size():
		var b: Dictionary = blasen[i]; var n: MeshInstance3D = b.n
		if b.weg > 0: b.weg -= dt
		n.visible = an and b.weg <= 0
		if not n.visible: continue
		n.position = b.p + Vector3(0, sin(t * 1.6 + i) * .18, 0); n.scale = Vector3(1 + sin(t * 3 + i) * .04, 1 - sin(t * 3 + i) * .04, 1); n.rotation.y = t * .4
		if n.position.distance_to(wo) < weit: b.weg = 40.0; geplatzt += 1; n.visible = false; L.append(n.position)
	return L

# ---------- Pflanzen ----------
func _pflanzennetze() -> void:
	if netz.has("b0"): return
	var F := [["ff9a76", "ffb38f", "8a4f5e"], ["5fb58a", "86cf9c", "7a5148"], ["e77fa3", "f5a3bb", "6d4660"], ["4a9a90", "6fc0a8", "5a4a58"], ["8f7fd0", "b0a2e6", "4f4466"], ["fdf0f6", "ffd3e2", "a87f92"]]
	for j in 6:
		var f: Array = F[j]; var k := Bau.new(); k.lathe(Vector3(0, -.4, 0), [[.24, 0], [.15, .7], [.12, 2.6]], Color(f[2]), 6)
		k.ball(Vector3(0, 2.9, 0), Vector3(1.05, .95, 1.05), Color(f[0]), 12); k.ball(Vector3(.75, 2.35, .3), Vector3.ONE * .55, Color(f[1]), 9); k.ball(Vector3(-.7, 2.45, -.35), Vector3.ONE * .5, Color(f[1]), 9); k.ball(Vector3(-.1, 3.7, .2), Vector3.ONE * .5, Color(f[1]), 9)
		for i in 5: k.ball(Vector3(cos(i * 1.9) * 1.0, 2.9 + sin(i * 2.3) * .4, sin(i * 1.9) * 1.0), Vector3.ONE * .11, Color("fff0c9"), 5)
		netz["b%d" % j] = k.mesh()
	var k := Bau.new(); k.lathe(Vector3(0, -.4, 0), [[.3, 0], [.2, .8], [.12, 2.2], [0, 2.9]], Color("4a3a52"), 7)
	for i in 4: var a := i * 1.7; k.lathe(Vector3(0, .9 + i * .4, 0), [[.1, 0], [.05, .7], [0, .95]], Color("4a3a52"), 5, Basis(Vector3(sin(a), 0, -cos(a)), .95)); k.ball(Vector3(0, .9 + i * .4, 0) + Basis(Vector3(sin(a), 0, -cos(a)), .95) * Vector3(0, .95, 0), Vector3.ONE * .13, Bau.lampe("ff8a4a"), 6)
	netz.b6 = k.mesh(); k = Bau.new()
	for e in [[0, 0, 1.0], [.28, .1, .65], [-.2, .22, .5]]: var s: float = e[2]; k.lathe(Vector3(e[0], 0, e[1]), [[.07 * s, 0], [.06 * s, .5 * s]], Color("f4ecdf"), 6); k.lathe(Vector3(e[0], .4 * s, e[1]), [[.1 * s, 0], [.3 * s, .02], [.27 * s, .16 * s], [.13 * s, .27 * s], [0, .3 * s]], Bau.lampe(ZFARBE.pilz), 10)
	netz.pilz = k.mesh(); k = Bau.new(); k.ball(Vector3(0, .1, 0), Vector3(.28, .14, .28), Color("4f9c6b"), 8)
	for e in [[0, .34, 0, .24], [.22, .24, .1, .16], [-.18, .26, .12, .17], [.02, .24, -.2, .15]]: k.ball(Vector3(e[0], e[1], e[2]), Vector3.ONE * e[3], Color(ZFARBE.saft), 10); k.ball(Vector3(e[0] - .07, e[1] + e[3] * .6, e[2] + .08), Vector3.ONE * e[3] * .2, Color("ffe3ec"), 5)
	netz.saft = k.mesh(); k = Bau.new()
	for e in [[0, 0, .0, .55], [.2, .08, .5, .36], [-.18, .05, -.45, .4]]: k.lathe(Vector3(e[0], -.05, e[1]), [[.13, 0], [.16, e[3] * .5], [.08, e[3] * .9], [0, e[3]]], Bau.lampe(ZFARBE.glut), 7, Basis(Vector3.BACK, -e[2]))
	netz.glut = k.mesh(); k = Bau.new(); k.lathe(Vector3(0, -.05, 0), [[.08, 0], [.06, .35]], Color("8a5a4a"), 6)
	k.ball(Vector3(0, .55, 0), Vector3(.27, .32, .27), Color("f2a02e"), 11); for i in 9: var a := i * 2.4; var y := -.2 + i * .05; k.ball(Vector3(cos(a) * .25 * cos(y * 3), .55 + y, sin(a) * .25 * cos(y * 3)), Vector3.ONE * .065, Bau.lampe("ffd97a"), 6)
	netz.honig = k.mesh(); k = Bau.new()
	# Halme aus je zwei Dreiecken statt runder Kugeln: spart neun Zehntel
	for i in 6: var a := i * 1.05 + (i % 2) * .4; var d := Vector3(cos(a), 0, sin(a)); var q := Vector3(-d.z, 0, d.x) * .035; var o := d * .05; var h := .2 + (i % 3) * .06; var b := k.v.size(); var u := Vector3(0, 1, 0); var c := Color.WHITE.darkened(.12 * (i % 3)); c.a = .7; k._add(o - q, u, c.darkened(.25)); k._add(o + q, u, c.darkened(.25)); k._add(o + d * .05 + q * .7 + Vector3(0, h * .6, 0), u, c); k._add(o + d * .05 - q * .7 + Vector3(0, h * .6, 0), u, c); k._add(o + d * .13 + Vector3(0, h, 0), u, c); k.ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3, b + 3, b + 2, b + 4])
	netz.halm = k.mesh()
func _streue(r: RandomNumberGenerator, art: String, netze: Array, n: int, mitte: Vector2, rad: float, auf: Array, ab: float) -> void:
	var i := 0; var v := 0
	while i < n and v < n * 40:
		v += 1; var a := r.randf() * TAU; var d := sqrt(r.randf()) * rad; var x := mitte.x + cos(a) * d; var z := mitte.y + sin(a) * d; var y := w.boden(x, z); var p := Vector3(x, y, z)
		if y < 5.8 or w.normale(p).y < (.85 if art == "baum" else .75) or (auf.size() and not w.stoff(p - Vector3(0, .1, 0)) in auf): continue
		if Vector2(x - 1.5, z - 9.5).length() < 5.5 or Vector2(x - 5, z - 3).length() < 4.5 or (art != "baum" and mitte.length() < 3 and y > 11) or leck_nah(p): continue
		if dinge.any(func(q: Dictionary) -> bool: return q.p.distance_to(p) < ab): continue
		_ding(art, netze[i % netze.size()], p, r.randf() * TAU, r.randf_range(.65, 1.15) if art == "baum" else 1.0); i += 1
func leck_nah(p: Vector3) -> bool: var d := Vector2(p.x + 33, p.z + 27); return d.length() > 4 and d.normalized().dot(Vector2(.74, .67)) > .97 and d.length() < 22
func _ding(art: String, nn: String, p: Vector3, d: float, s: float) -> void:
	var g := "%d/%s" % [insel(p), nn]; if not gruppen.has(g): gruppen[g] = {"n": nn, "t": []}
	dinge.append({"art": art, "p": p, "a": p, "d": d, "s": s, "g": g, "i": gruppen[g].t.size(), "weg": 0.0, "zug": 0.0, "k": 1.0, "wach": false}); gruppen[g].t.append(p)
func _fertig() -> void:
	for g: String in gruppen:
		var e: Dictionary = gruppen[g]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = netz[e.n]; mm.instance_count = e.t.size(); e.mm = mm; var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = pmat; add_child(o); if not e.n.begins_with("b"): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e: Dictionary in dinge: setze(e)
func setze(e: Dictionary, wackel := 0.0) -> void: gruppen[e.g].mm.set_instance_transform(e.i, Transform3D(Basis(Vector3.UP, e.d) * Basis(Vector3.BACK, wackel) * Basis.from_scale(Vector3.ONE * maxf(.001, e.s * e.k)), e.a))
func _gras(r: RandomNumberGenerator) -> void:
	for e: Array in [[Vector2(2, -1), 22.0, 900, Welt.GRAS, "7dbb63"], [INSELN[2], 17.0, 650, Welt.MOOR, "4fae98"], [INSELN[3], 8.0, 220, Welt.ZUCKER, "f59ec2"]]:
		var ts: Array = []; var ps := PackedVector3Array()
		for i in e[2]: var a := r.randf() * TAU; var d := sqrt(r.randf()) * float(e[1]); var x: float = e[0].x + cos(a) * d; var z: float = e[0].y + sin(a) * d; var y := w.boden(x, z); var p := Vector3(x, y, z); if y > 5.9 and w.stoff(p - Vector3(0, .1, 0)) == e[3] and w.normale(p).y > .8: ts.append(Transform3D(Basis(Vector3.UP, r.randf() * 6).scaled(Vector3.ONE * r.randf_range(.8, 1.7)), p)); ps.append(p)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = netz.halm; mm.instance_count = ts.size(); for i in ts.size(): mm.set_instance_transform(i, ts[i])
		var m := pmat.duplicate() as ShaderMaterial; m.set_shader_parameter("farbe", Color(e[4])); m.set_shader_parameter("wind", 5.0); var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = 60; add_child(o); halme.append(o); halm_p.append(ps)
func maehe(p: Vector3, r: float) -> void:
	for j in halme.size():
		var q := halm_p[j]; var r2 := r * r; var neu := false
		for i in q.size(): if q[i].distance_squared_to(p) < r2: q[i].y = -50; neu = true; halme[j].multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), Vector3(0, -50, 0)))
		if neu: halm_p[j] = q

# ---------- Fahrzeuge ----------
func _mischer() -> void:
	var k := Bau.new(); var g := Color("ffb52e"); var t := Color("2b2640"); var W := Color("fdf6ea")
	k.box(Vector3(0, .75, 0), Vector3(1.9, .3, 4.6), t, .12, 2); k.box(Vector3(0, 1.45, 1.75), Vector3(1.8, 1.5, 1.2), g, .42, 3); k.box(Vector3(0, 1.7, 2.12), Vector3(1.4, .7, .6), Color("9fdce4"), .25, 3); k.box(Vector3(0, .95, 2.38), Vector3(1.5, .25, .16), W, .07, 2)
	for s in [-.6, .6]: k.ball(Vector3(s, 1.1, 2.36), Vector3(.15, .15, .08), Bau.lampe("fff0b8"), 9)
	k.box(Vector3(0, 1.25, -1.9), Vector3(1.2, .9, .2), g, .08, 2); k.lathe(Vector3(0, 2.75, -2.15), [[.22, 0], [.5, .4], [.55, .45]], g, 14)
	for s in [-.85, .85]: k.cyl(Vector3(s, 2.05, 1.25), .035, .45, W, 6); k.cyl(Vector3(s, 2.05, 2.1), .035, .45, W, 6)      # Geländer am Hochsitz
	k.box(Vector3(0, 2.5, 2.1), Vector3(1.75, .07, .07), W, .03); k.lathe(Vector3(0, 2.42, 2.0), [[.2, -.03], [.25, 0], [.2, .03]], t, 16, Basis(Vector3.RIGHT, .9)); mischer.add_child(_n(k, mat))
	k = Bau.new(); for s in [-1.0, 1.0]: k.lathe(Vector3(s * 1.0 - .17, 0, 0), [[0, 0], [.4, 0], [.5, .08], [.5, .26], [.4, .34], [0, .34]], t, 14, Basis(Vector3.BACK, -PI / 2)); k.lathe(Vector3(s * 1.0 - .2, 0, 0), [[0, 0], [.2, 0], [.2, .4], [0, .4]], W, 6, Basis(Vector3.BACK, -PI / 2))
	var rm := k.mesh(); for z in [-1.5, -.2, 1.6]: var o := MeshInstance3D.new(); o.mesh = rm; o.material_override = mat; o.position = Vector3(0, .5, z); mischer.add_child(o); mischer.achsen.append(o)
	k = Bau.new(); k.lathe(Vector3(0, -1.5, 0), [[0, 0], [.45, .03], [.95, .7], [1.05, 1.4], [.85, 2.2], [.45, 2.9], [.42, 3.1], [0, 3.05]], Color("ff7a5c"), 20)
	for i in 24: var a := i * .66; var y := -1.0 + i * .09; var rr := 1.04 - pow(maxf(0, y + .1) / 1.7, 2.0) * .55 - pow(maxf(0, -y - .4), 2.0) * .3; k.ball(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(.14, .08, .14), W, 8)
	trommel.mesh = k.mesh(); trommel.material_override = mat; trommel.position = Vector3(0, 2.0, -.55); trommel.rotation.x = -1.05; mischer.add_child(trommel)
	mischer.w = w; mischer.position = Vector3(MISCHER.x, w.boden(MISCHER.x, MISCHER.y), MISCHER.y); mischer.gier = -.7; mischer.rotation.y = -.7; add_child(mischer)
func _boote() -> void:
	var k := Bau.new(); k.ball(Vector3(0, .25, 0), Vector3(1.25, .75, 2.2), Color("ff7a5c"), 18); k.box(Vector3(0, .82, 0), Vector3(1.7, .12, 3.2), Color("f3d69c"), .05); k.box(Vector3(0, 1.4, -.3), Vector3(1.1, 1.1, 1.2), Color("fdf6ea"), .35, 3); k.ball(Vector3(0, 1.5, .28), Vector3(.35, .28, .1), Color("7fd0dc"), 12); k.cyl(Vector3(0, 1.8, -.6), .2, .8, Color("2fa9a0"), 12); k.ball(Vector3(0, 1.0, 1.9), Vector3.ONE * .14, Bau.lampe("ffe27a"), 8)
	for i in 5: for s in [-1.0, 1.0]: k.lathe(Vector3(s * (1.2 - absf(i - 2) * .12), .5, -1.2 + i * .6), [[.1, -.06], [.2, 0], [.1, .06]], Color("2b2640"), 9, Basis(Vector3.BACK, PI / 2))
	boot.add_child(_n(k, mat)); boot.position = Vector3(16, Welt.WASSER - .15, 60); boot.visible = false; add_child(boot)
	k = Bau.new(); k.ball(Vector3(0, .12, 0), Vector3(1.05, .5, 2.0), Color("2fa9a0"), 18); k.ball(Vector3(0, .36, 0), Vector3(.86, .34, 1.72), Color("f3d69c"), 16); k.box(Vector3(0, .62, -1.2), Vector3(1.3, .1, .45), Color("b5805a"), .05); k.box(Vector3(0, .6, .5), Vector3(1.3, .1, .35), Color("b5805a"), .05); k.ball(Vector3(0, .7, 1.75), Vector3.ONE * .13, Bau.lampe("ffe27a"), 8); k.box(Vector3(0, .55, -2.0), Vector3(.4, .5, .4), Color("ff7a5c"), .12, 2); k.lathe(Vector3(0, .95, -.55), [[.18, -.025], [.22, 0], [.18, .025]], Color("2b2640"), 14, Basis(Vector3.RIGHT, -.7)); k.cyl(Vector3(0, .5, -.4), .04, .5, Color("2b2640"), 6)
	kahn.add_child(_n(k, mat)); kahn.art = "kahn"; kahn.w = w; kahn.position = Vector3(14.6, Welt.WASSER - .1, -18.6); kahn.gier = -2.2; add_child(kahn)
func _fern(r: RandomNumberGenerator) -> void:
	var k := Bau.new()
	for i in 9:
		var a := TAU * i / 9 + r.randf() * .4; var d := r.randf_range(125, 165); var p := Vector3(cos(a) * d, 3.5, sin(a) * d); var s := r.randf_range(9, 20); k.ball(p, Vector3(s * 1.5, s * .7, s), Color("b79ac0").lerp(Color("8fb5b0"), r.randf()), 14); k.ball(p + Vector3(s, -1, s * .4), Vector3(s, s * .4, s * .8), Color("a893bf"), 12)
		# Halb fertige Riesenbauten der Baufirma
		if i % 3 == 0: k.lathe(p + Vector3(0, s * .5, 0), [[s * .45, 0], [s * .42, s * .5], [s * .3, s * .85]], Color("d9cfd6"), 14); k.box(p + Vector3(s * .3, s * 1.1, 0), Vector3(.5, s * 1.6, .5), Color("e8a860"), .1); k.box(p + Vector3(s * .7, s * 1.85, 0), Vector3(s * 1.5, .4, .4), Color("e8a860"), .1)
		elif i % 3 == 1: for j in 9: var q := PI * j / 8; if j != 5: k.ball(p + Vector3(cos(q) * s * .8, s * .3 + sin(q) * s, 0), Vector3.ONE * s * .2, Color("d9cfd6"), 8)
	add_child(_n(k, mat, false))


# ---------- Lava ----------
func _lava() -> void:
	var R := Vector3(.74, 0, .67); leck = Vector3(-33, 9.6, -27) + R * 6.9; var h0: Variant = w.strahl(leck + Vector3(0, .5, 0), Vector3.DOWN, 6.0); if h0 != null: leck.y = h0.y + .5
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var q := Vector3(-R.z, 0, R.x); lava.append(leck)
	for i in 40:
		var p := leck + R * (i * .5 - .9); var h: Variant = w.strahl(Vector3(p.x, (lava[-1].y if i > 2 else leck.y) + 1.2, p.z), Vector3.DOWN, 8.0); var y: float = h.y if h != null else 4.0
		if y < 4.6: y = 4.6
		p += q * sin(i * .5) * .5; lava.append(Vector3(p.x, y, p.z)); var b := .75 + sin(i * 1.3) * .14 + i * .012
		for s: float in [-1.0, 0.0, 1.0]: var x := p + q * s * b; var hh: Variant = w.strahl(Vector3(x.x, y + 1.5, x.z), Vector3.DOWN, 4.0); v.append(Vector3(x.x, maxf(hh.y if hh != null else y, y - .3) + (.16 if s == 0 else .02), x.z)); u.append(Vector2(s * .5, i * .5))
		if i: var o := i * 3; for j in 2: ix.append_array([o + j - 3, o + j, o + j - 2, o + j - 2, o + j, o + j + 1])
		if y <= 4.6: break
	lava.remove_at(0); var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_TEX_UV] = u; A[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); var n := MeshInstance3D.new(); n.mesh = m; n.material_override = lava_mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	var pm := PlaneMesh.new(); pm.size = Vector2(6.6, 6.6); var s := MeshInstance3D.new(); s.mesh = pm; var sm := ShaderMaterial.new(); sm.shader = lava_mat.shader; s.material_override = sm; s.position = Vector3(-33, 11.4, -27); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s)
func heiss(p: Vector3) -> bool:
	if p.x > -15 or p.z > -10: return false
	if Vector2(p.x + 33, p.z + 27).length() < 3.2 and p.y < 11.6: return true
	if lava_kalt > .5: return false
	for q in lava: if Vector2(q.x - p.x, q.z - p.z).length() < .8 and absf(p.y - q.y) < .6: return true
	return false

# ---------- Tiere ----------
func _tiere(r: RandomNumberGenerator) -> void:
	var k := Bau.new(); var wm := Color("fdf6ea"); k.ball(Vector3(0, .17, 0), Vector3(.17, .16, .2), wm, 10); k.ball(Vector3(0, .32, .1), Vector3.ONE * .1, wm, 9); k.ball(Vector3(0, .31, .21), Vector3(.03, .025, .06), Color("ff9a3a"), 6); k.ball(Vector3(0, .2, -.2), Vector3(.08, .03, .1), Color("5f7f9a"), 7)
	for s in [-.05, .05]: k.ball(Vector3(s, .35, .18), Vector3.ONE * .018, Color("2b2640"), 5)
	var vm := k.mesh(); for i in 7: var o := MeshInstance3D.new(); o.mesh = vm; o.material_override = mat; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.position = Vector3(r.randf_range(-10, 10), 9, r.randf_range(6, 14)); o.visibility_range_end = 45; add_child(o); voegel.append({"n": o, "z": Vector3.ZERO, "t": randf() * 3, "h": 0.0, "g": 1.0})
	# Wolkenschafe: Körper und Wolle getrennt, die Wolle lässt sich absaugen
	k = Bau.new(); var t := Color("4a3f5e"); k.ball(Vector3(0, .5, 0), Vector3(.3, .27, .4), Color("f6cdb8"), 10); k.ball(Vector3(0, .66, .46), Vector3(.17, .19, .2), t, 10); for s in [-1.0, 1.0]: k.ball(Vector3(s * .2, .72, .4), Vector3(.1, .045, .06), t, 6); k.ball(Vector3(s * .08, .74, .62), Vector3(.045, .055, .03), wm, 6); k.ball(Vector3(s * .08, .74, .645), Vector3(.02, .03, .015), Color("2b2640"), 5); for z in [-.2, .2]: k.cyl(Vector3(s * .15, 0, z), .05, .35, t, 6)
	var km := k.mesh(); k = Bau.new(); for i in 13: var a := i * 2.4; var y := -.6 + i * .11; k.ball(Vector3(cos(a) * .34 * cos(y), .62 + y * .33, sin(a) * .42 * cos(y) - .03), Vector3.ONE * .23, Color("fffaff") if i % 3 else Color("efe6fb"), 9)
	k.ball(Vector3(0, .93, .38), Vector3(.17, .11, .13), Color("fffaff"), 7); var wo := k.mesh()
	for q: Vector2 in [Vector2(-3, 0), Vector2(8, 1), Vector2(28, 22), Vector2(36, 27), Vector2(26, 33), Vector2(33, -30), Vector2(37, -35)]:
		var o := Node3D.new(); for m: ArrayMesh in [km, wo]: var x := MeshInstance3D.new(); x.mesh = m; x.material_override = mat; x.visibility_range_end = 55; o.add_child(x)
		o.position = Vector3(q.x, w.boden(q.x, q.y), q.y); add_child(o); schafe.append({"n": o, "wolle": 1.0, "zug": 0.0, "t": randf() * 4, "h": 0.0, "z": Vector3.ZERO, "heim": q})
	k = Bau.new(); k.ball(Vector3.ZERO, Vector3(.1, .16, .34), Color("ff9a5c"), 9); k.ball(Vector3(0, 0, -.38), Vector3(.03, .17, .12), Color("ffc53d"), 6); var fm := k.mesh()
	for i in 4: var o := MeshInstance3D.new(); o.mesh = fm; o.material_override = mat; o.visible = false; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); fische.append({"n": o, "t": randf() * 6 + i, "p": Vector3.ZERO, "d": 0.0})

func schritt(dt: float, du: Vector3, nacht: float) -> void:
	# Je Bild nur ein paar Pflanzen prüfen: ohne Boden plumpsen sie herunter
	for j in 4:
		_z = (_z + 1) % dinge.size(); var e: Dictionary = dinge[_z]
		if e.p.distance_squared_to(du) > 1600: continue
		if w.abstand(e.p + Vector3(0, .02, 0)) > .12: 
			var h: Variant = w.strahl(e.p, Vector3.DOWN, 20.0)
			if h != null: e.p = h; e.wach = true
		elif w.abstand(e.p + Vector3(0, .5, 0)) < -.1: e.p.y += .4; e.wach = true
	for e: Dictionary in dinge:
		if e.weg > 0:
			e.weg -= dt * (1 + regen * 3)
			if e.weg <= 0: e.wach = true; e.a = e.p
		elif e.wach: e.a = e.a.lerp(e.p, minf(1, dt * 6)); e.k = lerpf(e.k, 1.0, minf(1, dt * 3)); setze(e); if e.a.distance_to(e.p) < .01 and e.k > .99: e.wach = false
	for v: Dictionary in voegel: _huepf(v, dt, du, 2.2, .35, 2.2)
	for s: Dictionary in schafe:
		if s.n.position.distance_squared_to(du) > 2500: continue
		s.zug = maxf(0, s.zug - dt * .6); if s.zug < .02 or s.h > 0: _huepf(s, dt, du, 1.6, .3, 1.5)      # hält still, solange es geschoren wird
		s.wolle = minf(1, s.wolle + dt / 50); var o: Node3D = s.n; o.get_child(1).scale = Vector3.ONE * clampf(s.wolle * 1.25 - .25, .001, 1); if Vector2(o.position.x, o.position.z).distance_to(s.heim) > 6: s.zur = true
	for f: Dictionary in fische:
		f.t -= dt
		if f.t < 0 and not f.n.visible:
			var a := randf() * TAU; var d := randf_range(7, 20); var p := Vector3(du.x + cos(a) * d, Welt.WASSER, du.z + sin(a) * d); f.t = 1.0
			if w.abstand(p - Vector3(0, .6, 0)) > .8: f.p = p; f.d = randf() * TAU; f.n.visible = true
		elif f.n.visible:
			var k: float = 1.0 - f.t; f.n.position = f.p + Vector3(sin(f.d), 0, cos(f.d)) * k * 2.4 + Vector3(0, sin(k * PI) * 1.4 - .2, 0); f.n.rotation = Vector3(lerpf(-1.1, 1.1, k), f.d, 0)
			if f.t < 0: f.n.visible = false; f.t = randf_range(3, 11)
	if boot.visible: boot.position.y = Welt.WASSER - .15 + sin(Time.get_ticks_msec() * .0012) * .1; boot.rotation.z = sin(Time.get_ticks_msec() * .0009) * .05
	if schluessel.visible: schluessel.rotation.y += dt * 2.5
	for m: Dictionary in moebel: if m.art == "tuer": var auf := 1.0 if Vector2(m.p.x - du.x, m.p.z - du.z).length() < 2.6 else 0.0; m.auf = move_toward(m.get("auf", 0.0), auf, dt * 3); m.n.rotation.y = m.d + m.auf * 1.7
func _huepf(v: Dictionary, dt: float, du: Vector3, angst: float, hoch: float, weit: float) -> void:
	v.t -= dt; var o: Node3D = v.n; var nah := o.position.distance_to(du) < angst
	if v.t < 0 or (nah and v.h <= 0):
		v.t = randf_range(.6, 3.4); var a := randf() * TAU if not nah else atan2(o.position.x - du.x, o.position.z - du.z) + randf_range(-.6, .6)
		if v.get("zur", false): a = atan2(v.heim.x - o.position.x, v.heim.y - o.position.z); v.zur = false
		v.z = Vector3(sin(a), 0, cos(a)) * randf_range(.4, 1.0) * (2.0 if nah else 1.0); v.h = hoch * (1.6 if nah else 1.0); v.g = v.h; o.rotation.y = a
	if v.h > 0:
		v.h -= dt; var n: Vector3 = o.position + v.z * dt * weit; var h: Variant = w.strahl(Vector3(n.x, o.position.y + 1.4, n.z), Vector3.DOWN, 8.0)
		if h != null and h.y > 5.3: o.position = Vector3(n.x, h.y + sin(clampf(v.h / v.g, 0, 1) * PI) * v.g * 1.4, n.z)
	else:
		var h: Variant = w.strahl(o.position + Vector3(0, .8, 0), Vector3.DOWN, 8.0)
		if h != null: o.position.y = h.y
