class_name Fx
extends Node3D
## Splitter, Geldscheine, Trümmer, Rauch, Feuer. Alles in wenigen Zeichenaufrufen gesammelt.
var game: Main
var _hm: ShaderMaterial
var _mats: Dictionary = {}
class Fund extends Node3D:
	var id := 0
	var n := 1
	var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
	var age := 0.0
	var pull := false
# Teilchen: [pos, vel, Größe, Farbe, Rest, Dauer, Schwere, Wachstum]
const TN := 360
var _tq: Array = []
var _mm := MultiMeshInstance3D.new()
# Trümmer: [pos, vel, drehachse, tempo, Lage, Rest, id]
const DN := 90
var _dq: Array = []
var _dm := MultiMeshInstance3D.new()
var _dmat: ShaderMaterial
var _licht := OmniLight3D.new()

func _ready() -> void:
	_hm = Toon.held_mat()
	var b := BoxMesh.new(); b.size = Vector3.ONE; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; b.material = m
	_mm.multimesh = MultiMesh.new(); _mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D; _mm.multimesh.use_colors = true; _mm.multimesh.mesh = b; _mm.multimesh.instance_count = TN; _mm.multimesh.visible_instance_count = 0
	_dmat = Toon.held_mat(); _dmat.set_shader_parameter("viele", true); var c := BoxMesh.new(); c.size = Vector3.ONE * .42
	_dm.multimesh = MultiMesh.new(); _dm.multimesh.transform_format = MultiMesh.TRANSFORM_3D; _dm.multimesh.use_custom_data = true; _dm.multimesh.mesh = Toon.block_mesh(14); _dm.multimesh.instance_count = DN; _dm.multimesh.visible_instance_count = 0; _dm.material_override = _dmat
	for n: MultiMeshInstance3D in [_mm, _dm]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 220, 800)); add_child(n)

func teil(p: Vector3, v: Vector3, s: float, c: Color, t: float, g: float, w := 0.0) -> void:
	if _tq.size() >= TN: _tq.pop_front()
	_tq.append([p, v, s, c, t, t, g, w])
func _hell(at: Vector3) -> float: var l := game.world.light_at(at); return clampf(maxf(l.x * (.35 if game.sky.is_night else 1.0), l.y), .14, 1.0)
func chips(at: Vector3, id: int, n: int) -> void:
	var c := DB.layer_color[DB.tex[id * 6]] * _hell(at)
	for i in n: teil(at + Vector3(randf_range(-.35, .35), randf_range(-.3, .35), randf_range(-.35, .35)), Vector3(randf_range(-2, 2), randf_range(.5, 3.5), randf_range(-2, 2)), randf_range(.05, .12), (c * randf_range(.75, 1.15)).clamp(), randf_range(.4, .8), 13)
func funken(at: Vector3, col: Color, n: int) -> void: for i in n: teil(at, Vector3(randf_range(-3, 3), randf_range(0, 4), randf_range(-3, 3)), randf_range(.03, .07), col, randf_range(.2, .45), 12)
func rauch(at: Vector3, s: float, c: Color) -> void: teil(at + Vector3(randf_range(-.2, .2), 0, randf_range(-.2, .2)), Vector3(randf_range(-.3, .3), randf_range(.8, 1.6), randf_range(-.3, .3)), s * .5, c * (_hell(at) if c.r < .9 or c.g > .9 else 1.0), randf_range(.7, 1.2), -.4, .8)
func muendung(p: Vector3, _eigen: bool) -> void: for i in 2: teil(p, Vector3(randf_range(-.4, .4), randf_range(-.4, .4), randf_range(-.4, .4)), randf_range(.08, .16), Color("ffe08a"), .05, 0)
func confetti(at: Vector3) -> void: for i in 90: teil(at + Vector3(randf_range(-2, 2), 1, randf_range(-2, 2)), Vector3(randf_range(-5, 5), randf_range(6, 14), randf_range(-5, 5)), .11, [Color("e3402d"), Color("f7c21f"), Color("2f7fd0"), Color("f7f5ee"), Color("ff2f92")].pick_random(), randf_range(1.6, 3.2), 7)
func feuerball(c: Vector3, r: float) -> void:
	for i in roundi(40 * maxf(.5, game.quality.folk)):
		var d := Vector3(randfn(0, 1), randfn(.4, 1), randfn(0, 1)).normalized(); teil(c + d * r * .2, d * randf_range(2, 8) * r * .5, randf_range(.26, .7), [Color("ffe9a0"), Color("ffb02e"), Color("ff6a1f"), Color("e23a14")].pick_random(), randf_range(.18, .42), 0, 1.6)
	for i in roundi(24 * maxf(.5, game.quality.folk)): var d := Vector3(randfn(0, 1), absf(randfn(.6, 1)), randfn(0, 1)).normalized(); teil(c + d * r * .4, d * randf_range(1, 3.4), randf_range(.3, .6), Color(.2, .19, .19) * randf_range(.7, 1.3), randf_range(.9, 1.7), -.8, 1.2)
