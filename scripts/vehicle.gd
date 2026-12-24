class_name Vehicle
extends Node3D
## Auto: geparkt, im Verkehr oder vom Spieler gefahren. Die Farbe bestimmt den Schlüssel.
const COL := {"rot": "d8432f", "blau": "2a73c4", "gelb": "f2b11d", "gruen": "3a9a5b"}
const KINDS := {"kleinwagen": {"name": "Kleinwagen", "max": 12.5, "acc": 7.0}, "pritsche": {"name": "Pritschenwagen", "max": 11.0, "acc": 6.0}, "mischer": {"name": "Betonmischer", "max": 9.0, "acc": 4.5}, "transporter": {"name": "Transporter", "max": 11.0, "acc": 5.5}, "polizei": {"name": "Streifenwagen", "max": 13.5, "acc": 8.0}}
const HW := .86
const HGT := 1.45
var game: Main
var kind := "kleinwagen"
var color := "rot"
var rec: Dictionary = {}          # Eintrag in der Fahrzeugliste, leer bei Verkehr
var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
var yaw := 0.0
var speed := 0.0
var hp := 1
var rider: Player = null
var ai := false
var dir := 0
var cop := false
var race := false
var hold := false
var deployed := 0
var _blink: Array[MeshInstance3D] = []
var corner := Vector2i.ZERO
var way: Array[Vector3] = []
var mat := Toon.mat()
var wheels: Array[Node3D] = []
var drum: Node3D
var driver: Node3D
var _steer := 0.0
var _smooth := 0.0
var _stuck := 0.0
var _horn := 0.0
var _hum := 0.0
var _mix := 25.0
var _lean := 0.0
var _hit := 0.0

func heading() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func title() -> String: return "Streifenwagen" if cop or kind == "polizei" else "%s %s" % [{"rot": "Roter", "blau": "Blauer", "gelb": "Gelber", "gruen": "Grüner"}[color], KINDS[kind].name]

func repaint(c: String) -> void:
	color = c
	if rec.size(): rec["color"] = c
	for n in get_children(): n.queue_free()
	wheels.clear(); drum = null; _blink.clear(); _build()

func _ready() -> void: _build()

