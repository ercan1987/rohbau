class_name Game
extends Node3D
## Ein Bruch: rein in die Bank, Tresor leeren, Beute ins Auto, weg.
const HERO := {"coat": "e9a21f", "mask": "2a2f3f", "hat": "muetze", "hatc": "1c8c86", "scarf": "1c8c86", "glove": "2a2f3f", "nose": 1.25}
const CAR := Vector3(9, 0, 22.0)
const FORBID := Rect2(14.5, 6, 15, 5.7)
const CAP := 6
const DOOR := Vector3(21.25, 0, 6.25)
const SAFE := Vector3(23.75, 0, 9)
const BOX := Vector3(14.75, 0, 10.4)
const LENS := Vector3(19.75, 2.2, 6.9)
static var again := false
var city := City.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var me := Node3D.new()
var fig: Figure
var hud := Hud.new()
var state := "titel"              # titel, spiel, flucht, ende
var t := 0.0
var clock := 0.0
var guards: Array[Guard] = []
var walkers: Array[Dictionary] = []
var cars: Array[Car] = []
var police: Array[Car] = []
var flee: Car
var way := PackedVector3Array()
var job := {}
var work := 0.0
var last_seen := Vector3.ZERO
var seen := 0.0
var alarm := false
var alarm_t := 0.0
var waves := 0
var caught := 0.0
var _grab := false
var loot: Array[Dictionary] = []
var bag: Array[int] = []
var trunk := 0
var total := 0
var tools := {"dyn": 2, "wand": 3, "ente": 2}
var armed := ""
var ghost: MeshInstance3D
var spot := Vector3.ZERO
var spot_ok := false
var flags := {}
var cam_off := false
var lens_sus := 0.0
var lens: Guard
var ducks: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var shake := 0.0
var knocked := 0.0
var finger := -1
var hold := 0.0
var aim := Vector2.ZERO
var zoom := 1.0
var _two := {}
var _pinch := 0.0
var view := Vector3(22, 0, 14)
var dist := 74.0
var info := {}
var tilt := ColorRect.new()
var vault_door: Node3D
var back_door: Node3D
var ui := CanvasLayer.new()
# Grafik passt sich an
var level := 0
var _fps := PackedFloat32Array()
var _ft := 0.0
var _fl := 0
var base_level := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a: Array in [["links", KEY_A, KEY_LEFT], ["rechts", KEY_D, KEY_RIGHT], ["hoch", KEY_W, KEY_UP], ["runter", KEY_S, KEY_DOWN]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for c: int in [a[1], a[2]]: var e := InputEventKey.new(); e.physical_keycode = c; InputMap.action_add_event(a[0], e)
	add_child(city)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("1c5f55"); var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	sun.rotation_degrees = Vector3(-52, -48, 0); sun.light_color = Color("fff0d2"); sun.shadow_enabled = true; sun.shadow_normal_bias = 2.0; sun.shadow_bias = .06; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_blur = 1.6; add_child(sun)
	cam.fov = 24; cam.near = 6; cam.far = 170; add_child(cam)
	fig = Figure.make(HERO); me.add_child(fig); me.position = Vector3(10.6, 0, 20.2); fig.face = 2.4; fig.rotation.y = 2.4; add_child(me)
	_bank_things(); _people(); _cars()
	var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/tilt.gdshader"); tilt.material = tm; tilt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui); ui.add_child(tilt); hud.g = self; ui.add_child(hud)
	get_window().size_changed.connect(_fit); _fit(); base_level = 1 if info.get("coarse", false) else 0; _level(base_level)
	Sfx.song("schleichen")
	if again: start()
	_camera(10)

func start() -> void: state = "spiel"; again = true; Sfx.play("deckel")

func _fit() -> void:
	if OS.has_feature("web"):
		var j: Variant = JavaScriptBridge.eval("window.rohbau ? JSON.stringify(window.rohbau.info()) : ''", true)
		if j is String and j != "": var d: Variant = JSON.parse_string(j); if d is Dictionary: info = d
	var w := get_window(); var px := Vector2(w.size); if px.x < 8 or px.y < 8: return
	var css := px / float(info.get("dpr", 1.0)); var m := minf(css.x, css.y); var k := clampf(430.0 / m, .55, 1.4) if m < 620 else clampf(720.0 / m, .6, 1.2)
	w.content_scale_size = Vector2i(css * k); hud.safe_k = k; _scale3d()

# ---------- Aufbau ----------
func _bank_things() -> void:
	# Hintertür
	var k := Kit.new(); k.box(Vector3(.75, 1.25, 0), Vector3(1.46, 2.5, .22), Kit.col(City.PLUM, .5), .08, 2); k.box(Vector3(.75, 1.7, .1), Vector3(.8, .7, .08), Kit.col("35607a", .9), .04); k.ball(Vector3(1.25, 1.1, .16), Vector3.ONE * .09, Kit.col(City.MUST, .9), 10); k.ball(Vector3(1.25, 1.1, -.16), Vector3.ONE * .09, Kit.col(City.MUST, .9), 10)
	k.box(Vector3(.75, 2.78, 0), Vector3(1.6, .5, .5), Kit.col(City.CREAM, .2), .07); back_door = k.node(); back_door.position = Vector3(20.5, 0, 6.25); add_child(back_door); city.fill(Vector2(20.5, 6), Vector2(22, 6.5), 1, 1)
	# Tresortür: großes Rad
	var v := Kit.new(); var r := Basis(Vector3.FORWARD, PI / 2); v.cyl(Vector3(.16, .95, 1), 1.0, .34, Kit.col("a9b6c4", .85), 26, r, .1); v.cyl(Vector3(-.12, .95, 1), .72, .12, Kit.col("8796a8", .85), 24, r, .04)
	v.lathe(Vector3(-.3, .95, 1), [[.3, -.04], [.36, 0], [.3, .04], [.24, 0], [.3, -.04]], Kit.col(City.MUST, .9), 18, r)
	for i in 4: v.box(Vector3(-.3, .95, 1), Vector3(.07, .07, .9), Kit.col(City.MUST, .9), .03, 1, Basis(Vector3.RIGHT, i * PI / 4))
	for i in 8: v.ball(Vector3(-.13, .95, 1) + Basis(Vector3.RIGHT, i * PI / 4) * Vector3(0, .85, 0), Vector3.ONE * .07, Kit.col(City.CREAM, .9), 8)
	vault_door = v.node(); vault_door.position = Vector3(23.75, 0, 8); add_child(vault_door); city.fill(Vector2(23.5, 8), Vector2(24, 10), 1, 1)
	# Schalterkasten und Kamera
	var s := Kit.new(); s.box(Vector3(14.6, 1.3, 10.4), Vector3(.2, .8, .62), Kit.col("a9b6c4", .6), .06, 2); s.box(Vector3(14.74, 1.35, 10.4), Vector3(.12, .3, .14), Kit.col(City.RED, .8), .04, 2, Basis(Vector3.BACK, .5)); add_child(s.node())
	lens = Guard.new(); lens.g = self; var ck := Kit.new(); ck.box(Vector3(0, 0, .1), Vector3(.32, .28, .62), Kit.col(City.CREAM, .6), .1, 2); ck.cyl(Vector3(0, 0, .36), .12, .14, Kit.col("35607a", .95), 12, Basis(Vector3.RIGHT, PI / 2)); ck.ball(Vector3(0, .17, -.1), Vector3.ONE * .06, Kit.col(City.RED, .9), 8)
	add_child(lens); lens.set_process(false); lens.fig.queue_free(); lens.fig = null; lens.position = Vector3(LENS.x, 0, LENS.z); lens.reach = 5.6; lens.fov = .8; var cn := ck.node(); cn.position = Vector3(0, LENS.y, 0); cn.name = "Kopf"; lens.add_child(cn)
	# Beute
	for e: Array in [["sack", 24.9, 8.0, 2000], ["sack", 25.7, 8.3, 2000], ["sack", 24.9, 9.9, 2000], ["sack", 25.8, 9.8, 2000], ["gold", 27.0, 8.1, 5000], ["gold", 27.0, 9.8, 5000], ["sack", 27.9, 8.2, 2000], ["sack", 28.0, 9.8, 2000], ["stein", 28.7, 9.0, 12000]]:
		var n := loot_mesh(e[0]); n.position = Vector3(e[1], 0, e[2]); n.rotation.y = randf() * 6; add_child(n); loot.append({"kind": e[0], "node": n, "worth": e[3], "at": n.position}); total += e[3]
	ghost = MeshInstance3D.new(); ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ghost.visible = false; add_child(ghost)

func loot_mesh(kind: String) -> MeshInstance3D:
	var k := Kit.new()
	match kind:
		"sack": k.lathe(Vector3.ZERO, [[0, 0], [.26, .02], [.34, .16], [.3, .38], [.12, .54], [.09, .58], [.17, .68], [0, .66]], Kit.col("cda96d", .15), 12); k.lathe(Vector3.ZERO, [[.11, .52], [.14, .55], [.11, .59]], Kit.col(City.RED, .4), 10); k.cyl(Vector3(0, .24, .27), .13, .06, Kit.col(City.TEAL, .4), 12, Basis(Vector3.RIGHT, PI / 2 - .1))
		"gold": for i: Vector2 in [Vector2(-.16, 0), Vector2(.16, 0), Vector2(0, .2)]: k.box(Vector3(i.x, .1 + i.y, 0), Vector3(.29, .19, .6), Kit.col("ffc53a", .95), .04, 1, Basis.IDENTITY, Vector2(.75, .88))
		"stein": k.lathe(Vector3(0, .1, 0), [[0, 0], [.34, .36], [.36, .42], [.22, .56], [0, .56]], Kit.col("ff7fa8", .98), 8); k.lathe(Vector3.ZERO, [[.3, 0], [.26, .1], [.12, .16], [0, .16]], Kit.col(City.PLUM, .6), 12)
	return k.node()

func _people() -> void:
	var a := Guard.new(); a.g = self; a.position = Vector3(17, 0, 13.9); a.route = [Vector3(17, 0, 13.9), Vector3(21.5, 0, 14), Vector3(21.5, 0, 8.3), Vector3(21.5, 0, 14), Vector3(27, 0, 15.6), Vector3(22, 0, 16.6)]; add_child(a); guards.append(a)
	var b := Guard.new(); b.g = self; b.position = Vector3(24, 0, 20.2); b.route = [Vector3(16, 0, 20.2), Vector3(31.8, 0, 20.2), Vector3(31.8, 0, 7.6), Vector3(31.8, 0, 20.2)]; add_child(b); guards.append(b)
	var looks := [{"coat": "dc4a3a", "hat": "hut", "hatc": "f4e6cb", "skin": "a8694a", "nosec": "9a5038"}, {"coat": "9fd8bd", "hat": "dutt", "hair": "b8503c"}, {"coat": "8cc7e0", "hat": "haar", "hair": "e8c26a", "tie": "dc4a3a", "fat": 1.15}, {"coat": "f2a59b", "hat": "hut", "hatc": "5b3a63", "skin": "d99a72", "nose": 1.5}, {"coat": "5b3a63", "hat": "haar", "hair": "2a2a2a", "skin": "8a563c", "nosec": "7a4630", "scarf": "f0aa28"}]
	for i in 5:
		var f := Figure.make(looks[i]); var n := Vector3(4 + i * 8.5, 0, 27.9 if i % 2 else 19.6); f.position = n; add_child(f); walkers.append({"fig": f, "way": PackedVector3Array(), "wait": randf() * 3, "z": n.z, "scared": false})

func _cars() -> void:
	flee = Car.make("e8574a", "flucht"); flee.g = self; flee.position = CAR; add_child(flee); city.solid(7.2, 21.1, 10.8, 22.9, false)
	for i in 2: var c := Car.make(["f0aa28", "9fd8bd"][i]); c.g = self; c.dir = 1.0 if i else -1.0; c.position = Vector3(30 - i * 24, 0, 25.6 if i else 23.9); c.want = 4.2; add_child(c); cars.append(c)

# ---------- Eingabe ----------
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if state == "titel": start(); return
		match e.physical_keycode:
			KEY_1: arm("dyn")
			KEY_2: arm("wand")
			KEY_3: arm("ente")
			KEY_ESCAPE: armed = ""
			KEY_M: Sfx.toggle()
			KEY_E, KEY_SPACE: var h := nearest_job(); if h.size(): take(h)
	elif e is InputEventMouseMotion and armed != "" and finger < 0 and e.device != InputEvent.DEVICE_ID_EMULATION: _aim(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: zoom = clampf(zoom * (.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.08), .7, 1.7)
	elif e is InputEventScreenTouch:
		if e.pressed: _two[e.index] = e.position
		else: _two.erase(e.index)
		if _two.size() == 2: _pinch = 0; finger = -1; way.clear(); return
		if e.pressed: _press(e.index, e.position)
		elif e.index == finger: _release(e.position)
	elif e is InputEventScreenDrag:
		_two[e.index] = e.position
		if _two.size() == 2:
			var p := _two.values(); var d: float = (p[0] as Vector2).distance_to(p[1]); if _pinch > 0: zoom = clampf(zoom * _pinch / d, .7, 1.7)
			_pinch = d
		elif e.index == finger: aim = e.position; if armed != "": _aim(aim)

func _press(i: int, p: Vector2) -> void:
	if hud.tap(p): return
	if state != "spiel": return
	finger = i; aim = p; hold = 0
	if armed != "": _aim(p); return
	var h := hud.job_at(p)
	if h.size(): take(h); finger = -1; return
	job = {}; work = 0; _steer()

func _release(p: Vector2) -> void:
	finger = -1
	if armed != "" and state == "spiel":
		_aim(p)
		if spot_ok: job = {"id": "setzen", "tool": armed, "stand": spot, "far": 4.0, "time": 0.0}; _walk_to(spot); armed = ""; ghost.visible = false
		else: Sfx.play("klick", 0, .6)

func ground(p: Vector2) -> Vector3:
	var o := cam.project_ray_origin(p); var d := cam.project_ray_normal(p); return o - d * o.y / d.y
func _steer() -> void: var g := ground(aim); g.x = clampf(g.x, .5, 43.5); g.z = clampf(g.z, 1.2, 29.2); _walk_to(g)
func _walk_to(p: Vector3) -> void: way = city.path(me.position, p)

func arm(n: String) -> void:
	if state != "spiel" or tools[n] <= 0: return
	armed = "" if armed == n else n; ghost.visible = false; Sfx.play("klick")
	if armed == "": return
	if n != "wand":
		var k := Kit.new(); if n == "dyn": _dyn_mesh(k)
		else: _duck_mesh(k)
		ghost.mesh = k.mesh()

func _aim(p: Vector2) -> void:
	spot = ground(p); spot.y = 0; spot_ok = false; ghost.visible = true; var m := Kit.material().duplicate() as ShaderMaterial
	if armed == "wand":
		var f := city.fit(spot); spot_ok = f.size() > 0 and _empty(f)
		if f.size(): var k := Kit.new(); _wall_mesh(k, f); ghost.mesh = k.mesh(); var c: Vector2 = (f.a + f.b) * .5; ghost.position = Vector3(c.x, 0, c.y); spot = ghost.position
		else: ghost.position = spot
	else:
		# Dynamit rutscht an die nächste freie Stelle neben der Mauer
		if city.blocked(spot): var q := city.free_near(city.cell(spot)); if q.x >= 0: spot = city.at(q)
		spot_ok = not city.blocked(spot); ghost.position = spot
	m.set_shader_parameter("tint", Color(.75, 1.25, .85) if spot_ok else Color(1.6, .45, .4)); m.set_shader_parameter("glow", .35); ghost.material_override = m

func _empty(f: Dictionary) -> bool:
	var r := Rect2(f.a, f.b - f.a).grow(.3); if r.has_point(Vector2(me.position.x, me.position.z)): return false
	for x in guards: if r.has_point(Vector2(x.position.x, x.position.z)): return false
	return true

# ---------- Aufgaben am Ort ----------
func jobs() -> Array[Dictionary]:
	var o: Array[Dictionary] = []; if state != "spiel": return o
	var p := me.position
	if not flags.has("tuer") and near(DOOR, 11): o.append({"id": "tuer", "at": DOOR + Vector3(0, 1.4, 0), "stand": Vector3(21.25, 0, 5.4 if p.z < 6.3 else 7.1), "far": .7, "time": 2.2, "label": "Schloss knacken", "icon": "dietrich"})
	if not flags.has("tresor") and near(SAFE, 9): o.append({"id": "tresor", "at": SAFE + Vector3(0, 1.4, 0), "stand": Vector3(22.8, 0, 9), "far": .6, "time": 4.5, "label": "Tresor öffnen", "icon": "tresor"})
	if not cam_off and near(BOX, 9): o.append({"id": "schalter", "at": BOX + Vector3(0, 1.8, 0), "stand": Vector3(15.3, 0, 10.4), "far": .6, "time": 1.0, "label": "Kamera ausschalten", "icon": "blitz"})
	if trunk > 0 and bag.is_empty() and near(CAR, 9): o.append({"id": "auto", "at": CAR + Vector3(0, 2.2, 0), "stand": CAR + Vector3(0, 0, -1.6), "far": 1.6, "time": .3, "label": "Abhauen!", "icon": "auto"})
	for g in guards:
		if g.awake() and g.state != "jagd" and near(g.position, 3.4) and absf(angle_difference(g.look, atan2(p.x - g.position.x, p.z - g.position.z))) > 1.5: o.append({"id": "sack", "who": g, "at": g.position + Vector3(0, 2.1, 0), "stand": g.position, "far": .8, "time": 0.0, "label": "Sack überziehen", "icon": "sack"})
	return o
func near(p: Vector3, r: float) -> bool: return Vector2(me.position.x - p.x, me.position.z - p.z).length() < r
func nearest_job() -> Dictionary:
	var b := {}; var bd := 4.5
	for j in jobs(): var d := me.position.distance_to(j.stand); if d < bd: bd = d; b = j
	return b
func take(j: Dictionary) -> void: job = j; work = 0; Sfx.play("klick"); _walk_to(j.stand)

func _finish(j: Dictionary) -> void:
	match str(j.id):
		"tuer":
			flags.tuer = true; city.fill(Vector2(20.5, 6), Vector2(22, 6.5), 0, 0); Sfx.play("auf"); create_tween().tween_property(back_door, "rotation:y", 1.9, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); puff(DOOR, 3)
		"tresor":
			flags.tresor = true; city.fill(Vector2(23.5, 8), Vector2(24, 10), 0, 0); Sfx.play("auf", 3, .8); create_tween().tween_property(vault_door, "rotation:y", -1.75, .9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); hud.say("Offen! Alles, was glänzt, gehört dir.")
		"schalter": cam_off = true; Sfx.play("plopp"); hud.say("Kamera ist blind.")
		"auto": _drive()
		"sack": (j.who as Guard).stun(14, true); Sfx.play("plopp", 0, .7); puff(j.who.position + Vector3(0, 1.2, 0), 4); hud.say("Der sieht erst mal nichts.")
		"setzen": _place(j)

func _place(j: Dictionary) -> void:
	var n: String = j.tool
	if n == "wand":
		var f := city.fit(j.stand); if f.is_empty() or not _empty(f): hud.say("Hier passt die Wand nicht hin."); return
		var k := Kit.new(); _wall_mesh(k, f); var nd := k.node(); var c: Vector2 = (f.a + f.b) * .5; nd.position = Vector3(c.x, 3, c.y); add_child(nd); city.bar(f.a, f.b); city.panels.append({"node": nd, "a": f.a, "b": f.b, "sink": 0.0, "wall": City.RED, "h": 2.0, "mine": true, "hp": 6.4})
		var tw := create_tween(); tw.tween_property(nd, "position:y", 0.0, .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.tween_callback(func() -> void: Sfx.play("wand", 2); puff(nd.position, 6); shake = maxf(shake, .25)); tw.tween_property(nd, "scale", Vector3(1.04, .88, 1.04), .06); tw.tween_property(nd, "scale", Vector3.ONE, .25).set_trans(Tween.TRANS_BACK)
		for g in guards: if g.way.size(): g._go(g.goal)
	elif n == "dyn":
		var k := Kit.new(); _dyn_mesh(k); var nd := k.node(); nd.position = j.stand; nd.material_override = Kit.material().duplicate(); add_child(nd); ducks.append({"dyn": true, "node": nd, "t": 2.6}); Sfx.play("klick"); hud.say("Weg da!")
	else:
		var k := Kit.new(); _duck_mesh(k); var nd := k.node(); nd.position = j.stand; nd.rotation.y = randf() * TAU; add_child(nd); ducks.append({"dyn": false, "node": nd, "t": 8.0, "q": .2})
	tools[n] -= 1

func _wall_mesh(k: Kit, f: Dictionary) -> void:
	var s: Vector2 = f.b - f.a; var l: float = maxf(s.x, s.y); var b := Basis.IDENTITY if f.x else Basis(Vector3.UP, PI / 2)
	k.box(b * Vector3(0, 1.05, 0), Vector3(l - .06, 1.9, .26), Kit.col(City.RED, .6), .09, 2, b); k.box(b * Vector3(0, 1.05, 0), Vector3(l - .5, 1.35, .32), Kit.col("f5877a", .6), .06, 1, b)
	var m := maxi(1, roundi(l)); for i in m: k.box(b * Vector3((i + .5) * l / m - l / 2, 1.05, 0), Vector3(.22, 1.5, .36), Kit.col(City.CREAM, .6), .05, 1, b * Basis(Vector3.BACK, .6))
	for x: float in [-l / 2 + .25, l / 2 - .25]: k.box(b * Vector3(x, .1, 0), Vector3(.3, .2, .6), Kit.col(City.INK, .5), .07, 1, b)
func _dyn_mesh(k: Kit) -> void:
	for a: Vector2 in [Vector2(-.12, 0), Vector2(.12, 0), Vector2(0, .2)]: k.cyl(Vector3(a.x, .12 + a.y, -.35), .12, .7, Kit.col(City.RED, .6), 12, Basis(Vector3.RIGHT, PI / 2))
	k.box(Vector3(0, .2, 0), Vector3(.52, .5, .12), Kit.col(City.INK, .5), .08, 1); k.box(Vector3(0, .5, 0), Vector3(.3, .16, .26), Kit.col(City.MUST, .8), .05); k.lathe(Vector3(0, .55, 0), [[.02, 0], [.02, .22]], Kit.col(City.CREAM), 6); k.ball(Vector3(0, .8, 0), Vector3.ONE * .06, Kit.col("ffdf7a", .9), 8)
func _duck_mesh(k: Kit) -> void:
	var y := Kit.col("ffcf3f", .7); k.ball(Vector3(0, .3, 0), Vector3(.25, .23, .34), y, 14); k.ball(Vector3(0, .62, .16), Vector3(.18, .18, .18), y, 14); k.box(Vector3(0, .58, .38), Vector3(.18, .06, .18), Kit.col("f07a28", .6), .03, 2); k.ball(Vector3(0, .42, -.34), Vector3(.1, .1, .14), y, 8, Basis(Vector3.RIGHT, .6))
	for s: float in [-1, 1]: k.ball(Vector3(s * .1, .68, .3), Vector3.ONE * .035, Kit.col(City.INK, .9), 7); k.ball(Vector3(s * .25, .32, -.03), Vector3(.05, .13, .2), Kit.col("f2b92a", .6), 8); k.ball(Vector3(s * .12, .05, .08), Vector3(.09, .05, .14), Kit.col("f07a28", .6), 8)
	k.lathe(Vector3(0, .5, -.1), [[.03, 0], [.03, .2]], Kit.col("a9b6c4", .9), 6); k.box(Vector3(0, .76, -.1), Vector3(.32, .16, .05), Kit.col("a9b6c4", .9), .06, 2)

# ---------- Ablauf ----------
func shady() -> bool: return alarm or bag.size() > 0 or (work > 0 and job.get("id", "") != "auto") or FORBID.has_point(Vector2(me.position.x, me.position.z)) or armed == "dyn" and false
func raise(_c: bool, _p: Vector3) -> void:
	last_seen = me.position; seen = .6
	if alarm: return
	alarm = true; alarm_t = 0; Sfx.song("jagd"); Sfx.loop("glocke", true, -20); hud.say("Alarm! Die Polizei ist unterwegs.")
	for w in walkers: w.scared = true

func grab(dt: float) -> void: _grab = true; caught += dt * .42; fig.dizzy = false

func boom(p: Vector3) -> void:
	Sfx.play("bumm", 5); shake = 1.2; puff(p, 14, 1.6)
	for e in city.blast(p, 2.0): _debris(e, p)
	if DOOR.distance_to(p) < 2.2 and not flags.has("tuer"): flags.tuer = true; back_door.visible = false; city.fill(Vector2(20.5, 6), Vector2(22, 6.5), 0, 0)
	if Vector3(24, 0, 9).distance_to(p) < 2.2 and not flags.has("tresor"): flags.tresor = true; vault_door.visible = false; city.fill(Vector2(23.5, 8), Vector2(24, 10), 0, 0)
	if lens.position.distance_to(p) < 3: cam_off = true; lens.visible = false
	for g in guards: if g.position.distance_to(p) < 3.2: g.stun(8)
	if near(p, 2.8): knocked = 1.3; way.clear(); job = {}; _drop()
	raise(false, p); last_seen = p
	for g in guards: if g.awake(): g.hear(p); g.state = "jagd"; g._go(p)

func _drop() -> void:
	for i in bag: var l := loot[i]; l.node.reparent(self); l.node.position = Vector3(me.position.x + randf_range(-1, 1), 0, me.position.z + randf_range(-1, 1)); l.node.scale = Vector3.ONE; l.at = l.node.position; l.erase("mine"); l.cool = 1.5
	bag.clear()

func shatter(e: Dictionary, from: Vector3) -> void: city.remove(e); _debris(e, from); Sfx.play("wand", 4, .8)
func _debris(e: Dictionary, p: Vector3) -> void:
	var c := Vector3((e.a.x + e.b.x) * .5, 0, (e.a.y + e.b.y) * .5); var s: Vector2 = e.b - e.a
	for i in 9:
		var k := Kit.new(); var z := randf_range(.22, .55); k.box(Vector3.ZERO, Vector3(z, z * randf_range(.6, 1), z * .8), Kit.col(e.wall if i % 3 else City.TEAL, .3), .08, 2); var n := k.node(); n.position = c + Vector3(randf_range(-.5, .5) * s.x, randf_range(.3, e.h), randf_range(-.5, .5) * s.y); add_child(n)
		var d := n.position - p; d.y = 0; bits.append({"node": n, "v": d.normalized() * randf_range(3, 8) + Vector3(0, randf_range(3, 8), 0), "s": Vector3(randf(), randf(), randf()) * 9, "t": 4.5})
func puff(p: Vector3, n: int, s := 1.0) -> void:
	for i in n:
		var k := Kit.new(); k.ball(Vector3.ZERO, Vector3.ONE * randf_range(.18, .42) * s, Kit.col("fff4de" if i % 3 else "f3d9b0", .05), 8); var nd := k.node(false); nd.position = p + Vector3(randf_range(-.6, .6), randf_range(.1, .7), randf_range(-.6, .6)) * s; add_child(nd)
		var tw := create_tween().set_parallel(); tw.tween_property(nd, "position", nd.position + Vector3(randf_range(-1, 1), randf_range(.6, 1.8), randf_range(-1, 1)) * s, .8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(nd, "scale", Vector3.ONE * .01, .8).set_ease(Tween.EASE_IN); tw.chain().tween_callback(nd.queue_free)

func carried() -> int:
	var s := 0
	for i in bag: s += int(loot[i].worth)
	return s

func _process(dt: float) -> void:
	t += dt; _measure(); dt = minf(dt, .05)
	if state == "spiel": _play(dt)
	else: fig.speed = 0
	_walkers(dt); _traffic(dt); _things(dt); _camera(dt); seen = maxf(0, seen - dt)
	hud.queue_redraw()

func _play(dt: float) -> void:
	clock += dt; var sp := 0.0; knocked = maxf(0, knocked - dt); fig.dizzy = knocked > 0
	var v := Input.get_vector("links", "rechts", "hoch", "runter"); var top := 3.9 * maxf(.62, 1 - bag.size() * .06)
	if finger >= 0 and armed == "":
		hold += dt
		if hold > .12: hold = .02; _steer()
	if knocked > 0: pass
	elif v.length() > .1:
		way.clear(); job = {}; work = 0; v = v.rotated(-YAW); sp = top * minf(1, v.length()); var d := Vector3(v.x, 0, v.y).normalized() * sp * dt; var p := me.position
		for ax: Vector3 in [Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
			var q := p + ax; var r := ax.normalized() * .24; var o := Vector3(r.z, 0, r.x)
			if ax.length() > 0 and not city.blocked(q + r + o) and not city.blocked(q + r - o): p = q
		me.position = p; fig.face = atan2(v.x, v.y)
	elif way.size():
		var d := way[0] - me.position; d.y = 0; var l := d.length()
		if l < .08: way.remove_at(0)
		else:
			sp = top; var q := me.position + d / l * minf(l, sp * dt)
			if city.blocked(q) and not city.blocked(me.position): _walk_to(way[-1])
			else: me.position = q; fig.face = atan2(d.x, d.z)
	# Aufgabe erledigen, sobald wir nah genug sind
	if job.size() and knocked <= 0:
		if job.id == "sack":
			var w: Guard = job.who
			if not is_instance_valid(w) or not w.awake() or w.state == "jagd": job = {}; way.clear()
			else: job.stand = w.position; if way.is_empty() or way[-1].distance_to(w.position) > .5: _walk_to(w.position)
	if job.size() and knocked <= 0:
		if near(job.stand, job.far):
			way.clear(); sp = 0; work += dt; if job.has("at"): fig.face = atan2(job.at.x - me.position.x, job.at.z - me.position.z)
			if job.time > 1 and int(work * 3) != int((work - dt) * 3): Sfx.play("klick", -8, 1.4)
			if work >= job.time: var j := job; job = {}; work = 0; _finish(j)
		elif way.is_empty():
			if job.get("tries", 0) > 1: job = {}
			else: job.tries = job.get("tries", 0) + 1; _walk_to(job.stand)
	var st := fig.t; fig.speed = sp; fig.work = work; fig.hurry = alarm and bag.is_empty()
	if sp > 0 and int(st / PI) != int((st - dt * 13) / PI): Sfx.play("schritt", -10)
	# Beute einsammeln
	for i in loot.size():
		var l := loot[i]; l.cool = maxf(0, l.get("cool", 0.0) - dt)
		if l.has("mine") or l.cool > 0 or not near(l.at, .95): continue
		if bag.size() >= CAP: hud.full = 1.0; continue
		if not city.clear(me.position, l.at): continue
		l.mine = true; bag.append(i); Sfx.play("beute", 0, 1 + bag.size() * .05); var n: Node3D = l.node; n.reparent(fig.pack); var h := .0 + (bag.size() - 1) * .42; var tw := create_tween().set_parallel(); tw.tween_property(n, "position", Vector3(0, h, 0), .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(n, "scale", Vector3.ONE * .82, .28); tw.tween_property(n, "rotation", Vector3(0, PI, 0), .28)
	# Ins Auto werfen
	if bag.size() and near(CAR, 2.7):
		flags.wurf = float(flags.get("wurf", 0.0)) - dt
		if flags.wurf <= 0:
			flags.wurf = .16; var l := loot[bag.pop_back()]; trunk += int(l.worth); var n: Node3D = l.node; n.reparent(self); Sfx.play("plopp", 0, 1.1)
			var tw := create_tween(); var a := n.position; tw.tween_method(func(k: float) -> void: n.position = a.lerp(CAR + Vector3(-1.1, .9, 0), k) + Vector3(0, sin(k * PI) * 1.6, 0); n.scale = Vector3.ONE * (1 - k * .6), 0.0, 1.0, .35); tw.tween_callback(func() -> void: n.queue_free(); flee.hull.position.y = -.08)
			if bag.is_empty(): hud.say("Noch eine Runde? Oder abhauen!" if left() else "Leer geräumt! Nichts wie weg.")
	city.want_open = Rect2(14, 6, 16, 12).grow(2.6 if not city.want_open else 5.5).has_point(Vector2(me.position.x, me.position.z))
	if city.want_open and not flags.has("deckel"): flags.deckel = true
	if city.open > 0 and not flags.has("dk"): flags.dk = true; Sfx.play("deckel", 2)
	elif city.open == 0: flags.erase("dk")
	# Kamera an der Wand
	lens.look = .75 + sin(t * .7) * .75; lens.get_node("Kopf").rotation.y = lens.look
	if cam_off: lens.cone.visible = false; lens.sus = 0
	else:
		lens._cone(); lens.cone.visible = city.open > .5
		if lens.sees_player() and not alarm and shady():
			lens.sus += dt * 1.1
			if lens.sus >= 1: raise(false, me.position)
		else: lens.sus = maxf(0, lens.sus - dt * .5)
	# Alarm: Polizei kommt in Wellen
	if alarm:
		alarm_t += dt; Sfx.loop("glocke", alarm_t < 12, -20)
		if alarm_t > [12.0, 34.0, 60.0, 90.0, 9999.0][mini(waves, 4)]: _police()
	Sfx.loop("sirene", police.size() > 0 and fmod(alarm_t, 22) < 11, -22)
	if not _grab: caught = maxf(0, caught - dt * .6)
	_grab = false
	if caught >= 1: finish(false)

func left() -> int:
	var n := 0
	for l in loot: if not l.has("mine"): n += 1
	return n

func _police() -> void:
	waves += 1; var c := Car.make(City.CREAM, "polizei"); c.g = self; var right := waves % 2 == 1; c.dir = -1.0 if right else 1.0; c.position = Vector3(47 if right else -3, 0, 23.8 if right else 25.6); c.want = 11; c.speed = 11; add_child(c); police.append(c); c.set_meta("halt", 31.0 + waves if right else 15.0)

func _drive() -> void:
	state = "flucht"; me.visible = false; flee.want = 13; Sfx.play("motor", 4); flags.fahrt = 0.0; Sfx.play("beute"); puff(CAR + Vector3(-1.8, .3, 0), 6)

func finish(won: bool) -> void:
	state = "ende"; flags.sieg = won; Sfx.loop("glocke", false); Sfx.loop("sirene", false); Sfx.song(""); Sfx.play("sieg" if won else "pech"); hud.end_t = 0

func _walkers(dt: float) -> void:
	for w in walkers.duplicate():
		var f: Figure = w.fig; var sp := 0.0
		if w.way.is_empty():
			w.wait -= dt
			if w.scared and f.position.x > 1.5 and f.position.x < 42.5: w.way = city.path(f.position, Vector3(1 if f.position.x < 22 else 43, 0, w.z))
			elif w.scared: f.visible = false; walkers.erase(w); continue
			elif w.wait <= 0: w.wait = randf_range(1, 5); w.way = city.path(f.position, Vector3(randf_range(2, 42), 0, w.z + randf_range(-.4, .4)))
		else:
			if w.scared and not w.has("los"): w.los = true; w.way = PackedVector3Array(); continue
			var way2: PackedVector3Array = w.way; var d := way2[0] - f.position; d.y = 0
			if d.length() < .1: way2.remove_at(0); w.way = way2
			else: sp = 3.4 if w.scared else 1.25; f.position += d.normalized() * minf(d.length(), sp * dt); f.face = atan2(d.x, d.z)
		f.speed = sp; f.hurry = w.scared

func _traffic(dt: float) -> void:
	for c in cars:
		var stop := alarm and absf(c.position.x) > 100
		var folk: Array[Vector3] = [me.position]; for g in guards: folk.append(g.position)
		for p in folk + police.map(func(x: Car) -> Vector3: return x.position) as Array:
			var d: Vector3 = p - c.position; if d.x * c.dir > 0 and d.x * c.dir < 4.2 and absf(d.z) < 1.4: stop = true
		c.want = 0.0 if stop else 4.2
		if c.position.x * c.dir > (47 if c.dir > 0 else 3): c.position.x = -4 if c.dir > 0 else 48; c.visible = not alarm
	for c in police:
		var h: float = c.get_meta("halt"); var gap := (h - c.position.x) * c.dir
		if state == "flucht": c.want = 9; c.dir = 1; continue
		c.want = 11.0 if gap > 7 else maxf(1.2, gap * 1.4) if gap > .3 else 0.0
		if gap <= .3 and not c.has_meta("leer"):
			c.set_meta("leer", true); city.solid(c.position.x - 1.8, c.position.z - .9, c.position.x + 1.8, c.position.z + .9, false)
			for i in 2:
				var g := Guard.new(); g.g = self; g.cop = true; g.position = Vector3(c.position.x + (i - .5) * 1.6, 0, c.position.z - 1.5); add_child(g); guards.append(g); g.state = "jagd"; g._go(last_seen)
	if state == "flucht":
		flags.fahrt += dt; me.position = flee.position
		flee.position.z = lerpf(flee.position.z, 25.0, 1 - exp(-1.5 * dt))
		if flags.fahrt > 2.6: finish(true)

func _things(dt: float) -> void:
	for d in ducks.duplicate():
		var n: Node3D = d.node; d.t -= dt
		if d.dyn:
			n.scale = Vector3.ONE * (1 + .12 * maxf(0, sin(d.t * d.t * 6))); (n.material_override as ShaderMaterial).set_shader_parameter("glow", .8 if fmod(d.t, .4) < .15 else 0.0)
			if int(d.t * 4) != int((d.t + dt) * 4): Sfx.play("klick", -4, 1.8)
			if d.t <= 0: ducks.erase(d); n.queue_free(); boom(n.position)
		else:
			d.q -= dt; var f := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)); var q := n.position + f * dt * .9; q.y = 0
			if city.blocked(q + f * .3): n.rotation.y += 2.1
			else: n.position = Vector3(q.x, absf(sin(d.t * 9)) * .09, q.z)
			n.rotation.z = sin(d.t * 9) * .16
			if d.q <= 0 and d.t > .5:
				d.q = 1.3; Sfx.play("ente", 1); hud.ring(n.position)
				for g in guards: if g.position.distance_to(n.position) < 14 and not (g.state == "jagd" and g._lost < .4): g.hear(n.position)
			if d.t <= 0: ducks.erase(d); puff(n.position, 4); n.queue_free()
	for b in bits.duplicate():
		var n: Node3D = b.node; b.t -= dt
		if n.position.y > .14 or b.v.y > 0: b.v.y -= 20 * dt; n.position += b.v * dt; n.rotation += b.s * dt
		if n.position.y < .14 and b.v.y < 0: n.position.y = .14; b.v = Vector3(b.v.x * .5, -b.v.y * .35 if b.v.y < -2 else 0.0, b.v.z * .5); b.s *= .4
		if b.t < .6: n.scale = Vector3.ONE * maxf(.01, b.t / .6)
		if b.t <= 0: bits.erase(b); n.queue_free()
	for l in loot:
		if l.has("mine") or not is_instance_valid(l.node): continue
		l.node.position.y = absf(sin(t * 2 + l.at.x)) * .08 if city.open > .5 else 0.0

const YAW := .35
const PITCH := .87
func _camera(dt: float) -> void:
	var a := get_viewport().get_visible_rect().size.aspect(); var goal := me.position + Vector3(0, .6, 0); var d := 33.0 * zoom * (1.12 if alarm else 1.0); var yaw := YAW; var pit := PITCH
	if a < 1: d *= 1.35
	if state == "titel": goal = Vector3(19.5 if a > 1 else 22.0, 0, 15); d = 58.0 if a > 1 else 88.0; yaw = .42 + sin(t * .15) * .16; pit = .78
	elif state == "ende": d *= 1.1
	else:
		# In der Bank den ganzen Raum zeigen
		if city.want_open: goal = goal.lerp(Vector3(22, 0, 12), .28); d *= 1.08
	if state in ["flucht", "ende"]: goal.x = clampf(goal.x, 8, 33)
	view = view.lerp(goal, 1 - exp(-(4.5 if state != "titel" else 2.0) * dt)); dist = lerpf(dist, d, 1 - exp(-2.6 * dt)); shake = maxf(0, shake - dt * 1.6)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pit); cam.basis = b; cam.position = view + b.z * dist + b * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * .22
	sun.directional_shadow_max_distance = dist + 26

# ---------- Leistung ----------
const NOSH := .6
const LV := [[4.0, true, true], [1.5, true, true], [1.1, true, false], [.8, true, false], [.8, false, false], [.5, false, false]]
func _scale3d() -> void: var s := get_window().size; get_viewport().scaling_3d_scale = clampf(sqrt(float(LV[level][0]) * 1e6 / maxf(1, s.x * s.y)), .3, 1)
func _level(i: int) -> void:
	level = clampi(i, 0, LV.size() - 1); sun.shadow_enabled = LV[level][1]; Kit.material().set_shader_parameter("g_day", .085 if LV[level][1] else NOSH); tilt.visible = LV[level][2]; _scale3d(); _fps.clear(); _ft = -1.0
func _measure() -> void:
	var n := Time.get_ticks_usec(); var ms := (n - _fl) / 1000.0; _fl = n
	if ms > 1000 or state == "titel" or "--test" in OS.get_cmdline_user_args(): return
	_ft += ms / 1000; if _ft < 0: return
	_fps.append(ms)
	if _ft < 2.5: return
	var f := _fps.size() / _ft; _fps.clear(); _ft = 0
	if f < 45 and level < LV.size() - 1 and not (f > 28.5 and f < 31.5 and level >= 3): _level(level + 1)
