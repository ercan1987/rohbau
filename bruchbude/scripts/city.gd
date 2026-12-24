class_name City
extends Node3D
## Das Viertel auf seiner Bodenplatte. Kennt für jedes halbe Meter, ob man dort laufen und hindurchsehen kann
const W := 88
const H := 72
const OZ := -4.0                  # Nordkante der Platte
const C := .5
const CREAM := "f4e6cb"
const TEAL := "1c8c86"
const RED := "dc4a3a"
const MUST := "f0aa28"
const PLUM := "5b3a63"
const MINT := "9fd8bd"
const PINK := "f2a59b"
const SKY := "8cc7e0"
const WOOD := "c98f58"
const INK := "2a3140"
var walk := PackedByteArray()     # 1 = versperrt
var sight := PackedByteArray()    # 1 = undurchsichtig
var astar := AStarGrid2D.new()
var hunt := AStarGrid2D.new()     # für Wachen: gesetzte Wände sind teuer, aber zu durchbrechen
var k := Kit.new()                # alles, was fest steht
var shade := Image.create(W * 2, H * 2, false, Image.FORMAT_L8)
var panels: Array[Dictionary] = []
var lid: Node3D
var open := 0.0
var want_open := false
var signs: Array[Label3D] = []
var boat: Node3D

func cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / C), floori((p.z - OZ) / C))
func at(q: Vector2i) -> Vector3: return Vector3((q.x + .5) * C, 0, (q.y + .5) * C + OZ)
func inside(q: Vector2i) -> bool: return q.x >= 0 and q.y >= 0 and q.x < W and q.y < H
func blocked(p: Vector3) -> bool: var q := cell(p); return not inside(q) or walk[q.y * W + q.x] == 1
func opaque(p: Vector3) -> bool: var q := cell(p); return not inside(q) or sight[q.y * W + q.x] == 1

func fill(a: Vector2, b: Vector2, w: int, s: int) -> void:
	for y in range(floori((a.y - OZ) / C + .01), ceili((b.y - OZ) / C - .01)):
		for x in range(floori(a.x / C + .01), ceili(b.x / C - .01)):
			if x < 0 or y < 0 or x >= W or y >= H: continue
			walk[y * W + x] = w; sight[y * W + x] = s; astar.set_point_solid(Vector2i(x, y), w == 1); hunt.set_point_solid(Vector2i(x, y), w == 1); hunt.set_point_weight_scale(Vector2i(x, y), 1.0)
## Selbst gesetzte Wand eintragen
func bar(a: Vector2, b: Vector2) -> void:
	fill(a, b, 1, 1)
	for y in range(floori((a.y - OZ) / C + .01), ceili((b.y - OZ) / C - .01)):
		for x in range(floori(a.x / C + .01), ceili(b.x / C - .01)): if inside(Vector2i(x, y)): hunt.set_point_solid(Vector2i(x, y), false); hunt.set_point_weight_scale(Vector2i(x, y), 26.0)
## Hindernis eintragen, dazu ein weicher Schatten auf dem Boden
func solid(x0: float, z0: float, x1: float, z1: float, high := true) -> void:
	fill(Vector2(x0, z0), Vector2(x1, z1), 1, 1 if high else 0); dark(x0, z0, x1, z1)
func dark(x0: float, z0: float, x1: float, z1: float, l := 0.0) -> void:
	shade.fill_rect(Rect2i(Vector2i(roundi(x0 * 4), roundi((z0 - OZ) * 4)), Vector2i(maxi(1, roundi((x1 - x0) * 4)), maxi(1, roundi((z1 - z0) * 4)))), Color(l, l, l))

## Freie Sicht zwischen zwei Punkten am Boden
func sees(a: Vector3, b: Vector3) -> bool:
	var d := b - a; d.y = 0; var l := d.length(); var s := ceili(l / .2)
	for i in range(1, s): if opaque(a + d * i / s): return false
	return true
## Kann eine Figur geradeaus dorthin laufen?
func clear(a: Vector3, b: Vector3) -> bool:
	var d := b - a; d.y = 0; var l := d.length(); if l < .01: return true
	var s := ceili(l / .2); var o := Vector3(-d.z, 0, d.x) / l * .24
	for i in range(0, s + 1):
		var p := a + d * i / s
		if blocked(p + o) or blocked(p - o): return false
	return true
func free_near(q: Vector2i) -> Vector2i:
	if inside(q) and not astar.is_point_solid(q): return q
	for r in range(1, 9):
		var best := Vector2i(-1, -1); var bd := 1e9
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var e := q + Vector2i(x, y); var d := Vector2(x, y).length_squared()
				if maxi(absi(x), absi(y)) == r and inside(e) and not astar.is_point_solid(e) and d < bd: bd = d; best = e
		if best.x >= 0: return best
	return Vector2i(-1, -1)
