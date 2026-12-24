class_name Machine
extends Node3D
## Eine führerlose Baumaschine: Walze, Bagger oder Klau-Drohne. Gehackt arbeitet sie für dich.
const STATS := {
	"walze": {"hp": 14, "speed": 3.7, "hw": .8, "h": 1.5, "drop": {"blech": 3, "altmetall": 3, "motor": 1}},
	"bagger": {"hp": 16, "speed": 2.5, "hw": .8, "h": 1.9, "drop": {"motor": 1, "blech": 2, "schrauben": 4}},
	"drohne": {"hp": 5, "speed": 5.0, "hw": .4, "h": .5, "drop": {"platine": 1, "kupferdraht": 2}}}
var kind := "walze"
var game: Main
var hp := 10
var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
var yaw := 0.0
var hacked := false
var stay := false
var cop := false
var asleep := false
var rider: Player = null
var loot := 0
var mat := Toon.mat()
var root := Node3D.new()
var spin: Array[Node3D] = []
var arm: Node3D
var cargo := MeshInstance3D.new()
var _t := randf() * 10
var _act := 1.0
var _flash := 0.0
var _goal := Vector3.ZERO
var _smooth := 0.0
var _speed := 0.0
var _light_t := 0.0
var _lit := false
var _horn := 0.0
var _give := 25.0
var hw := .8
var h := 1.5

static func make(k: String, g: Main, p: Vector3) -> Machine:
	var m := Machine.new(); m.kind = k; m.game = g; m.body.pos = p; m.hp = STATS[k].hp; m.hw = STATS[k].hw; m.h = STATS[k].h; m.yaw = randf() * TAU
	return m

