class_name Person
extends Node3D
## Ein Mensch: läuft über die Gehwege, grüßt, redet, bittet um Gefallen.
const HW := .28
const H := 1.7
const SKIN: Array[String] = ["f2c9a0", "e0a878", "b97a4e", "8a5534", "f5d7b8"]
const HAIR: Array[String] = ["2c2320", "6b4326", "c98f45", "8c8f94", "a8402a"]
const SHIRT: Array[String] = ["d8432f", "2a73c4", "f2b11d", "3a9a5b", "8b5fbf", "f7f5ee", "e8632c", "49b0b0"]
const PANTS: Array[String] = ["2f3e55", "4b4038", "5d6670", "27313c"]
var game: Main
var who := "Jonas"
var look := {}
var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": true, "hit_wall": false, "stepped": 0.0}
var yaw := 0.0
var goal := Vector3.INF
var corner := Vector2i.ZERO
var dir := -1
var job := "gehen"            # gehen, stehen, haemmern
var favour := {}
var mat := Toon.mat()
var legs: Array[MeshInstance3D] = []
var arms: Array[MeshInstance3D] = []
var bubble := Label3D.new()
var _t := randf() * 9
var _bubble_t := 0.0
var _stuck := 0.0
var _hop := 0.0
var _greet := randf_range(3, 12)
var _smooth := 0.0
var calling := -1.0          # telefoniert gerade mit der Polizei
var _tip := []
var home := Vector3.ZERO
var stuck := 0.0
var speed := randf_range(1.2, 1.9)

static func make(g: Main, p: Vector3, n: String, worker: bool, style := {}) -> Person:
	var m := Person.new(); m.game = g; m.body.pos = p; m.who = n
	m.look = {"skin": SKIN.pick_random(), "hair": HAIR.pick_random(), "shirt": "ff7a1f" if worker else SHIRT.pick_random(), "pants": PANTS.pick_random(), "helmet": ["f2b01e", "f7f5ee", "2a73c4"].pick_random() if worker else ""}
	m.look.merge(style, true)
	return m

func _ready() -> void:
	position = body.pos
	var l := look
	var b := [["b", Vector3(0, 1.02, 0), Vector3(.44, .56, .26), l.shirt], ["b", Vector3(0, 1.5, 0), Vector3(.32, .34, .32), l.skin],
		["b", Vector3(-.08, 1.53, -.165), Vector3(.06, .08, .02), "1c1f26"], ["b", Vector3(.08, 1.53, -.165), Vector3(.06, .08, .02), "1c1f26"], ["b", Vector3(0, 1.41, -.165), Vector3(.12, .03, .02), "8a3b30"], ["b", Vector3(0, .74, 0), Vector3(.42, .08, .25), "2c2320"]]
	if l.helmet != "": b.append_array([["b", Vector3(0, 1.72, 0), Vector3(.36, .16, .36), l.helmet], ["b", Vector3(0, 1.65, -.1), Vector3(.38, .03, .46), l.helmet], ["b", Vector3(0, 1.02, -.133), Vector3(.44, .07, .01), "f7f5ee"], ["b", Vector3(0, .9, -.133), Vector3(.44, .07, .01), "f7f5ee"]])
	else: b.append_array([["b", Vector3(0, 1.69, .02), Vector3(.35, .1, .35), l.hair], ["b", Vector3(0, 1.56, .14), Vector3(.35, .26, .08), l.hair]])
	Toon.node(b, mat, self)
	for x: float in [-.11, .11]: legs.append(Toon.node([["b", Vector3(0, -.35, 0), Vector3(.18, .7, .2), l.pants], ["b", Vector3(0, -.68, -.04), Vector3(.19, .1, .3), "2c2320"]], mat, self, Vector3(x, .73, 0)))
	for x: float in [-.29, .29]: arms.append(Toon.node([["b", Vector3(0, -.2, 0), Vector3(.13, .4, .16), l.shirt], ["b", Vector3(0, -.46, 0), Vector3(.11, .14, .13), l.skin]], mat, self, Vector3(x, 1.28, 0)))
	if job == "haemmern": Toon.node(Toon.tool_parts("hammer"), mat, arms[1], Vector3(0, -.5, -.18)).rotation = Vector3(-1.4, 0, 0)
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bubble.font = UI.semi; bubble.font_size = 44; bubble.outline_size = 14; bubble.pixel_size = .0052; bubble.position.y = 2.15; bubble.modulate = UI.PAPER; bubble.outline_modulate = UI.INK; bubble.no_depth_test = false; bubble.width = 620; bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; bubble.offset = Vector2(0, 30)
	add_child(bubble); _idle_bubble()

func call_police(what: String, sev: int, sec := 6.0) -> void: calling = sec; _tip = [what, sev]; goal = Vector3.INF

## Beine und Arme zum Tempo bewegen
func pose(sp: float) -> void:
	var sw := sin(_t * (4.0 + sp * 2.4)) * clampf(sp * .4, 0, .85)
	legs[0].rotation.x = sw; legs[1].rotation.x = -sw; arms[0].rotation.x = -sw * .8; arms[1].rotation.x = sw * .8