## Weg mit geglätteten Ecken. Ist das Ziel versperrt, führt er so nah heran wie möglich
func path(a: Vector3, b: Vector3, ram := false) -> PackedVector3Array:
	var o := PackedVector3Array(); var qa := free_near(cell(a)); var qb := free_near(cell(b))
	if qa.x < 0 or qb.x < 0: return o
	var ids := (hunt if ram else astar).get_id_path(qa, qb, true); if ids.is_empty(): return o
	var pts := PackedVector3Array(); for q: Vector2i in ids: pts.append(at(q))
	if ids[-1] == cell(b) and not blocked(b): pts[-1] = Vector3(b.x, 0, b.z)
	var p := Vector3(a.x, 0, a.z); var i := 0
	while i < pts.size():
		var j := mini(pts.size() - 1, i + 24)
		while j > i and not clear(p, pts[j]): j -= 1
		o.append(pts[j]); p = pts[j]; i = j + 1
	return o

func _ready() -> void:
	walk.resize(W * H); sight.resize(W * H); shade.fill(Color.WHITE)
	astar.region = Rect2i(0, 0, W, H); astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; astar.update()
	hunt.region = astar.region; hunt.diagonal_mode = astar.diagonal_mode; hunt.update()
	_plate(); _houses(); _street(); _bank()
	add_child(k.node()); _shade_tex()

func _shade_tex() -> void:
	# Klein rechnen und wieder groß ziehen gibt einen billigen weichen Schatten
	var s := shade.duplicate() as Image; s.resize(W, H, Image.INTERPOLATE_BILINEAR); s.resize(W / 2, H / 2, Image.INTERPOLATE_BILINEAR); s.resize(W * 2, H * 2, Image.INTERPOLATE_CUBIC)
	var m := Kit.material(); m.set_shader_parameter("g_shade", ImageTexture.create_from_image(s)); m.set_shader_parameter("g_rect", Vector4(0, OZ, W * C, H * C))

func _plate() -> void:
	var stone := Kit.col("e3d3b5", .15); var w := W * C
	k.box(Vector3(w / 2, -.62, 13), Vector3(w + .8, 1.2, 34.6), Kit.col("cdb48c", .2), .25, 3)
	k.box(Vector3(w / 2, -.05, 12.8), Vector3(w, .1, 33.6), stone, .04)
	# Fahrbahn und Gehwegkanten
	k.box(Vector3(w / 2, 0.0, 24), Vector3(w, .03, 6), Kit.col("5f6a7a", .25), .01)
	for z: float in [20.9, 27.1]: k.box(Vector3(w / 2, .03, z), Vector3(w, .1, .22), Kit.col("f3ead6", .3), .04)
	for i in 11: k.box(Vector3(2.2 + i * 4, .02, 24), Vector3(1.7, .025, .16), Kit.col("f7edd6", .3), .01)
	for i in 7: k.box(Vector3(18.6, .02, 21.7 + i * .78), Vector3(2.6, .025, .42), Kit.col("f7edd6", .3), .01)
	# Platten auf dem Gehweg
	for i in 22: k.box(Vector3(1 + i * 2, .004, 19.7), Vector3(1.9, .02, 2.0), Kit.col("ecdcbd" if i % 2 else "e6d3b0", .15), .02)
	for i in 22: k.box(Vector3(1 + i * 2, .004, 28.4), Vector3(1.9, .02, 2.2), Kit.col("e6d3b0" if i % 2 else "ecdcbd", .15), .02)
	# Hinterhof und Gassen
	k.box(Vector3(22, .003, 3.4), Vector3(43, .02, 4.6), Kit.col("cfd0c4", .15), .02)
	k.box(Vector3(32, .006, 12), Vector3(3.9, .02, 13), Kit.col("c9c3b6", .15), .02); k.box(Vector3(12.5, .006, 12), Vector3(2.9, .02, 13), Kit.col("c9c3b6", .15), .02)
	# Meer und Kaimauer
	k.box(Vector3(w / 2, .06, 29.75), Vector3(w, .22, .45), Kit.col("fff3dd", .3), .08, 2); solid(0, 29.5, w, 32, false)
	var sea := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(w + .5, 6.2); sea.mesh = pm; sea.position = Vector3(w / 2, .0, 33); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/wasser.gdshader"); sea.material_override = sm; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sea)
	var rim := Kit.new(); rim.box(Vector3(w / 2, -.68, 33.2), Vector3(w + .8, 1.3, 6.2), Kit.col("0f7f8c", .8), .2, 3); add_child(rim.node())
	var bk := Kit.new(); bk.box(Vector3(0, .12, 0), Vector3(3.4, .7, 1.5), Kit.col(RED, .6), .34, 3, Basis.IDENTITY, Vector2(1.1, 1.2)).box(Vector3(0, .48, 0), Vector3(2.9, .1, 1.2), Kit.col(WOOD), .04).cyl(Vector3(.3, .4, 0), .06, 2.8, Kit.col(CREAM)).box(Vector3(-.55, 1.8, 0), Vector3(1.5, 2.0, .06), Kit.col(CREAM, .2), .03, 1, Basis(Vector3.UP, .25), Vector2(.12, 1))
	boat = bk.node(); boat.position = Vector3(33, 0, 32.4); boat.rotation.y = .2; add_child(boat)
	# Matte und Werkzeug drumherum: Die Stadt ist ein Bausatz auf dem Basteltisch
	var mp := PlaneMesh.new(); mp.size = Vector2(170, 130); var mt := MeshInstance3D.new(); mt.mesh = mp; mt.position = Vector3(22, -1.24, 14); var mm := ShaderMaterial.new(); mm.shader = load("res://shaders/mat.gdshader"); mt.material_override = mm; mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mt)
	var t := Kit.new(); var r := Basis(Vector3.UP, .5) * Basis(Vector3.RIGHT, PI / 2)
	t.lathe(Vector3(50, -.3, -2), [[0, 0], [.9, 0], [.9, 18], [.86, 18.2], [.3, 20.6], [0, 21.6]], Kit.col(MUST, .5), 6, r); t.lathe(Vector3(50, -.3, -2) + r * Vector3(0, 20.3, 0), [[.36, 0], [.0, 1.4]], Kit.col(INK, .4), 10, r)
	# Gießast mit Bauteilen
	var g := Kit.col("e9e2d4", .5); t.box(Vector3(-7, -.95, 12), Vector3(.35, .35, 22), g, .15, 2).box(Vector3(-13, -.95, 12), Vector3(.35, .35, 22), g, .15, 2)
	for i in 5:
		t.box(Vector3(-10, -.95, 1.2 + i * 5.4), Vector3(6, .35, .35), g, .15, 2)
		if i < 4: t.box(Vector3(-10, -.95, 3.9 + i * 5.4), Vector3(3.2, .3, 2.2), g, .12, 2).box(Vector3(-7.8, -.95, 3.9 + i * 5.4), Vector3(1.6, .2, .2), g, .08)
	add_child(t.node())