func _ready() -> void:
	add_child(root)
	if cop: Toon.swap = {"e8632c": "24509c", "f08a4b": "f7f5ee", "3b424c": "24509c", "2a87a8": "f7f5ee"}
	position = body.pos
	var W := "f7f5ee"; var D := "2f343c"
	match kind:
		"walze":
			Toon.node([["b", Vector3(0, .85, .35), Vector3(1.0, .55, 1.1), "f2b01e"], ["b", Vector3(0, 1.2, .55), Vector3(.8, .3, .5), "d9930f"], ["b", Vector3(0, 1.42, .8), Vector3(.6, .5, .1), D],
				["b", Vector3(-.62, .62, -.35), Vector3(.1, .2, 1.0), "d9930f"], ["b", Vector3(.62, .62, -.35), Vector3(.1, .2, 1.0), "d9930f"], ["b", Vector3(0, .8, -.23), Vector3(.8, .16, .06), D],
				["c", Vector3(.42, 1.35, .1), Vector3(.1, .5, .1), D],
				["b", Vector3(-.26, 1.1, -.21), Vector3(.36, .09, .06), D, Vector3(0, 0, -16)], ["b", Vector3(.26, 1.1, -.21), Vector3(.36, .09, .06), D, Vector3(0, 0, 16)]], mat, root)
			_eyes([Vector3(-.26, .97, -.22), Vector3(.26, .97, -.22)], .13)
			var dr := Toon.node([["c", Vector3.ZERO, Vector3(.92, 1.16, .92), "8c99a5", Vector3(0, 0, 90)], ["b", Vector3(0, .455, 0), Vector3(1.1, .03, .12), "5f6d78"], ["b", Vector3(0, -.455, 0), Vector3(1.1, .03, .12), "5f6d78"]], mat, root, Vector3(0, .47, -.6))
			spin.append(dr)
			for x: float in [-.52, .52]: spin.append(Toon.node([["c", Vector3.ZERO, Vector3(.76, .26, .76), D, Vector3(0, 0, 90)], ["c", Vector3.ZERO, Vector3(.34, .28, .34), "f2b01e", Vector3(0, 0, 90)], ["b", Vector3(0, .25, 0), Vector3(.28, .08, .08), "5f6d78"]], mat, root, Vector3(x, .39, .55)))
		"bagger":
			Toon.node([["b", Vector3(-.48, .25, 0), Vector3(.34, .5, 1.5), D], ["b", Vector3(.48, .25, 0), Vector3(.34, .5, 1.5), D], ["b", Vector3(0, .4, 0), Vector3(.7, .2, .9), "5f6d78"],
				["b", Vector3(0, .85, .25), Vector3(1.2, .6, 1.1), "e8632c"], ["b", Vector3(-.28, 1.35, 0), Vector3(.62, .75, .8), "f08a4b"], ["b", Vector3(-.28, 1.76, 0), Vector3(.7, .08, .9), D],
				["b", Vector3(-.28, 1.62, -.42), Vector3(.5, .07, .05), D, Vector3(0, 0, 12)], ["b", Vector3(.3, 1.2, .5), Vector3(.5, .12, .4), D], ["b", Vector3(-.28, 1.12, -.42), Vector3(.3, .05, .04), D]], mat, root)
			_eyes([Vector3(-.42, 1.42, -.41), Vector3(-.13, 1.42, -.41)], .1)
			arm = Toon.node([["b", Vector3(0, .42, -.34), Vector3(.18, 1.1, .2), "e8632c", Vector3(-42, 0, 0)], ["b", Vector3(0, .5, -.98), Vector3(.15, .85, .17), "f08a4b", Vector3(50, 0, 0)], ["b", Vector3(0, .1, -1.24), Vector3(.5, .34, .3), "5f6d78"], ["b", Vector3(-.16, -.12, -1.33), Vector3(.08, .14, .08), W], ["b", Vector3(0, -.12, -1.33), Vector3(.08, .14, .08), W], ["b", Vector3(.16, -.12, -1.33), Vector3(.08, .14, .08), W]], mat, root, Vector3(.3, .95, -.2))
		"drohne":
			Toon.node([["b", Vector3(0, .3, 0), Vector3(.5, .24, .5), "3b424c"], ["b", Vector3(0, .43, 0), Vector3(.3, .08, .3), "2a87a8"], ["b", Vector3(0, .32, 0), Vector3(1.1, .05, .07), "5f6d78", Vector3(0, 45, 0)], ["b", Vector3(0, .32, 0), Vector3(1.1, .05, .07), "5f6d78", Vector3(0, -45, 0)],
				["b", Vector3(-.12, .08, 0), Vector3(.05, .24, .05), "8c99a5", Vector3(0, 0, -18)], ["b", Vector3(.12, .08, 0), Vector3(.05, .24, .05), "8c99a5", Vector3(0, 0, 18)]], mat, root)
			_eyes([Vector3(0, .3, -.25)], .12)
			for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				spin.append(Toon.node([["b", Vector3.ZERO, Vector3(.5, .015, .06), "c9d3d8"]], mat, root, Vector3(q.x * .39, .38, q.y * .39)))
			root.add_child(cargo); cargo.position = Vector3(0, -.2, 0); cargo.scale = Vector3.ONE * .45
	Toon.swap = {}

var eye_nodes: Array[MeshInstance3D] = []
func _eyes(at: Array, r: float) -> void:
	for p: Vector3 in at:
		eye_nodes.append(Toon.node([["c", Vector3.ZERO, Vector3(r * 2, .05, r * 2), "fff0b0" if kind != "drohne" else "ff5a48", Vector3(90, 0, 0), true], ["b", Vector3(0, 0, -.03), Vector3(r * .7, r * .9, .02), "1c1f26"]], mat, root, p))

## Rechnet im Bildtakt. Was weit weg ist, kommt nur jedes dritte Bild dran
var _acc := 0.0
var _slot := randi() % 3
func _process(dt: float) -> void:
	if not (game.active): return
	_acc += dt
	if (Engine.get_process_frames() + _slot) % 3 != 0 and rider == null and (body.pos as Vector3).distance_squared_to(game.player.pos()) > 34.0 * 34.0: return
	var n := clampi(ceili(_acc / .034), 1, 5); var d := minf(_acc / n, .04); _acc = 0
	for i in n:
		if not is_queued_for_deletion(): _tick(d)