func _build() -> void:
	var c: String = COL[color]; var dk := Color(c).darkened(.28).to_html(false); var G := "24405a"; var D := "24272e"; var W := "f7f5ee"
	var p: Array = []
	if kind == "polizei": c = "f7f5ee"
	match kind:
		"kleinwagen", "polizei":
			p = [["b", Vector3(0, .62, 0), Vector3(1.6, .46, 3.0), c], ["b", Vector3(0, .42, 0), Vector3(1.64, .14, 3.1), D], ["b", Vector3(0, 1.42, .25), Vector3(1.34, .08, 1.5), c],
				["b", Vector3(-.64, 1.12, -.48), Vector3(.07, .58, .1), c, Vector3(-18, 0, 0)], ["b", Vector3(.64, 1.12, -.48), Vector3(.07, .58, .1), c, Vector3(-18, 0, 0)], ["b", Vector3(0, 1.12, .98), Vector3(1.34, .56, .08), c], ["b", Vector3(0, 1.18, 1.025), Vector3(1.05, .34, .02), G],
				["b", Vector3(-.64, 1.12, .3), Vector3(.07, .58, .1), c], ["b", Vector3(.64, 1.12, .3), Vector3(.07, .58, .1), c], ["b", Vector3(0, .8, .7), Vector3(1.2, .5, .3), D]]
		"pritsche":
			p = [["b", Vector3(0, .55, 0), Vector3(1.66, .24, 3.7), D], ["b", Vector3(0, .95, -1.15), Vector3(1.6, .6, 1.3), c], ["b", Vector3(0, 1.72, -.95), Vector3(1.5, .08, 1.0), c], ["b", Vector3(-.7, 1.45, -1.38), Vector3(.07, .5, .08), c], ["b", Vector3(.7, 1.45, -1.38), Vector3(.07, .5, .08), c], ["b", Vector3(0, 1.45, -.5), Vector3(1.5, .5, .08), c], ["b", Vector3(0, 1.45, -.455), Vector3(1.0, .3, .02), G],
				["b", Vector3(0, .72, .75), Vector3(1.62, .1, 2.2), "a86f38"], ["b", Vector3(-.8, .93, .75), Vector3(.06, .34, 2.2), dk], ["b", Vector3(.8, .93, .75), Vector3(.06, .34, 2.2), dk], ["b", Vector3(0, .93, 1.84), Vector3(1.62, .34, .06), dk], ["b", Vector3(-.3, .9, .9), Vector3(.5, .26, 1.6), "d39a55"], ["b", Vector3(.4, .92, .4), Vector3(.5, .3, .5), "8c99a5"]]
		"transporter":
			p = [["b", Vector3(0, .45, 0), Vector3(1.66, .18, 3.6), D], ["b", Vector3(0, 1.15, .45), Vector3(1.62, 1.3, 2.6), c], ["b", Vector3(0, 1.0, .45), Vector3(1.64, .24, 2.62), W], ["b", Vector3(0, .8, -1.25), Vector3(1.6, .56, .9), c], ["b", Vector3(0, 1.78, -.95), Vector3(1.58, .08, .5), c], ["b", Vector3(-.72, 1.4, -1.12), Vector3(.07, .74, .08), c, Vector3(-14, 0, 0)], ["b", Vector3(.72, 1.4, -1.12), Vector3(.07, .74, .08), c, Vector3(-14, 0, 0)], ["b", Vector3(0, 1.2, 1.77), Vector3(1.2, .5, .02), G]]
		"mischer":
			p = [["b", Vector3(0, .6, .1), Vector3(1.6, .26, 3.9), D], ["b", Vector3(0, 1.05, -1.4), Vector3(1.6, .7, 1.0), c], ["b", Vector3(0, 1.98, -1.25), Vector3(1.56, .08, .9), c], ["b", Vector3(-.72, 1.66, -1.72), Vector3(.07, .6, .08), c], ["b", Vector3(.72, 1.66, -1.72), Vector3(.07, .6, .08), c], ["b", Vector3(0, 1.66, -.86), Vector3(1.56, .6, .08), c], ["b", Vector3(0, 1.0, .1), Vector3(.9, .6, .2), dk], ["b", Vector3(0, .95, 1.5), Vector3(.9, .5, .2), dk], ["b", Vector3(0, 1.1, 2.05), Vector3(.4, .1, .6), "8c99a5", Vector3(35, 0, 0)]]
	if kind == "polizei": p.append_array([["b", Vector3(0, .66, 0), Vector3(1.63, .2, 3.02), "24509c"], ["b", Vector3(0, 1.5, .1), Vector3(1.0, .08, .3), "24272e"]])
	var small := kind in ["kleinwagen", "polizei"]
	var fz: float = {"polizei": -1.52, "kleinwagen": -1.5, "pritsche": -1.82, "transporter": -1.72, "mischer": -1.92}[kind]; var ly := .7 if small else .85; var bz: float = {"polizei": 1.52, "kleinwagen": 1.5, "pritsche": 1.88, "transporter": 1.78, "mischer": 2.06}[kind]
	for x: float in [-.56, .56]: p.append(["b", Vector3(x, ly, fz), Vector3(.3, .2, .04), "fff3c4", Vector3.ZERO, true]); p.append(["b", Vector3(x * 1.1, ly, bz), Vector3(.22, .16, .04), "ff4030", Vector3.ZERO, true])
	p.append(["b", Vector3(0, ly - .22, fz - .01), Vector3(.7, .1, .04), W]); p.append(["b", Vector3(0, .42, fz), Vector3(1.6, .16, .12), "5d6670"]); p.append(["b", Vector3(-.35, .9 if small else 1.2, -.3 if small else fz + .75), Vector3(.36, .36, .05), D, Vector3(25, 0, 0)])
	Toon.node(p, mat, self)
	if kind == "polizei":
		for x: float in [-.28, .28]: _blink.append(Toon.node([["b", Vector3.ZERO, Vector3(.4, .14, .24), "3f8bff", Vector3.ZERO, true]], mat, self, Vector3(x, 1.6, .1)))
	if kind == "mischer":
		drum = Node3D.new(); drum.position = Vector3(0, 1.55, .75); drum.rotation.x = -.18; add_child(drum)
		var dm := Toon.node([["c", Vector3.ZERO, Vector3(.8, 1.9, 1.3), "c9d3d8", Vector3(90, 0, 0)], ["b", Vector3(0, .5, 0), Vector3(.2, .1, 1.5), c, Vector3(0, 25, 0)], ["b", Vector3(0, -.5, 0), Vector3(.2, .1, 1.5), c, Vector3(0, -25, 0)]], mat, drum); dm.name = "m"
	var wz: float = {"polizei": .95, "kleinwagen": .95, "pritsche": 1.2, "transporter": 1.15, "mischer": 1.3}[kind]
	for x: float in [-.74, .74]:
		for z: float in [-wz, wz]:
			var piv := Node3D.new(); piv.position = Vector3(x, .34, z); add_child(piv)
			var w := Toon.node([["c", Vector3.ZERO, Vector3(.68, .26, .68), "1f2228", Vector3(0, 0, 90)], ["c", Vector3.ZERO, Vector3(.34, .28, .34), "c9d3d8", Vector3(0, 0, 90)], ["b", Vector3.ZERO, Vector3(.285, .3, .07), "5d6670"]], mat, piv); w.name = "r"; w.visibility_range_end = 48; wheels.append(piv)
	driver = Node3D.new(); add_child(driver); driver.position = Vector3(-.34, .28 if small else .55, {"polizei": .22, "kleinwagen": .22, "pritsche": -.85, "transporter": -.85, "mischer": -1.25}[kind])
	var l := {"skin": Person.SKIN.pick_random(), "shirt": Person.SHIRT.pick_random(), "hair": Person.HAIR.pick_random()}
	if not ai: l = game.player.style()
	if cop: l = {"skin": Person.SKIN.pick_random(), "shirt": "24509c", "hair": "1b2f55"}
	Toon.node([["b", Vector3(0, .5, 0), Vector3(.42, .5, .26), l.shirt], ["b", Vector3(0, .9, 0), Vector3(.28, .28, .28), l.skin], ["b", Vector3(0, 1.06, .01), Vector3(.31, .1, .31), l.hair], ["b", Vector3(-.17, .6, -.2), Vector3(.1, .1, .36), l.shirt], ["b", Vector3(.17, .6, -.2), Vector3(.1, .1, .36), l.shirt]], mat, driver)
	_view(0)