func truemmer(t: Array, c: Vector3) -> void:
	for e: Array in t:
		if _dq.size() >= DN: _dq.pop_front()
		var p := Vector3(e[0]) + Vector3.ONE * .5; var d := (p - c).normalized() + Vector3(0, .5, 0); _dq.append([p, d * randf_range(4, 11), Vector3(randf(), randf(), randf()).normalized(), randf_range(3, 11), 0.0, randf_range(1.6, 3.0), e[1]])

func drop(at: Vector3, id: int, n: int) -> void:
	if id == 0 or n <= 0: return
	var p := Fund.new(); p.id = id; p.n = n; p.body.pos = at + Vector3(randf_range(-.15, .15), -.1, randf_range(-.15, .15)); p.body.vel = Vector3(randf_range(-2, 2), 3.4, randf_range(-2, 2)); var m := MeshInstance3D.new()
	if DB.is_block(id): m.mesh = Toon.block_mesh(id); m.material_override = _hm; m.scale = Vector3.ONE * .24
	else:
		var q := QuadMesh.new(); q.size = Vector2(.46, .46); m.mesh = q
		if not _mats.has(id): var s := StandardMaterial3D.new(); s.albedo_texture = DB.icon3d(id); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; s.billboard_keep_scale = true; _mats[id] = s
		m.material_override = _mats[id]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m); p.position = p.body.pos; add_child(p)
## Scheine fliegen heraus und kommen von selbst zu dir
func geld(at: Vector3, summe: int, teile := 3) -> void:
	for i in teile: var k := summe / teile + (summe % teile if i == 0 else 0); if k > 0: drop(at + Vector3(randf_range(-.4, .4), 0, randf_range(-.4, .4)), DB.id("bargeld"), k)

func _process(dt: float) -> void:
	if not game.active or game.paused: return
	dt = minf(dt, .05); var pp := game.player.pos() + Vector3(0, .8, 0)
	for k: Node in get_children():
		if not k is Fund: continue
		var p := k as Fund; p.age += dt; var d: float = pp.distance_to(p.body.pos); var bar := p.id == DB.id("bargeld")
		if p.age > .45 and d < (7.0 if bar else 3.2) and game.player.hp > 0: p.pull = true
		if p.pull:
			p.body.pos = (p.body.pos as Vector3).move_toward(pp, dt * (8 + p.age * 5))
			if d < .7:
				if bar: game.money += p.n; Sfx.play("muenze", .5); game.hud.geld(p.n); Bus.quest_event.emit("bargeld", p.n); p.queue_free()
				else:
					var rest := game.player.inv.add(p.id, p.n); if rest < p.n: Sfx.play("plopp", .5); game.hud.gained(p.id, p.n - rest)
					if rest > 0: p.n = rest; p.pull = false; p.age = -3; Bus.toast.emit("Taschen voll", "kiste")
					else: p.queue_free()
		elif not p.body.on_floor or p.age < 3:
			p.body.vel.y -= 16 * dt; game.world.move_body(p.body, .11, .22, dt, false); if p.body.on_floor: p.body.vel = Vector3.ZERO
		if p.age > 150 or p.body.pos.y < -10 or d > 90: p.queue_free()
		p.position = p.body.pos + Vector3(0, .24 + sin(p.age * 3) * .05, 0); p.rotation.y = p.age * 1.6
	var mm := _mm.multimesh; var n := 0; var lebt: Array = []
	for e: Array in _tq:
		e[4] -= dt
		if e[4] <= 0: continue
		e[1].y -= e[6] * dt; e[0] += e[1] * dt; var k: float = e[4] / e[5]; var s: float = e[2] * ((1.0 + (1.0 - k) * e[7]) * minf(1, k * 2.5)); mm.set_instance_transform(n, Transform3D(Basis(Vector3(.6, .5, .62).normalized(), e[4] * 5 + n).scaled(Vector3.ONE * s), e[0])); mm.set_instance_color(n, e[3]); n += 1; lebt.append(e)
	_tq = lebt; mm.visible_instance_count = n; _mm.visible = n > 0
	var dm := _dm.multimesh; n = 0; lebt = []
	for e: Array in _dq:
		e[5] -= dt
		if e[5] <= 0: continue
		var v: Vector3 = e[1]; v.y -= 20 * dt; var q: Vector3 = e[0] + v * dt
		if game.world.solid(floori(q.x), floori(q.y - .2), floori(q.z)):
			if v.y < -2: v = Vector3(v.x * .5, -v.y * .28, v.z * .5); e[3] *= .5
			else: v = Vector3.ZERO; e[3] = 0
			q = e[0]
		e[0] = q; e[1] = v; e[4] += e[3] * dt; dm.set_instance_transform(n, Transform3D(Basis(e[2], e[4]).scaled(Vector3.ONE * .4 * minf(1, e[5] * 3)), q)); dm.set_instance_custom_data(n, Color(DB.tex[int(e[6]) * 6] / 255.0, 0, 0, 0)); n += 1; lebt.append(e)
	_dq = lebt; dm.visible_instance_count = n; _dm.visible = n > 0
	if n: var l := game.world.light_at(_dq[-1][0]); _dmat.set_shader_parameter("lsky", l.x); _dmat.set_shader_parameter("lblk", l.y)