func _tick(dt: float) -> void:
	if not game.active: return
	_t += dt; _flash = maxf(0, _flash - dt * 4); _horn -= dt
	var pl := game.player; var pp := pl.pos(); var p: Vector3 = body.pos
	var dist := p.distance_to(pp)
	if dist > 95 and not hacked: queue_free(); return
	if not game.world.is_loaded(floori(p.x), floori(p.z)): return
	asleep = not hacked and not cop and (not game.sky.is_night or game.quests.finished())
	_act -= dt; _light_t -= dt
	var want := Vector3.ZERO; var fast := 1.0
	if rider: pass
	elif asleep: pass
	elif hacked:
		if not stay and dist > 4.5: want = pp - p; fast = 1.5 if dist > 9 else 1.0
		if kind == "drohne": _give_gift(dt)
	elif cop:
		var g: Vector3 = game.police.goal()
		if kind == "drohne": want = g + Vector3(sin(_t * .4) * 5, 10, cos(_t * .4) * 5) - p
		else:
			want = g - p
			if body.hit_wall and _act < 0:
				# Polizeibagger gräbt sich zum Versteck durch
				_act = .9; var f := want; f.y = 0; f = f.normalized()
				for o: float in [-.6, .6]:
					var c := Vector3i((p + f * 1.5 + f.cross(Vector3.UP) * o + Vector3(0, .3, 0)).floor())
					for y in 3:
						var q := c + Vector3i(0, y, 0); var id := game.world.gv(q)
						if id and DB.blocks[id].hard >= 0 and DB.blocks[id].hard < 6: game.world.set_block(q, 0); game.fx.chips(Vector3(q) + Vector3.ONE * .5, id, 8); Sfx.at("weg_stein", Vector3(q), .9)
	else:
		match kind:
			"walze": if dist < 34: want = pp - p
			"bagger": want = _bagger(pp, dist)
			"drohne": want = _drone(pp, dist)
	if kind == "drohne": _fly(want, fast, dt)
	elif not rider: _roll(want, fast, dt)
	if not hacked and not cop and not asleep and not rider and dist < 1.75 + (.2 if kind == "walze" else 0.0) and kind != "drohne" and absf(p.y - pp.y) < 1.8 and pl.riding == null:
		pl.hurt(2, p)
	_view(dt)

func _roll(want: Vector3, fast: float, dt: float) -> void:
	want.y = 0
	var w := game.world; var v: Vector3 = body.vel
	var sp := 0.0
	if want.length() > .5:
		var ty := atan2(-want.x, -want.z)
		if body.hit_wall and _act < 0: _act = 1.4; _goal = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		if _act > .4 and _goal != Vector3.ZERO and kind == "walze": ty = atan2(-_goal.x, -_goal.z)
		yaw = rotate_toward(yaw, ty, dt * (1.5 if kind == "walze" else 2.2))
		sp = STATS[kind].speed * fast * clampf(cos(angle_difference(yaw, ty)) + .25, .1, 1)
		var f := Vector3(-sin(yaw), 0, -cos(yaw))
		if not hacked and not cop:
			# Bodenmaschinen meiden Lampenlicht
			var ahead := body.pos + f * 1.6 + Vector3(0, .5, 0) as Vector3
			if w.light_at(ahead).y > .5 and w.light_at(ahead).y >= w.light_at(body.pos + Vector3(0, .5, 0)).y:
				sp = -1.6
				if _horn < 0: _horn = randf_range(4, 8); Sfx.at("hupe", body.pos, .7)
			# Kante nicht hinunterstürzen
			var a := body.pos + f * 1.3 as Vector3
			if not w.solid(floori(a.x), floori(a.y) - 1, floori(a.z)) and not w.solid(floori(a.x), floori(a.y) - 2, floori(a.z)) and not w.solid(floori(a.x), floori(a.y) - 3, floori(a.z)): sp = minf(sp, 0)
	_speed = move_toward(_speed, sp, dt * 7)
	_step(dt)