func _idle_bubble() -> void:
	bubble.text = "!" if not favour.is_empty() else ""
	bubble.font_size = 110 if not favour.is_empty() else 44; bubble.modulate = UI.YELLOW if not favour.is_empty() else UI.PAPER

func shout(t: String, sec := 3.0) -> void: bubble.font_size = 44; bubble.modulate = UI.PAPER; bubble.text = t; _bubble_t = sec

## Rechnet im Bildtakt. Was weit weg ist, kommt nur jedes dritte Bild dran
var _acc := 0.0
var _slot := randi() % 3
func _process(dt: float) -> void:
	if not (game.active and not game.paused): return
	_acc += dt
	if (Engine.get_process_frames() + _slot) % 3 != 0 and job != "cop" and (body.pos as Vector3).distance_squared_to(game.player.pos()) > 22.0 * 22.0: return
	var n := clampi(ceili(_acc / .034), 1, 5); var d := minf(_acc / n, .04); _acc = 0
	for i in n:
		if not is_queued_for_deletion(): _tick(d)

func _tick(dt: float) -> void:
	if not game.active or game.paused: return
	_t += dt
	var p: Vector3 = body.pos; var pp := game.player.pos(); var d := p.distance_to(pp)
	if not game.world.is_loaded(floori(p.x), floori(p.z)): return
	if _bubble_t > 0:
		_bubble_t -= dt
		if _bubble_t <= 0: _idle_bubble()
	var v: Vector3 = body.vel; v.y = maxf(v.y - 22 * dt, -25); v.x = 0; v.z = 0
	var watch := d < 4.0 and game.player.riding == null and job != "cop"
	if calling > 0:
		calling -= dt; _bubble_t = .2; bubble.font_size = 44; bubble.modulate = Color("ff9d85"); bubble.text = "Polizei? Kommen Sie schnell! " + str(ceili(calling))
		if calling <= 0:
			calling = -1; game.police.report(_tip[0], _tip[1]); Bus.toast.emit("%s hat dich gemeldet" % who, "kamera")
	# Autos ausweichen
	for c: Vehicle in game.traffic.cars():
		if absf(c.speed) > 2.5 and _hop <= 0:
			var to := p - c.body.pos as Vector3; to.y = 0
			if to.length() < 4.6 and to.normalized().dot(c.heading() * signf(c.speed)) > .6:
				_hop = .7; var s := c.heading().cross(Vector3.UP); goal = p + s * (1.0 if s.dot(to) >= 0 else -1.0) * 3; if c.rider: shout(["Hey!", "Augen auf!", "Langsam!"].pick_random(), 1.6)
				v.y = 5
	if _hop > 0:
		_hop -= dt; var g := (goal - p); g.y = 0; v += g.normalized() * 5
		if _hop <= 0: goal = Vector3.INF
	elif job == "cop": v += game.police.walk(self, dt)
	elif watch or calling > 0:
		yaw = lerp_angle(yaw, atan2(-(pp.x - p.x), -(pp.z - p.z)), 1 - exp(-6 * dt))
		_greet -= dt
		if _greet < 0 and _bubble_t <= 0: _greet = randf_range(14, 30); shout(People.HELLO.pick_random() if not game.sky.is_night else "Ab nach Hause, die Maschinen kommen!", 2.6)
	elif job == "gehen":
		if goal == Vector3.INF: goal = game.people.next_goal(self)
		var g := goal - p; g.y = 0
		if g.length() < .5: goal = Vector3.INF
		else:
			yaw = lerp_angle(yaw, atan2(-g.x, -g.z), 1 - exp(-7 * dt)); var s := speed * (2.2 if game.sky.is_night else 1.0); v += g.normalized() * s
	body.vel = v
	game.world.move_body(body, HW, H, dt, true)
	_smooth = (_smooth + body.stepped) * exp(-10 * dt)
	if job == "gehen" and not watch and _hop <= 0 and calling <= 0:
		if body.hit_wall: _stuck += dt
		else: _stuck = maxf(0, _stuck - dt)
		if _stuck > 1.2: _stuck = 0; dir = dir ^ 1 if dir >= 0 else -1; goal = Vector3.INF
	position = body.pos - Vector3(0, _smooth, 0)
	rotation.y = yaw
	var sp := Vector2(body.vel.x, body.vel.z).length()
	pose(sp)
	if calling > 0: arms[1].rotation.x = 2.5
	if job == "haemmern" and not watch: arms[1].rotation.x = 1.5 + sin(_t * 7) * .7
	if _bubble_t > 0 and watch: arms[1].rotation.x = 2.6 + sin(_t * 9) * .3
	var li := game.world.light_at(position + Vector3(0, 1, 0)); mat.set_shader_parameter("lsky", li.x); mat.set_shader_parameter("lblk", li.y)