## Rechnet im Bildtakt. Was weit weg ist, kommt nur jedes dritte Bild dran
var _acc := 0.0
var _slot := randi() % 3
func _process(dt: float) -> void:
	if not (game.active and not game.paused): return
	_acc += dt
	if (Engine.get_process_frames() + _slot) % 3 != 0 and rider == null and not cop and (body.pos as Vector3).distance_squared_to(game.player.pos()) > 34.0 * 34.0: return
	var n := clampi(ceili(_acc / .034), 1, 5); var d := minf(_acc / n, .04); _acc = 0
	for i in n:
		if not is_queued_for_deletion(): _tick(d)

func _tick(dt: float) -> void:
	if not game.active or game.paused: return
	var p: Vector3 = body.pos
	_horn -= dt; _hum -= dt; _hit -= dt
	if not game.world.is_loaded(floori(p.x), floori(p.z)): return
	if ai:
		if hold: speed = 0
		elif cop and game.police.stars > 0: _chase(dt)
		else: _drive_ai(dt)
	elif not rider:
		speed = move_toward(speed, 0, dt * 9)
		if absf(speed) > .05 or not body.on_floor: _step(dt)
	if kind == "mischer" and not rec.is_empty() and rec.get("mine", false) and p.distance_to(game.player.pos()) < 14:
		_mix -= dt
		if _mix < 0: _mix = 25.0; game.fx.drop(p + heading() * -2.6 + Vector3(0, 1.2, 0), DB.id("betonsack"), 1); Sfx.at("platsch", p, .8)
	if absf(speed) > 1 and _hum < 0:
		_hum = .85; Sfx.at("brumm", p, .5 if rider else .28, .9 + absf(speed) * .06)
	_view(dt)

func _step(dt: float) -> void:
	var v: Vector3 = body.vel; var h := heading()
	v.x = h.x * speed; v.z = h.z * speed; v.y = maxf(v.y - 24 * dt, -30)
	if game.world.gb(floori(body.pos.x), floori(body.pos.y + .5), floori(body.pos.z)) == 56: v.y = 1.5; speed *= exp(-2 * dt)
	body.vel = v
	game.world.move_body(body, HW, HGT, dt, true)
	_smooth += body.stepped
	if body.hit_wall and absf(speed) > 1:
		if absf(speed) > 5 and _hit < 0 and rider: _hit = .6; Sfx.at("weg_metall", body.pos, .8); rider._shake = .6
		speed *= -.18 if absf(speed) > 5 else .3