func _step(dt: float) -> void:
	var v: Vector3 = body.vel
	v.x = -sin(yaw) * _speed; v.z = -cos(yaw) * _speed; v.y = maxf(v.y - 24 * dt, -30)
	if game.world.gb(floori(body.pos.x), floori(body.pos.y + .6), floori(body.pos.z)) == 56: v.y = 2
	body.vel = v
	game.world.move_body(body, hw, h, dt, true)
	_smooth += body.stepped

func drive(i: Vector2, boost: bool, dt: float) -> void:
	yaw -= i.x * dt * 1.9; rider.yaw -= i.x * dt * 1.9
	_speed = move_toward(_speed, -i.y * (10.0 if boost else 6.0), dt * 9)
	_step(dt)
	for m: Machine in game.machines.all():
		if m != self and not m.hacked and m.body.pos.distance_to(body.pos) < 2.2 and absf(_speed) > 3 and _act < 0: _act = .5; m.damage(5, body.pos)

func _bagger(pp: Vector3, dist: float) -> Vector3:
	var w := game.world; var p: Vector3 = body.pos
	if _light_t < 0:
		_light_t = 2.0; _goal = Vector3.ZERO
		var best := 30.0; var ks := w.placed.keys()
		for i in mini(60, ks.size()):
			var c: Vector3i = ks[randi() % ks.size()]
			var d := Vector3(c).distance_to(p)
			if d < best and absf(c.y - p.y) < 3 and w.light_at(Vector3(c) + Vector3(.5, .5, .5)).y < .5: best = d; _goal = Vector3(c) + Vector3(.5, 0, .5)
	if _goal != Vector3.ZERO and (dist > 6):
		var to := _goal - p; to.y = 0
		if to.length() < 2.3:
			yaw = rotate_toward(yaw, atan2(-to.x, -to.z), .06)
			if _act < 0:
				_act = 2.6
				var c := Vector3i(_goal.floor())
				for y: int in [2, 1, 0]:
					var q := c + Vector3i(0, y, 0); var id := w.gv(q)
					if id and w.placed.has(q) and DB.blocks[id].hard >= 0:
						w.set_block(q, 0); game.fx.chips(Vector3(q) + Vector3.ONE * .5, id, 12); game.fx.drop(Vector3(q) + Vector3.ONE * .5, DB.id(DB.blocks[id].drop), 1); Sfx.at("weg_stein", Vector3(q), 1); break
				_light_t = 0
			return Vector3.ZERO
		return to
	return pp - p if dist < 26 else Vector3.ZERO

func _drone(pp: Vector3, dist: float) -> Vector3:
	var p: Vector3 = body.pos; var w := game.world
	if loot: 
		if dist > 45: loot = 0; cargo.mesh = null
		return (p - pp).normalized() * 6 + Vector3(0, 60 - p.y, 0) * .2
	if _light_t < 0:
		_light_t = 3.0; _goal = Vector3.ZERO
		var ks := w.placed.keys()
		for i in mini(50, ks.size()):
			var c: Vector3i = ks[randi() % ks.size()]
			if Vector3(c).distance_to(pp) < 24 and w.gv(c + Vector3i.UP) == 0 and w.top_y(c.x, c.z) == c.y: _goal = Vector3(c) + Vector3(.5, 1.0, .5); break
	if _goal == Vector3.ZERO: return pp + Vector3(sin(_t * .5) * 6, 5, cos(_t * .5) * 6) - p
	var to := _goal - p
	if Vector2(to.x, to.z).length() > 1.2: to.y += 4
	elif to.length() < .7:
		var c := Vector3i((_goal - Vector3(0, .5, 0)).floor()); var id := w.gv(c)
		if id and w.placed.has(c) and DB.blocks[id].hard >= 0:
			loot = DB.id(DB.blocks[id].drop); w.set_block(c, 0); Sfx.at("drohne", p, 1)
			if loot and DB.is_block(loot): cargo.mesh = Toon.block_mesh(loot); cargo.material_override = Toon.held_mat()
			Bus.toast.emit("Eine Drohne klaut: %s!" % DB.item_name(loot), DB.items[loot].key if loot else "platine")
		_goal = Vector3.ZERO; _light_t = 3
	return to