func sign_text(t: String, p: Vector3, s: float, col: Color, par: Node = null, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = load("res://assets/fonts/titel.woff2"); l.font_size = 96; l.outline_size = 0; l.pixel_size = s / 96.0; l.modulate = col; l.position = p; l.rotation = rot; l.shaded = false; l.double_sided = false
	(par if par else self as Node).add_child(l); signs.append(l); return l

func window(x: float, y: float, z: float, w := 1.0, h := 1.3, side := false, sill := CREAM) -> void:
	var b := Basis(Vector3.UP, PI / 2) if side else Basis.IDENTITY; var p := Vector3(x, y, z)
	k.box(p, Vector3(w + .26, h + .26, .16), Kit.col(sill), .06, 1, b); k.box(p + b * Vector3(0, 0, .05), Vector3(w, h, .12), Kit.col("35607a", .95), .05, 1, b)
	k.box(p + b * Vector3(0, 0, .1), Vector3(.07, h, .1), Kit.col(sill), .02, 1, b); k.box(p + b * Vector3(0, -h / 2 - .1, .12), Vector3(w + .45, .12, .32), Kit.col(sill), .05, 1, b)

func awning(x0: float, x1: float, y: float, z: float, a: String, b := CREAM) -> void:
	var m := roundi((x1 - x0) / .5); var w := (x1 - x0) / m
	for i in m:
		var c := Kit.col(a if i % 2 == 0 else b, .3); var x := x0 + (i + .5) * w
		k.box(Vector3(x, y, z + .55), Vector3(w * .99, .09, 1.35), c, .04, 1, Basis(Vector3.RIGHT, .42)); k.cyl(Vector3(x, y - .5, z + 1.17), w * .49, .2, c, 10, Basis.IDENTITY, .03)

func house(x0: float, z0: float, x1: float, z1: float, h: float, wall: String, roof: String, kind := "walm") -> void:
	var w := x1 - x0; var d := z1 - z0; var m := Vector3((x0 + x1) / 2, h / 2, (z0 + z1) / 2)
	k.box(m, Vector3(w, h, d), Kit.col(wall, .2), .28, 3); k.box(Vector3(m.x, .22, m.z), Vector3(w + .16, .5, d + .16), Kit.col("d9c3a0", .2), .1, 2)
	if kind == "walm":
		k.box(Vector3(m.x, h + .06, m.z), Vector3(w + .7, .28, d + .7), Kit.col(CREAM), .13, 2)
		k.box(Vector3(m.x, h + .95, m.z), Vector3(w + .5, 1.6, d + .5), Kit.col(roof, .3), .22, 3, Basis.IDENTITY, Vector2(.45 if w > d else .12, .12 if w > d else .45))
	elif kind == "flach":
		k.box(Vector3(m.x, h + .12, m.z), Vector3(w + .4, .5, d + .4), Kit.col(roof, .3), .2, 2); k.box(Vector3(m.x, h + .3, m.z), Vector3(w - .5, .2, d - .5), Kit.col("e8dcc4", .1), .05)
	elif kind == "kuppel":
		k.box(Vector3(m.x, h + .06, m.z), Vector3(w + .5, .3, d + .5), Kit.col(CREAM), .13, 2); k.ball(Vector3(m.x, h + .1, m.z), Vector3(w * .42, w * .36, d * .42), Kit.col(roof, .5), 20); k.lathe(Vector3(m.x, h + w * .34, m.z), [[.1, 0], [.12, .5], [.26, .65], [.1, .85], [0, 1.1]], Kit.col(MUST, .7), 10)
	solid(x0, z0, x1, z1)

func palm(x: float, z: float, h := 3.6, a := 0.0) -> void:
	var p := Vector3(x, 0, z); var lean := Vector3(cos(a), 0, sin(a)) * .12
	for i in 6: k.lathe(p + lean * i * i * .16 + Vector3(0, h * i / 6.0, 0), [[.19 - i * .012, 0], [.13 - i * .01, h / 6.0 + .04]], Kit.col("b98a55" if i % 2 else "a87a48", .15), 9)
	var top := p + lean * 5.8 + Vector3(0, h, 0)
	for i in 8:
		var b := Basis(Vector3.UP, TAU * i / 8 + a); var g := Kit.col("3f9a5b" if i % 2 else "57b06a", .3)
		k.box(top + b * Vector3(.5, .16, 0), Vector3(1.05, .09, .42), g, .04, 1, b * Basis(Vector3.FORWARD, -.25)); k.box(top + b * Vector3(1.28, .02, 0), Vector3(.8, .08, .34), g, .04, 1, b * Basis(Vector3.FORWARD, .55)); k.box(top + b * Vector3(1.72, -.36, 0), Vector3(.5, .07, .2), g, .03, 1, b * Basis(Vector3.FORWARD, 1.05))
	for i in 3: k.ball(top + Basis(Vector3.UP, i * 2.1) * Vector3(.2, -.08, 0), Vector3.ONE * .15, Kit.col("7a4d2b", .4), 8)
	k.box(p + Vector3(0, .12, 0), Vector3(1.0, .28, 1.0), Kit.col(CREAM), .12, 2); solid(x - .4, z - .4, x + .4, z + .4, false)

func lamp(x: float, z: float) -> void:
	var p := Vector3(x, 0, z); k.lathe(p, [[.2, 0], [.2, .1], [.09, .25], [.055, .4], [.05, 2.7], [.1, 2.8]], Kit.col(TEAL, .5), 10); k.ball(p + Vector3(0, 3.0, 0), Vector3(.24, .27, .24), Kit.col("fff0c2", .8), 12); k.lathe(p + Vector3(0, 3.2, 0), [[.2, 0], [.05, .14], [0, .2]], Kit.col(TEAL, .5), 10); dark(x - .2, z - .2, x + .2, z + .2)

func tub(x: float, z: float, c: String) -> void:
	k.lathe(Vector3(x, 0, z), [[.24, 0], [.34, .42], [.38, .44], [.38, .54], [.3, .55]], Kit.col(c, .4), 12)
	for i in 5: k.ball(Vector3(x, .72, z) + Basis(Vector3.UP, i * 1.26) * Vector3(.16, .05 * (i % 2), 0), Vector3(.2, .22, .2), Kit.col("4fa566" if i % 2 else "3d8f57", .2), 8)
	for i in 4: k.ball(Vector3(x, .92, z) + Basis(Vector3.UP, i * 1.6 + .4) * Vector3(.18, 0, 0), Vector3.ONE * .08, Kit.col(PINK if i % 2 else MUST, .4), 7)
	solid(x - .3, z - .3, x + .3, z + .3, false)

func bench(x: float, z: float, rot := 0.0) -> void:
	var b := Basis(Vector3.UP, rot); var p := Vector3(x, 0, z)
	for i in 3: k.box(p + b * Vector3(0, .48, -.18 + i * .18), Vector3(1.7, .08, .14), Kit.col(WOOD), .03, 1, b)
	for i in 2: k.box(p + b * Vector3(0, .72 + i * .2, -.32), Vector3(1.7, .14, .07), Kit.col(WOOD), .03, 1, b)
	for s: float in [-.65, .65]: k.box(p + b * Vector3(s, .24, -.03), Vector3(.1, .48, .5), Kit.col(TEAL, .5), .04, 1, b)
	solid(x - .8, z - .3, x + .8, z + .3, false)

func _houses() -> void:
	# Häuserzeile hinten
	house(.6, -3.4, 7.4, .8, 4.6, PINK, "c9563f"); house(8, -3.4, 13.4, .8, 3.6, SKY, CREAM, "flach"); house(14, -3.4, 20.5, .8, 4.2, "f5d58a", "b8503c"); house(21.2, -3.4, 25.6, .8, 5.0, MINT, TEAL, "kuppel"); house(26.2, -3.4, 33, .8, 4.0, "f0b48a", "a84b3b"); house(33.6, -3.4, 38.6, .8, 3.4, CREAM, TEAL, "flach"); house(39.2, -3.4, 43.6, .8, 4.8, "b9a2d0", "7a4a72")
	for x: float in [2.2, 5.6, 9.4, 12, 15.8, 18.6, 22.4, 24.4, 27.8, 31.2, 35, 37.2, 40.4, 42.4]: window(x, 2.5, .84, .8, 1.1)
	# Café an der Ecke
	house(1, 8, 11, 18, 3.4, "f3c6a8", RED, "flach"); awning(1.6, 10.4, 2.7, 18, RED); k.box(Vector3(6, 1.1, 18.02), Vector3(8.2, 1.9, .16), Kit.col(CREAM), .08); k.box(Vector3(4.2, 1.15, 18.08), Vector3(4, 1.5, .12), Kit.col("35607a", .95), .06); k.box(Vector3(8.4, 1.05, 18.08), Vector3(1.3, 1.95, .14), Kit.col(TEAL, .5), .08)
	k.box(Vector3(6, 4.1, 17.4), Vector3(4.6, 1.3, .3), Kit.col(RED, .5), .14, 2); sign_text("CAFÉ", Vector3(6, 4.08, 17.57), 1.0, Color(CREAM))
	k.lathe(Vector3(2.4, 3.7, 14), [[.5, 0], [.75, .15], [.85, .9], [.88, .95], [.78, .95], [.7, .8], [0, .75]], Kit.col(CREAM, .6), 18); k.lathe(Vector3(3.3, 4.2, 14), [[.12, -.2], [.12, .2]], Kit.col(CREAM, .6), 8, Basis(Vector3.RIGHT, PI / 2))
	for x: float in [2.6, 5.4]:
		k.cyl(Vector3(x, 0, 19.6), .06, .7, Kit.col(INK, .5)); k.cyl(Vector3(x, .7, 19.6), .48, .07, Kit.col(CREAM, .5), 16); k.lathe(Vector3(x, 1.0, 19.6), [[.03, -.3], [.03, 1.1]], Kit.col(CREAM), 6); k.lathe(Vector3(x, 2.05, 19.6), [[.95, 0], [.9, .06], [.35, .42], [0, .5]], Kit.col(MINT if x < 4 else MUST, .3), 10); solid(x - .4, 19.2, x + .4, 20.0, false)
	solid(0, 8, 1, 18); solid(43.4, 7, 44, 18)
	# Hotel rechts
	house(34, 7, 43.4, 18, 5.2, MINT, "e98a5b"); awning(35, 42.4, 2.7, 18, TEAL)
	for x: float in [35.6, 38.7, 41.8]: window(x, 4.0, 18.04, 1.1, 1.3)
	k.box(Vector3(38.7, 1.1, 18.04), Vector3(1.6, 2.1, .16), Kit.col(PLUM, .5), .1); window(36, 1.4, 18.04, 1.3, 1.2); window(41.4, 1.4, 18.04, 1.3, 1.2)
	k.box(Vector3(38.7, 5.6, 18.3), Vector3(5, 1.0, .3), Kit.col(PLUM, .5), .14, 2); sign_text("HOTEL NIX", Vector3(38.7, 5.58, 18.47), .78, Color(MUST))

func _street() -> void:
	for x: float in [12.4, 33, 43]: palm(x, 28.7, 3.4 + fmod(x, .7), x)
	palm(1.2, 28.7, 3.8, 1)
	for x: float in [5, 24.8, 38]: lamp(x, 20.55)
	for x: float in [8.5, 22, 36]: bench(x, 28.9, PI)
	for x: float in [16.2, 18.6, 25.6, 28]: tub(x, 19.0, TEAL if x < 22 else RED)
	# Hydrant, Eiswagen
	k.lathe(Vector3(31, 0, 20.4), [[.2, 0], [.2, .08], [.14, .1], [.14, .55], [.19, .58], [.15, .75], [.05, .85], [0, .87]], Kit.col(RED, .6), 12); k.cyl(Vector3(30.8, .42, 20.4), .06, .4, Kit.col(MUST, .6), 8, Basis(Vector3.FORWARD, PI / 2)); solid(30.7, 20.1, 31.3, 20.7, false)
	k.box(Vector3(28, .75, 28.7), Vector3(2.0, 1.0, 1.2), Kit.col(CREAM, .5), .25, 3); k.box(Vector3(28, .6, 28.7), Vector3(2.06, .3, 1.26), Kit.col(PINK, .5), .1, 2)
	for x: float in [27.2, 28.8]: k.cyl(Vector3(x, .25, 29.35), .27, .12, Kit.col(INK, .4), 14, Basis(Vector3.RIGHT, PI / 2))
	k.lathe(Vector3(28, 1.2, 28.7), [[.04, 0], [.04, 1.2]], Kit.col(CREAM), 6); k.lathe(Vector3(28, 2.35, 28.7), [[1.25, 0], [1.2, .07], [.4, .5], [0, .58]], Kit.col(PINK, .3), 10); solid(26.9, 28.0, 29.1, 29.4, false)
	# Hinterhof: Tonnen, Kisten, Hecke
	for i in 3: k.lathe(Vector3(16 + i * .95, 0, 2.0), [[.3, 0], [.36, .8], [.4, .82], [.4, .92], [.2, 1.0], [0, 1.02]], Kit.col([TEAL, MUST, PLUM][i], .5), 12); solid(15.6 + i * .95, 1.6, 16.4 + i * .95, 2.4, false)
	for e: Array in [[27, 2.2, .9], [28, 2.3, .8], [27.5, 2.2, .7]]: k.box(Vector3(e[0], e[2] / 2 + (.88 if e[0] == 27.5 else 0.0), e[1]), Vector3.ONE * e[2], Kit.col(WOOD), .07, 1, Basis(Vector3.UP, e[0]))
	solid(26.5, 1.7, 28.5, 2.8, false)
	for i in 9: k.ball(Vector3(33.6 + i * 1.1, .55, 1.9), Vector3(.72, .68, .55), Kit.col("4fa566" if i % 2 else "3f9157", .15), 10)
	solid(33, 1.4, 43.4, 2.4)
	for z: float in [9.0, 12.4]: k.box(Vector3(33.5, .5, z), Vector3(.8, 1.0, 1.4), Kit.col(TEAL if z < 10 else MUST, .5), .12, 2); solid(33, z - .8, 34, z + .8, false)

# ---------- Bank ----------
const WH := 3.0
const VAULT := Rect2(23.5, 6, 6.5, 5.5)
## Wandstück, das man wegsprengen kann
func panel(x0: float, z0: float, x1: float, z1: float, h: float, wall: String, sink := 0.0, deco := "") -> Dictionary:
	var q := Kit.new(); var w := x1 - x0; var d := z1 - z0; var m := Vector3((x0 + x1) / 2, 0, (z0 + z1) / 2); var alongx := w > d
	q.box(Vector3(0, h / 2, 0), Vector3(w, h, d), Kit.col(wall, .22), .07, 2); q.box(Vector3(0, h - .06, 0), Vector3(w + (.0 if alongx else .14), .2, d + (.14 if alongx else .0)), Kit.col(TEAL if wall == CREAM else INK, .45), .06, 1)
	if h > 2: q.box(Vector3(0, .25, 0), Vector3(w + (.0 if alongx else .12), .5, d + (.12 if alongx else .0)), Kit.col("e0bf8d", .2), .05)
	var b := Basis.IDENTITY if alongx else Basis(Vector3.UP, PI / 2); var o := (d if alongx else w) / 2
	if deco == "fenster":
		for s: float in [1, -1]:
			q.box(b * Vector3(0, 1.6, s * o), Vector3(1.24, 1.64, .12), Kit.col("fff6e4"), .05, 1, b); q.box(b * Vector3(0, 1.6, s * (o + .04)), Vector3(1.0, 1.4, .1), Kit.col("35607a", .95), .05, 1, b)
			for t in 3: q.box(b * Vector3(-.3 + t * .3, 1.6, s * (o + .1)), Vector3(.05, 1.4, .05), Kit.col(MUST, .7), .02, 1, b)
	elif deco == "saeule": q.lathe(b * Vector3(0, 0, o + .12), [[.42, 0], [.42, .18], [.3, .26], [.27, 2.5], [.38, 2.62], [.42, 2.8], [.42, 3.0], [0, 3.0]], Kit.col("fff6e4", .4), 16)
	elif deco == "riss":
		# Bröckelnde Stelle: hier lohnt sich Dynamit
		for e: Array in [[-.5, 1.9, .7, .36], [.15, 1.6, .6, .34], [-.2, 1.25, .62, .34], [.42, 1.05, .5, .32], [-.45, .85, .5, .3], [.1, 2.2, .5, .3]]: q.box(b * Vector3(e[0], e[1], o + .02), Vector3(e[2], e[3], .08), Kit.col("c8694a", .15), .04, 1, b)
	var nd := q.node(); nd.position = m; add_child(nd); solid(x0, z0, x1, z1)
	var p := {"node": nd, "a": Vector2(x0, z0), "b": Vector2(x1, z1), "sink": sink, "wall": wall, "h": h}
	panels.append(p); return p

func row(x0: float, z0: float, x1: float, z1: float, parts: int, h: float, wall: String, sink := 0.0, deco: Array = []) -> void:
	for i in parts:
		var a := Vector2(x0, z0); var b := Vector2(x1, z1)
		if x1 - x0 > z1 - z0: a.x = snappedf(lerpf(x0, x1, float(i) / parts), .5); b.x = snappedf(lerpf(x0, x1, float(i + 1) / parts), .5)
		else: a.y = snappedf(lerpf(z0, z1, float(i) / parts), .5); b.y = snappedf(lerpf(z0, z1, float(i + 1) / parts), .5)
		panel(a.x, a.y, b.x, b.y, h, wall, sink, deco[i] if i < deco.size() else "")

func floor_tiles(x0: float, z0: float, x1: float, z1: float, s: float, a: String, b: String) -> void:
	for i in roundi((x1 - x0) / s): for j in roundi((z1 - z0) / s): k.box(Vector3(x0 + (i + .5) * s, .012, z0 + (j + .5) * s), Vector3(s * .985, .03, s * .985), Kit.col(a if (i + j) % 2 else b, .6), .012)

func _bank() -> void:
	floor_tiles(14.5, 12, 29.5, 17.5, .5 * 2.2, "f6efe0", "8fcfc4"); floor_tiles(19.5, 6, 23.5, 12, 1, "d9b98b", "caa673"); floor_tiles(14.5, 6.5, 19.5, 11.5, 1, "8f5e7c", "7d4f6c"); floor_tiles(24, 6.5, 29.5, 11.5, 1.1, "6f7f92", "5f6e82")
	# Außen: hinten und links bleiben hoch, vorne und rechts versinken beim Aufklappen
	row(14, 6, 20.5, 6.5, 3, WH, CREAM); row(22, 6, 30, 6.5, 4, WH, CREAM)
	row(14, 6.5, 14.5, 17.5, 5, WH, CREAM, 0, ["fenster", "", "fenster", "", "fenster"])
	row(14, 17.5, 20.5, 18, 4, WH, CREAM, 1.95, ["saeule", "fenster", "saeule", "fenster"]); row(23.5, 17.5, 30, 18, 4, WH, CREAM, 1.95, ["fenster", "saeule", "fenster", "saeule"])
	row(29.5, 6.5, 30, 17.5, 5, WH, CREAM, 1.95, ["", "riss", "", "fenster", "fenster"])
	# Innen niedrig, damit man in jeden Raum schaut
	row(14.5, 11.5, 20, 12, 3, 1.15, "e9c9a0"); row(22.5, 11.5, 29.5, 12, 4, 1.15, "8796a8"); row(19, 6.5, 19.5, 8.5, 1, 1.15, "e9c9a0"); row(19, 10, 19.5, 11.5, 1, 1.15, "e9c9a0")
	row(23.5, 6.5, 24, 8, 1, 1.15, "8796a8"); row(23.5, 10, 24, 11.5, 1, 1.15, "8796a8")
	# Einrichtung
	for x: float in [18.5, 25.5]: k.lathe(Vector3(x, 0, 15), [[.4, 0], [.4, .15], [.3, .22], [.28, 1.0], [.36, 1.08], [.36, 1.2], [0, 1.2]], Kit.col(CREAM, .5), 16); solid(x - .3, 14.7, x + .3, 15.3)
	k.box(Vector3(27.2, .5, 13.6), Vector3(4.0, 1.0, .8), Kit.col(WOOD, .4), .1, 2); k.box(Vector3(27.2, 1.03, 13.6), Vector3(4.2, .12, 1.0), Kit.col(TEAL, .7), .05, 2); solid(25, 13, 29.5, 14, false)
	for i in 3: k.box(Vector3(26 + i * 1.3, 1.2, 13.6), Vector3(.5, .3, .34), Kit.col(INK, .6), .05); k.box(Vector3(26 + i * 1.3, 1.24, 13.78), Vector3(.36, .2, .04), Kit.col(MINT, .8), .01)
	k.box(Vector3(22, .03, 15), Vector3(3.4, .05, 4.4), Kit.col(RED, .1), .02); k.box(Vector3(22, .045, 15), Vector3(2.9, .05, 3.9), Kit.col("e8705c", .1), .02)
	bench(16.2, 13, 0); tub(15.2, 16.8, MUST); tub(28.8, 16.8, MUST)
	k.box(Vector3(16.2, .45, 9.2), Vector3(1.7, .9, 1.0), Kit.col(WOOD, .4), .1, 2); k.box(Vector3(16.2, 1.02, 9.1), Vector3(.7, .4, .1), Kit.col(INK, .6), .04); solid(15.3, 8.7, 17.1, 9.7, false)
	for i in 3: k.box(Vector3(15.2 + i * .85, .75, 6.9), Vector3(.8, 1.5, .6), Kit.col([MINT, SKY, PINK][i], .4), .06); solid(14.7, 6.5, 17.4, 7.3, false)
	for z: float in [7.0, 10.9]:
		for i in 5: k.box(Vector3(25 + i, .6, z - .15), Vector3(.94, 1.2, .5), Kit.col("a9b6c4", .7), .05); k.cyl(Vector3(25 + i, .7, z + .1), .09, .06, Kit.col(MUST, .8), 8, Basis(Vector3.RIGHT, PI / 2))
	solid(24.5, 6.5, 29.5, 7.1, false); solid(24.5, 10.6, 29.5, 11.5, false)
	_lid()

func _lid() -> void:
	lid = Node3D.new(); add_child(lid); var q := Kit.new(); var m := Vector3(22, 0, 12)
	q.box(Vector3(0, .14, 0), Vector3(16.8, .36, 12.8), Kit.col("fff6e4", .3), .14, 3); q.box(Vector3(0, .5, 0), Vector3(16.2, .5, 12.2), Kit.col(CREAM, .2), .14, 2); q.box(Vector3(0, .74, 0), Vector3(15.3, .1, 11.3), Kit.col("dfc9a4", .1), .04)
	q.ball(Vector3(-3.6, .7, -1), Vector3(2.4, 1.7, 2.4), Kit.col("7cc4cf", .95), 20)
	for i in 6: q.box(Vector3(-3.6, .7, -1) + Basis(Vector3.UP, i * PI / 6) * Vector3(0, .85, 0), Vector3(4.9, 1.8, .1), Kit.col(CREAM), .04, 1, Basis(Vector3.UP, i * PI / 6), Vector2(.35, 1))
	q.box(Vector3(4.4, 1.1, -2.6), Vector3(2.0, .9, 1.4), Kit.col("a9b6c4", .5), .12, 2); q.cyl(Vector3(4.4, 1.5, -2.6), .45, .12, Kit.col(INK, .4), 14)
	# Riesenmünze als Wahrzeichen
	q.box(Vector3(0, 1.05, 5.5), Vector3(7.4, 1.1, .5), Kit.col(TEAL, .5), .2, 3); q.cyl(Vector3(0, 3.0, 5.25), 1.35, .5, Kit.col(MUST, .85), 28, Basis(Vector3.RIGHT, PI / 2), .12); q.cyl(Vector3(0, 3.0, 5.55), 1.05, .26, Kit.col("ffce57", .85), 28, Basis(Vector3.RIGHT, PI / 2), .05)
	q.box(Vector3(0, .1, 6.7), Vector3(4.4, .3, 1.5), Kit.col(TEAL, .5), .12, 2)
	var nd := q.node(); lid.add_child(nd); lid.position = m + Vector3(0, WH, 0)
	sign_text("BANK AM KAI", Vector3(0, 1.02, 5.77), .92, Color(CREAM), lid); sign_text("€", Vector3(0, 2.95, 5.83), 1.9, Color("8a4a08"), lid)

func _process(dt: float) -> void:
	boat.position.y = sin(Time.get_ticks_msec() * .0011) * .06; boat.rotation.z = sin(Time.get_ticks_msec() * .0009) * .04
	var o := move_toward(open, 1.0 if want_open else 0.0, dt / .9)
	if o == open: return
	open = o; var e := ease(o, -2.2); lid.visible = o < .97; lid.position = Vector3(22, WH, 12) + Vector3(-5 * e, 9 * e, -9 * e); lid.rotation = Vector3(-.9 * e, 0, .35 * e); lid.scale = Vector3.ONE * (1 - .55 * e)
	for p: Dictionary in panels: if p.sink > 0 and is_instance_valid(p.node): p.node.position.y = -p.sink * smoothstep(.15, .95, o)

## Alles Sprengbare im Umkreis. Liefert die Stücke, damit sie davonfliegen können
func blast(p: Vector3, r: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in panels.duplicate():
		var c := Vector2(clampf(p.x, e.a.x, e.b.x), clampf(p.z, e.a.y, e.b.y))
		if c.distance_to(Vector2(p.x, p.z)) < r: remove(e); out.append(e)
	return out
func remove(e: Dictionary) -> void: panels.erase(e); fill(e.a, e.b, 0, 0); (e.node as Node3D).queue_free()

## Selbst gesetzte Wand: sucht die schmalere Richtung und füllt die Lücke bis zu den Mauern
func fit(p: Vector3) -> Dictionary:
	var q := cell(p); if not inside(q) or walk[q.y * W + q.x] == 1: return {}
	var best := {}
	for ax: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		var a := 0; var b := 0; var ea := false; var eb := false
		while a < 9 and not ea:
			if blocked(at(q - ax * (a + 1))): ea = true
			else: a += 1
		while b < 9 and not eb:
			if blocked(at(q + ax * (b + 1))): eb = true
			else: b += 1
		var l := a + b + 1; var shut := ea and eb and l <= 9
		if not shut: a = mini(a, 2); b = mini(b, 2); l = a + b + 1
		if best.is_empty() or (shut and not best.shut) or (shut == best.shut and l < best.l): best = {"shut": shut, "l": l, "a": Vector2(q - ax * a) * C + Vector2(0, OZ), "b": Vector2(q + ax * b + Vector2i.ONE) * C + Vector2(0, OZ), "x": ax.x == 1}
	return best