func drive(i: Vector2, brake: bool, dt: float) -> void:
	var k: Dictionary = KINDS[kind]
	var want := -i.y * float(k.max); if want < 0: want *= .45
	if brake: want = 0
	var ahead := body.pos + heading() * signf(speed) * 9 as Vector3
	if not game.world.is_loaded(floori(ahead.x), floori(ahead.z)): want = 0; speed = move_toward(speed, 0, dt * 30)
	speed = move_toward(speed, want, dt * (k.acc if absf(want) > absf(speed) and signf(want) == signf(speed) or speed == 0 else 13.0 if i.y != 0 or brake else 4.0))
	_steer = lerpf(_steer, i.x, 1 - exp(-7 * dt))
	var turn := _steer * clampf(speed / 4.0, -1, 1) * (2.1 - absf(speed) * .07) * dt
	yaw -= turn; rider.yaw -= turn
	_step(dt)
	for m: Machine in game.machines.all():
		if not m.hacked and absf(speed) > 4 and _hit < 0 and m.body.pos.distance_to(body.pos + heading() * signf(speed) * 1.4) < 2.0: _hit = .7; m.damage(6, body.pos); speed *= .4
	for c: Vehicle in game.traffic.cars():
		if c != self and c.ai and c.body.pos.distance_to(body.pos + heading() * signf(speed)) < 2.6 and absf(speed) > 2 and _hit < 0: _hit = 1.0; speed *= -.3; c.honk()

## Streife jagt: erst über die Straßen, in Sichtweite direkt
func _chase(dt: float) -> void:
	var p: Vector3 = body.pos; var pol: Police = game.police; var g: Vector3 = pol.goal(); var to: Vector3 = g - p; to.y = 0; var d: float = to.length()
	var foot := game.player.riding == null
	if d < 13 and foot and deployed < 2:
		speed = move_toward(speed, 0, dt * 14); _step(dt)
		if absf(speed) < 1:
			for s: float in [-1.6, 1.6]:
				var q := p + Vector3(cos(yaw), 0, -sin(yaw)) * s + Vector3(0, .05, 0)
				if game.world.box_hits(q, Person.HW, Person.H): continue
				var o := Person.make(game, q, "Polizei", true, People.COP_LOOK); o.job = "cop"; o.home = p; game.people.add_child(o)
			deployed = 2
		return
	if deployed >= 2 and foot and d < 20: speed = move_toward(speed, 0, dt * 9); _step(dt); return
	if not foot: deployed = 0
	var direct: bool = d < 30 and game.world.sees(p + Vector3(0, 1.2, 0), g + Vector3(0, 1.2, 0))
	var aim: Vector3 = g; var want := 11.0
	if direct:
		way.clear()
		if not foot: want = 13.0 if d > 7 else maxf(4, absf(game.player.riding.speed) + 1.5 if game.player.riding is Vehicle else 5.0)
	else:
		if way.is_empty():
			# An der letzten Ecke weiter in Richtung Ziel
			var k := Vector2i(roundi((p.x - 3.5) / 32), roundi((p.z - 3.5) / 32)); var at := Vector3(k.x * 32 + 3.5, 41, k.y * 32 + 3.5)
			if at.distance_to(p) > 6: way.append(at)
			else:
				var gen := game.world.gen; var best := INF; var bd := 0
				for e in 4:
					var nx := k + DV[e]
					if gen.biome(nx) == "wild": continue
					var c := Vector3(nx.x * 32 + 3.5, 41, nx.y * 32 + 3.5).distance_to(g) + (14.0 if e == (dir ^ 1) else 0.0)
					if c < best: best = c; bd = e
				dir = bd; corner = k + DV[bd]; way.append(lane(corner, dir, dir))
		aim = way[0]; to = aim - p; to.y = 0
		if to.length() < 4: way.pop_front()
	var diff := angle_difference(yaw, atan2(-to.x, -to.z))
	yaw += clampf(diff, -2.7 * dt, 2.7 * dt); _steer = lerpf(_steer, clampf(-diff * 2, -1, 1), 1 - exp(-6 * dt))
	want *= clampf(cos(diff) + .15, .3, 1)
	for c: Vehicle in game.traffic.cars():
		if c != self and c != game.player.riding:
			var o := c.body.pos - p as Vector3
			if o.dot(heading()) > 0 and o.length() < 5.5 and absf(o.dot(heading().cross(Vector3.UP))) < 1.5: want = minf(want, 2.5)
	if foot and d < 4: want = 0
	if body.hit_wall: _stuck += dt
	else: _stuck = maxf(0, _stuck - dt)
	if _stuck > .7:
		speed = -5; yaw += dt * 1.6; _stuck += dt
		if _stuck > 2.2: _stuck = 0; way.clear()
	else: speed = move_toward(speed, want, dt * (14 if want < speed else 8))
	_step(dt)
	if direct and body.pos.y < 38: queue_free()