func _fly(want: Vector3, fast: float, dt: float) -> void:
	var w := game.world; var v: Vector3 = body.vel
	if asleep: v = v.lerp(Vector3(0, -5, 0), 1 - exp(-2 * dt))
	else:
		if hacked:
			want.y = game.player.pos().y + 2.6 + sin(_t * 1.7) * .3 - body.pos.y
			if want.length() < 1.2: want *= .3
		if want.length() > 1: want = want.normalized()
		v = v.lerp(want * STATS.drohne.speed * fast, 1 - exp(-3 * dt))
		if body.hit_wall: v.y = 4
	if Vector2(v.x, v.z).length() > .4: yaw = lerp_angle(yaw, atan2(-v.x, -v.z), 1 - exp(-6 * dt))
	body.vel = v
	w.move_body(body, hw, h, dt, false)

func _give_gift(dt: float) -> void:
	if stay: return
	_give -= dt
	if _give < 0:
		_give = randf_range(28, 45)
		var k: String = ["altmetall", "kupferdraht", "schrauben", "blech", "quarzsplitter", "blume"].pick_random()
		game.fx.drop(body.pos, DB.id(k), 1 + randi() % 2); Sfx.at("drohne", body.pos, .5)

func _view(dt: float) -> void:
	_smooth *= exp(-10 * dt)
	position = body.pos - Vector3(0, _smooth, 0)
	root.rotation = Vector3(0, yaw, 0)
	root.scale = Vector3(1, .82 if asleep and kind != "drohne" else 1.0 + sin(_t * 22) * .012 * (0.0 if asleep else 1.0), 1)
	var l := game.world.light_at(position + Vector3(0, .8, 0))
	mat.set_shader_parameter("lsky", l.x); mat.set_shader_parameter("lblk", l.y); mat.set_shader_parameter("flash", _flash); mat.set_shader_parameter("glow", 0.0 if asleep else 1.0)
	for e in eye_nodes: e.scale.y = .18 if asleep or fmod(_t, 4.0) < .12 else 1.0
	if kind == "drohne":
		for s in spin: s.rotation.y += dt * (0 if asleep else 40)
		root.rotation.x = clampf(-Vector2(body.vel.x, body.vel.z).length() * .06, -.4, 0)
	else:
		for s in spin: s.rotation.x -= _speed * dt / .45
		if arm: arm.rotation.x = -.5 * maxf(0, sin(clampf(_act / 2.6, 0, 1) * PI)) + sin(_t * 2) * .04

func damage(n: int, from: Vector3) -> void:
	hp -= n; _flash = 1; Sfx.at("hieb_metall", body.pos, 1)
	game.fx.sparks(body.pos + Vector3(0, .8, 0))
	var d := (body.pos - from) as Vector3; d.y = 0
	if kind == "drohne": body.vel += d.normalized() * 6
	else: _speed = -2.5
	if hp <= 0:
		for k: String in STATS[kind].drop: game.fx.drop(body.pos + Vector3(0, .6, 0), DB.id(k), STATS[kind].drop[k])
		if loot: game.fx.drop(body.pos, loot, 1)
		Sfx.at("weg_metall", body.pos, 1); game.fx.sparks(body.pos + Vector3(0, .5, 0)); game.fx.sparks(body.pos + Vector3(0, 1, 0))
		Bus.quest_event.emit("maschine", 1)
		if rider: rider.dismount()
		queue_free()

const NAMES := {"walze": "Walze", "bagger": "Bagger", "drohne": "Drohne"}
func hack() -> void:
	hacked = true; stay = false; asleep = false; hp = STATS[kind].hp
	Sfx.play("fertig"); Bus.quest_event.emit("hack", 1)
	Bus.toast.emit({"walze": "Walze gehackt. Rechtsklick zum Aufsteigen", "bagger": "Bagger gehackt. Er baut mit dir ab", "drohne": "Drohne gehackt. Sie bringt dir Material"}[kind], "hackmodul")

func toggle_stay() -> void:
	stay = not stay; Bus.toast.emit("%s %s" % [NAMES[kind], "wartet hier" if stay else "folgt dir"], "hackmodul")