func honk() -> void:
	if _horn > 0: return
	_horn = 3.0; Sfx.at("hupe", body.pos, .7)

const DV: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
static func lane(k: Vector2i, din: int, dout: int) -> Vector3:
	var x := k.x * 32 + 3.5; var z := k.y * 32 + 3.5
	for d: int in [din, dout]:
		match d:
			0: z = k.y * 32 + 5.05
			1: z = k.y * 32 + 2.3
			2: x = k.x * 32 + 2.3
			3: x = k.x * 32 + 5.05
	return Vector3(x, 41, z)

func _drive_ai(dt: float) -> void:
	var p: Vector3 = body.pos
	if race and way.is_empty(): race = false
	if way.is_empty():
		var g := game.world.gen; var opt: Array[int] = []
		for d in 4:
			if d != (dir ^ 1) and g.biome(corner + DV[d]) != "wild": opt.append(d)
		var nd: int = opt.pick_random() if opt.size() else dir ^ 1
		if opt.size() > 1 and dir in opt and randf() < .45: nd = dir
		if nd == dir ^ 1:
			var a := lane(corner, dir, dir); way.append(a); var b2 := lane(corner, nd, nd); way.append(b2)
		else: way.append(lane(corner, dir, nd))
		dir = nd; corner += DV[nd]
	var to := way[0] - p; to.y = 0
	if to.length() < 1.3: way.pop_front(); return
	var ty := atan2(-to.x, -to.z); var diff := angle_difference(yaw, ty)
	yaw = rotate_toward(yaw, ty, dt * 2.6)
	var want := (8.6 if to.length() > 12 else 4.4) if race else 6.0 if to.length() > 9 else 3.2
	want *= clampf(cos(diff) + .1, .25, 1)
	# Bremsen für alles, was vorn im Weg ist
	var h := heading(); var block := false
	for e: Array in game.traffic.obstacles():
		if e[0] == self: continue
		var o := (e[1] as Vector3) - p; o.y = 0
		if o.length_squared() > 40: continue
		var f := o.dot(h)
		if f > .5 and f < (3.4 if race else 5.5) and absf(o.dot(h.cross(Vector3.UP))) < 1.35: block = true
	if game.world.box_hits(p + h * 2.6 + Vector3(0, .05, 0), .7, 1.2) or not game.world.solid(floori(p.x + h.x * 3), 40, floori(p.z + h.z * 3)): block = true
	if block: want = 0; _stuck += dt
	else: _stuck = maxf(0, _stuck - dt * 2)
	if block and _stuck > 2.5 and p.distance_to(game.player.pos()) < 9: honk()
	if _stuck > 9 and (_stuck > 25 or not game.people._seen(p) or p.distance_to(game.player.pos()) > 30): queue_free(); return
	speed = move_toward(speed, want, dt * (9 if want < speed else 4))
	_steer = lerpf(_steer, clampf(-diff * 2, -1, 1), 1 - exp(-5 * dt))
	_step(dt)

func _view(dt: float) -> void:
	_smooth *= exp(-9 * dt); _lean = lerpf(_lean, _steer * speed * .006, 1 - exp(-6 * dt))
	position = body.pos - Vector3(0, _smooth, 0); rotation = Vector3(0, yaw, _lean)
	driver.visible = ai or rider != null
	for i in wheels.size():
		wheels[i].rotation.y = -_steer * .45 if i % 2 == 0 else 0.0
		(wheels[i].get_node("r") as Node3D).rotation.x -= speed * dt / .34
	for i in _blink.size(): _blink[i].visible = (ai and cop and game.police.stars > 0 or rider != null) and fmod(Time.get_ticks_msec() * .004 + i, 2) < 1
	if drum: (drum.get_node("m") as Node3D).rotation.z += dt * (1.6 if rider or rec.get("mine", false) else 0.0)
	var l := game.world.light_at(position + Vector3(0, 1.2, 0)); mat.set_shader_parameter("lsky", l.x); mat.set_shader_parameter("lblk", l.y)
	mat.set_shader_parameter("glow", 1.0 if (game.sky.is_night and (ai or rider)) or rider else .35)
