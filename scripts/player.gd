class_name Player
extends Node3D
## Ich-Perspektive: Bewegung, Abbauen, Setzen, Benutzen.
const HW := .3
const HEIGHT := 1.72
const EYE := 1.58
const REACH := 5.2
var world: World
var game: Main
var inv := Inventory.new()
var body := {"pos": Vector3(17, 41.1, 11), "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
var yaw := PI
var pitch := 0.0
var sel := 0
var hp := 10
var coffee := 0.0
var active := false
var riding: Node3D = null      # Walze oder Auto
var _chase := 0.0
var _cam_d := 5.5
var _foot_d := 0.0
var cam := Camera3D.new()
var hand := Node3D.new()
var hand_mesh := MeshInstance3D.new()
var hand_mat: ShaderMaterial
var hand_tool_mat: ShaderMaterial
var target := MeshInstance3D.new()
var tmat := ShaderMaterial.new()
var ghost: ModuleTool
var hit: Dictionary = {}
var _dig := 0.0
var _dig_pos := Vector3i(0, -99, 0)
var _swing := 0.0
var _cool := 0.0
var _place_cool := 0.0
var _step_smooth := 0.0
var _bob := 0.0
var _walk := 0.0
var _fall_from := 0.0
var _hurt := 0.0
var _shake := 0.0
var _regen := 0.0
var _hand_id := -1
## Kleidung: Name, Hemd, Hose, Kopf (Helm oder Haare), Preis
const OUTFITS: Array[Dictionary] = [
	{"name": "Arbeitskluft", "shirt": "e8632c", "pants": "2f3e55", "helmet": "f2b01e", "hair": "6b4326", "price": 0},
	{"name": "Freizeit", "shirt": "49b0b0", "pants": "4b4038", "helmet": "", "hair": "6b4326", "price": 0},
	{"name": "Anzug", "shirt": "24272e", "pants": "24272e", "helmet": "", "hair": "2c2320", "price": 120},
	{"name": "Strandhemd", "shirt": "ff6b8a", "pants": "f7f5ee", "helmet": "", "hair": "c98f45", "price": 60},
	{"name": "Bauleiter", "shirt": "f7f5ee", "pants": "27313c", "helmet": "f7f5ee", "hair": "6b4326", "price": 90}]
var outfit := 0
var owned: Array = [0, 1]
var third := true         # Verfolgerkamera zu Fuß
var figure: Person
var _carried := -1
var _carry_node: MeshInstance3D
var lamp := true          # Helmlampe erlaubt
var _lamp_v := 0.0

func _ready() -> void:
	cam.fov = 74; cam.near = .05; cam.far = 420
	add_child(cam); cam.add_child(hand); hand.add_child(hand_mesh)
	hand_mat = Toon.held_mat(); hand_tool_mat = Toon.mat(); hand_tool_mat.set_shader_parameter("near_view", true)
	hand_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arm := Toon.node([["b", Vector3(.02, -.36, .2), Vector3(.15, .15, .5), "e8632c", Vector3(-24, 0, 0)], ["b", Vector3(.02, -.285, .02), Vector3(.17, .15, .16), "f2c33a", Vector3(-24, 0, 0)], ["b", Vector3(.02, -.34, .14), Vector3(.158, .158, .05), "f7f5ee", Vector3(-24, 0, 0)]], hand_tool_mat, hand)
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := BoxMesh.new(); bm.size = Vector3.ONE * 1.004
	target.mesh = bm; tmat.shader = load("res://shaders/target.gdshader"); target.material_override = tmat
	target.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; target.top_level = true; target.visible = false
	add_child(target)

func style() -> Dictionary:
	var o := OUTFITS[outfit]
	return {"skin": "e0a878", "shirt": o.shirt, "pants": o.pants, "helmet": o.helmet, "hair": o.helmet if o.helmet != "" else o.hair}

func dress(i: int) -> void:
	outfit = i
	if is_instance_valid(figure): figure.queue_free()
	figure = Person.make(game, body.pos, "", false, style()); figure.job = "spieler"; add_child(figure)
	figure.set_process(false); figure.top_level = true; figure.bubble.visible = false

func change_clothes() -> void:
	var n: int = owned[(owned.find(outfit) + 1) % owned.size()]; dress(n); Sfx.play("setz_erde"); Bus.quest_event.emit("umgezogen", 1)
	var pol := game.police
	Bus.toast.emit("Umgezogen: %s" % OUTFITS[n].name + (". So erkennt dich keiner" if pol.stars > 0 and pol.known_outfit != n else ""), "spind")

func held() -> int: return inv.slots[sel][0]
func held_key() -> String: return DB.items[held()].key if held() > 0 else ""
## Startpunkt für Zielen und Greifen, auch bei Verfolgerkamera auf Kopfhöhe
func eye() -> Vector3: return cam.global_position + (look() * _foot_d if third and riding == null else Vector3.ZERO)
func look() -> Vector3: return -cam.global_transform.basis.z
func pos() -> Vector3: return body.pos

func turn(rel: Vector2) -> void:
	yaw -= rel.x * .0023; pitch = clampf(pitch - rel.y * .0023, -1.54, 1.54)

func select(i: int) -> void:
	sel = posmod(i, 9); Bus.inventory_changed.emit()

func hurt(n: int, from := Vector3.ZERO) -> void:
	if _hurt > 0 or hp <= 0 or not active: return
	hp = maxi(0, hp - n); _hurt = 1.1; _shake = 1.0; _regen = -8
	if from != Vector3.ZERO:
		var d := pos() - from; d.y = 0; d = d.normalized() * 7; body.vel += Vector3(d.x, 5, d.z); body.on_floor = false
	Sfx.play("autsch"); Bus.health_changed.emit(hp)
	if game.touch.on: Input.vibrate_handheld(40)
	if hp == 0: game.respawn()

func heal(n: int) -> void:
	hp = mini(10, hp + n); Bus.health_changed.emit(hp)

func _process(dt: float) -> void:
	if game.intro > 0: target.visible = false; return
	if not active:
		if game.active: _view(dt)
		return
	dt = minf(dt, .05)
	_cool -= dt; _place_cool -= dt; _hurt -= dt; coffee -= dt
	_regen += dt
	if _regen > 6:
		_regen = 0
		if hp < 10: heal(1)
	var look_v := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look_v != Vector2.ZERO: turn(look_v * dt * 900)
	if riding: _ride(dt)
	else: _move(dt)
	_view(dt)
	_target()
	if Input.is_action_pressed("dig") and game.playing(): _digging(dt)
	else: _dig = 0; _dig_pos.y = -99; tmat.set_shader_parameter("progress", 0.0)
	if Input.is_action_pressed("use") and _place_cool <= 0 and game.playing(): _use(game.touch.fresh("use"))
	if Input.is_action_just_released("use"): _place_cool = 0

func climbing() -> bool:
	var p: Vector3 = body.pos
	return DB.climb[world.gb(floori(p.x), floori(p.y + .3), floori(p.z))] == 1 or DB.climb[world.gb(floori(p.x), floori(p.y + 1.2), floori(p.z))] == 1

const USABLE: Array[String] = ["kiste", "werkbank", "spind", "bett", "schild", "schalter", "schalter_an", "generator"]
## Zielhilfe am Handy: was man benutzen kann, muss nur ungefähr vor einem stehen.
## Liefert [Mensch, Auto, Maschine, Blocktreffer]
func seek() -> Array:
	var o := [null, null, null, {}]; var id := held(); var key := held_key()
	if not game.touch.on or riding or (id and (DB.is_block(id) or key in ["betonsack", "scanner"])): return o
	if hit.size() and DB.blocks[hit.id].key in USABLE: return o
	var from := pos() + Vector3(0, 1, 0); var f := look(); f.y = 0; f = f.normalized(); var best := .0
	for l: Array in [[0, game.people.all(), 3.4], [1, game.traffic.cars(), 4.6], [2, game.machines.all() if key == "hackmodul" else [], 4.6]]:
		for n: Node3D in l[1]:
			var v := n.position - pos(); v.y = 0; var d := v.length()
			if d > l[2] or d < .1: continue
			var c := v.normalized().dot(f)
			if c > .72 and c - d * .05 > best: best = c - d * .05; o = [null, null, null, {}]; o[l[0]] = n
	if best > 0: return o
	var bd := 9.0; var at := from + f * 1.3
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var c := Vector3i((at + Vector3(x, y, z)).floor()); var b := world.gv(c)
				if b == 0 or not DB.blocks[b].key in USABLE: continue
				var d := (Vector3(c) + Vector3.ONE * .5).distance_to(from + f * .8)
				if d < bd: bd = d; o[3] = {"pos": c, "normal": Vector3i.UP, "id": b, "t": d}
	return o

func _move(dt: float) -> void:
	var p: Vector3 = body.pos
	if not world.is_loaded(floori(p.x), floori(p.z)): return
	var i := game.touch.stick() if game.playing() else Vector2.ZERO
	var run := Input.is_action_pressed("run") or game.touch.run
	var wet := world.gb(floori(p.x), floori(p.y + .5), floori(p.z)) == 56
	var climbing := climbing()
	var sp := (6.6 if run else 4.5) * (1.35 if coffee > 0 else 1.0) * (.55 if wet else 1.0)
	var dir := Vector3(i.x, 0, i.y).rotated(Vector3.UP, yaw)
	var v: Vector3 = body.vel
	var acc := 14.0 if body.on_floor else 5.0
	v.x = lerpf(v.x, dir.x * sp, 1 - exp(-acc * dt)); v.z = lerpf(v.z, dir.z * sp, 1 - exp(-acc * dt))
	var jump := Input.is_action_pressed("jump") and game.playing()
	if climbing:
		v.y = 4.2 if jump else (-4.5 if Input.is_action_pressed("crouch") else maxf(v.y - 20 * dt, -2.2))
		_fall_from = p.y
	elif wet:
		v.y = lerpf(v.y, 3.6 if jump else -1.4, 1 - exp(-6 * dt)); _fall_from = p.y
	else:
		if jump and body.on_floor: v.y = 8.3; Sfx.play("schritt_stein", .4)
		v.y = maxf(v.y - 25 * dt, -45)
	body.vel = v
	var was: bool = body.on_floor; var vy := v.y
	world.move_body(body, HW, HEIGHT, dt, i != Vector2.ZERO)
	_step_smooth = maxf(0, _step_smooth + body.stepped)
	if body.on_floor and not was:
		var d: float = _fall_from - body.pos.y
		if vy < -6: _sound_step(1.0)
		if d > 5.5: hurt(int((d - 4) / 1.6))
	if body.on_floor: _fall_from = body.pos.y
	else: _fall_from = maxf(_fall_from, body.pos.y)
	if body.on_floor and i != Vector2.ZERO:
		var hs := Vector2(body.vel.x, body.vel.z).length()
		_walk += hs * dt; _bob += hs * dt
		if _walk > 2.3: _walk = 0; _sound_step(.35)
	if body.pos.y < -8: hurt(10)

func _sound_step(vol: float) -> void:
	var id := world.gv(Vector3i((body.pos - Vector3(0, .5, 0)).floor()))
	if id: Sfx.play("schritt_" + str(DB.blocks[id].snd), vol)

func _ride(dt: float) -> void:
	if not is_instance_valid(riding): riding = null; return
	riding.drive(game.touch.stick() if game.playing() else Vector2.ZERO, Input.is_action_pressed("jump") if riding is Vehicle else Input.is_action_pressed("run") or game.touch.run, dt)
	if game.touch.on and game.touch.looking > 1.0 and riding is Vehicle and absf(riding.speed) > 1.5:
		# Ohne Finger auf dem Bild schwenkt die Kamera hinter das Auto
		var kk := 1 - exp(-2.2 * dt); yaw = lerp_angle(yaw, riding.yaw, kk); pitch = lerpf(pitch, -.16, kk)
	body.pos = riding.body.pos; body.vel = Vector3.ZERO; _fall_from = body.pos.y
	if game.playing() and (game.touch.fresh("leave") or (riding is Vehicle and game.touch.fresh("use")) or (riding is Machine and game.touch.fresh("jump"))) or riding.hp <= 0: _place_cool = .4; dismount()

func mount(v: Node3D) -> void:
	Sfx.radio(v is Vehicle)
	if v is Vehicle and Sfx.station > 0: game.hud.station(Sfx.STATIONS[Sfx.station][1])
	riding = v; yaw = v.yaw; pitch = -.18; hand.visible = false; _place_cool = .5; _dig = 0

func dismount() -> void:
	var r := riding; riding = null; hand.visible = true; Sfx.radio(false)
	if is_instance_valid(r):
		r.rider = null
		for o: Vector3 in [Vector3(-1.5, .1, 0), Vector3(1.5, .1, 0), Vector3(0, .1, 2.6), Vector3(0, .1, -2.6), Vector3(0, 2.0, 0)].map(func(q: Vector3) -> Vector3: return q.rotated(Vector3.UP, r.yaw)):
			if not world.box_hits(r.body.pos + o, HW, HEIGHT): body.pos = r.body.pos + o; break

func _view(dt: float) -> void:
	_step_smooth *= exp(-12 * dt); _shake *= exp(-6 * dt)
	position = body.pos
	cam.position = Vector3(0, EYE - _step_smooth + sin(_bob * 2.6) * .035, 0)
	cam.rotation = Vector3(pitch, yaw, sin(_shake * 20) * _shake * .06)
	if riding and is_instance_valid(riding):
		# Verfolgerkamera, weicht Wänden aus
		var up := Vector3(0, 1.9, 0); var back := cam.global_transform.basis.z; var want := 6.2
		var h := world.ray(riding.body.pos + up, back, want + .4)
		if not h.is_empty(): want = maxf(1.2, h.t - .4)
		_cam_d = lerpf(_cam_d, want, 1 - exp(-(20.0 if want < _cam_d else 4.0) * dt))
		cam.position = up + back * _cam_d
	elif third:
		# Über die Schulter, rückt bei Wänden heran
		var b := cam.global_transform.basis; var piv := Vector3(0, 1.62 - _step_smooth, 0); var off := b.x * .55 + b.z * 3.3
		var o: Vector3 = body.pos + piv; var hh := world.ray(o, off.normalized(), off.length() + .3)
		var k: float = 1.0 if hh.is_empty() else clampf((hh.t - .3) / off.length(), .02, 1.0)
		_foot_d = lerpf(_foot_d, 3.3 * k, 1 - exp(-(25.0 if 3.3 * k < _foot_d else 6.0) * dt))
		cam.position = piv + off * (_foot_d / 3.3)
	var close: bool = not third or _foot_d < 1.0
	if is_instance_valid(figure):
		figure.visible = riding == null and not close; hand.visible = riding == null and close
		figure.position = body.pos - Vector3(0, _step_smooth, 0); figure.rotation.y = lerp_angle(figure.rotation.y, yaw, 1 - exp(-14 * dt)); figure._t += dt
		figure.pose(Vector2(body.vel.x, body.vel.z).length())
		if _swing > 0: figure.arms[1].rotation.x = 1.5 + sin(_swing * PI) * .9
		elif held(): figure.arms[1].rotation.x = .9
		_carry()
		var fl := world.light_at(body.pos + Vector3(0, 1, 0)); figure.mat.set_shader_parameter("lsky", fl.x); figure.mat.set_shader_parameter("lblk", fl.y)
	var l := world.light_at(cam.global_position) if world else Vector2(1, 0)
	var bright := maxf(l.x * (.45 if game.sky.is_night else 1.0), l.y)
	_lamp_v = move_toward(_lamp_v, (1.0 if game.sky.is_night or bright < .3 else .55 if bright < .5 else 0.0) if lamp else 0.0, dt * 2.0)
	RenderingServer.global_shader_parameter_set("g_head", _lamp_v * .8)
	for m: ShaderMaterial in [hand_mat, hand_tool_mat]: m.set_shader_parameter("lsky", l.x); m.set_shader_parameter("lblk", l.y)
	var id := held()
	if id != _hand_id: _set_hand(id)
	_swing = maxf(0, _swing - dt * 4.5)
	var s := sin(_swing * PI)
	hand.position = Vector3(.44 - s * .12 + cos(_bob * 1.3) * .012, -.3 + s * .06 + absf(sin(_bob * 1.3)) * .016, -.74 - s * .14)
	if id == 0: hand.position += Vector3(.02, .15, -.04)
	hand.rotation = Vector3(-s * .9, s * .25, 0)
	if id and held_key() == "presslufthammer" and _dig > 0: hand.position += Vector3(randf() - .5, randf() - .5, 0) * .03

## Gegenstand in der Hand der Figur
func _carry() -> void:
	if _carried == held() and is_instance_valid(_carry_node) and _carry_node.get_parent() == figure.arms[1]: return
	_carried = held()
	if is_instance_valid(_carry_node): _carry_node.queue_free()
	_carry_node = MeshInstance3D.new(); figure.arms[1].add_child(_carry_node); _carry_node.position = Vector3(0, -.56, -.12)
	if _carried == 0: return
	if DB.is_block(_carried): _carry_node.mesh = Toon.block_mesh(_carried); _carry_node.material_override = hand_mat; _carry_node.scale = Vector3.ONE * .3; return
	var parts := Toon.tool_parts(DB.items[_carried].key)
	if parts.size(): _carry_node.mesh = Toon.mesh(parts); _carry_node.material_override = figure.mat; _carry_node.rotation = Vector3(-1.5, 0, 0)

func _set_hand(id: int) -> void:
	_hand_id = id
	hand_mesh.mesh = null; hand_mesh.transform = Transform3D.IDENTITY
	if id == 0: return
	if DB.is_block(id):
		hand_mesh.mesh = Toon.block_mesh(id); hand_mesh.material_override = hand_mat
		hand_mesh.scale = Vector3.ONE * .3; hand_mesh.rotation = Vector3(.1, .7, 0); hand_mesh.position = Vector3(0, -.06, 0)
		return
	var parts := Toon.tool_parts(DB.items[id].key)
	if parts.size():
		hand_mesh.mesh = Toon.mesh(parts); hand_mesh.material_override = hand_tool_mat; hand_mesh.position = Vector3(0, .0, -.05)
		if DB.items[id].key == "scanner": hand_mesh.rotation = Vector3(-.35, 0, 0)
		if DB.items[id].key == "presslufthammer": hand_mesh.rotation = Vector3(1.15, 0, 0)
	else:
		var q := QuadMesh.new(); q.size = Vector2(.27, .27); hand_mesh.mesh = q
		var m := StandardMaterial3D.new(); m.albedo_texture = DB.icon3d(id); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hand_mesh.material_override = m

func _target() -> void:
	hit = world.ray(eye(), look(), REACH)
	target.visible = not hit.is_empty() and game.playing() and riding == null
	if target.visible: target.global_position = Vector3(hit.pos) + Vector3.ONE * .5
	if ghost: ghost.aim(hit)

func dig_time(id: int) -> float:
	var bl: Dictionary = DB.blocks[id]
	if bl.hard < 0: return INF
	var it: Dictionary = DB.items.get(held(), {})
	var sp := 1.0; var lvl := 0
	if it.get("tool"):
		lvl = int(it.lvl)
		if it.tool == bl.cls: sp = it.speed
		elif it.tool == "hammer": sp = maxf(1.5, it.speed * .45)
	if lvl < int(bl.lvl): return bl.hard * 2.2
	return bl.hard * .75 / sp

func can_harvest(id: int) -> bool:
	return int(DB.items.get(held(), {}).get("lvl", 0)) >= int(DB.blocks[id].lvl)

func _digging(dt: float) -> void:
	if riding: return
	var m := game.machines.hit(eye(), look(), 3.6 if hit.is_empty() else minf(3.6, hit.t))
	if m:
		if _cool <= 0:
			_cool = .42; _swing = 1.0
			var it: Dictionary = DB.items.get(held(), {})
			m.damage(1 + (int(it.lvl) * 2 if it.get("tool") == "hammer" else 0), pos())
		return
	if hit.is_empty(): _dig = 0; return
	if hit.pos != _dig_pos: _dig = 0; _dig_pos = hit.pos
	if _swing <= 0: _swing = 1.0; Sfx.at("hieb_" + str(DB.blocks[hit.id].snd), Vector3(hit.pos), .5); game.fx.chips(Vector3(hit.pos) + Vector3.ONE * .5 + Vector3(hit.normal) * .5, hit.id, 3)
	var tt := dig_time(hit.id)
	if game.sites.sign_at(hit.pos) != "": Bus.toast.emit("Das Bauschild bleibt stehen. Rechtsklick baut Material ein", "schild"); return
	_dig += dt / tt
	tmat.set_shader_parameter("progress", _dig)
	if _dig >= 1:
		var p: Vector3i = hit.pos; var id: int = hit.id
		_dig = 0; _dig_pos.y = -99
		break_block(p, id, true)
		game.machines.help_dig(p, id)

func break_block(p: Vector3i, id: int, drops: bool) -> void:
	var bl: Dictionary = DB.blocks[id]
	world.set_block(p, 0, true, true)
	game.fx.chips(Vector3(p) + Vector3.ONE * .5, id, 14); Sfx.at("weg_" + str(bl.snd), Vector3(p), .9)
	# Was darauf stand, fällt mit
	var up := p + Vector3i.UP; var u := world.gv(up)
	if u and DB.kind[u] == DB.K_CROSS and u != 58: break_block(up, u, drops)
	if bl.key == "geldkoffer": game.vault_touched()
	if bl.key == "schaltschrank" and Vector3(p).distance_to(Vector3(60, 41, 57)) < 4: game.power_cut = true; Bus.toast.emit("Der Alarm der Bank ist jetzt langsamer", "schaltschrank")
	if not drops: return
	var c := Vector3(p) + Vector3.ONE * .5
	if DB.devices.has(bl.key):
		var full := held_key() == "schrauber"
		for k: String in DB.devices[bl.key]:
			var n := int(DB.devices[bl.key][k])
			game.fx.drop(c, DB.id(k), n if full else maxi(1, n / 2))
		game.learn(bl.key); Bus.quest_event.emit("zerlegt", 1); Bus.quest_event.emit("zerlegt_" + str(bl.key), 1)
	elif bl.key == "kiste": game.loot(p)
	elif not can_harvest(id): Bus.toast.emit("Dafür brauchst du " + ("einen Presslufthammer" if int(bl.lvl) > 1 else "einen Hammer"), "presslufthammer" if int(bl.lvl) > 1 else "hammer")
	elif bl.drop != "":
		game.fx.drop(c, DB.id(bl.drop), int(bl.n)); Bus.quest_event.emit("ab_" + str(bl.drop), int(bl.n))
	if id == 29 and randf() < .12: game.fx.drop(c, DB.id("stamm"), 1)

func _use(fresh: bool) -> void:
	if riding: return
	var key := held_key()
	if fresh:
		var m := game.machines.hit(eye(), look(), 3.6 if hit.is_empty() else minf(3.6, hit.t)); var soft := seek()
		if not m: m = soft[2]
		if m:
			_place_cool = .4; _swing = 1.0
			if key == "hackmodul" and not m.hacked: inv.take_slot(sel); m.hack()
			elif m.hacked and m.kind == "walze": mount(m); m.rider = self; Bus.toast.emit("WASD fahren, Umschalt Gas, Leertaste absteigen", "motor")
			elif m.hacked: m.toggle_stay()
			else: Bus.toast.emit("Mit einem Hackmodul arbeitet sie für dich", "hackmodul")
			return
		var far := 4.2 if hit.is_empty() else minf(4.2, hit.t)
		var who := game.people.hit(eye(), look(), far); var car := game.traffic.hit(eye(), look(), far)
		if not who and not car: who = soft[0]; car = soft[1]
		if not who and not car and soft[3].size(): hit = soft[3]
		if who: _place_cool = .5; game.people.talk(who); return
		if car: _place_cool = .5; game.traffic.enter(car); return
		match key:
			"ravioli", "kaffee":
				if key == "kaffee" or hp < 10:
					heal(4 if key == "ravioli" else 2)
					if key == "kaffee": coffee = 30
					inv.take_slot(sel); Sfx.play("mampf"); _place_cool = .5; _swing = 1
					return
			"scanner":
				ghost.use(hit); _place_cool = .3; return
	if hit.is_empty(): return
	var p: Vector3i = hit.pos; var id: int = hit.id
	if fresh and not Input.is_action_pressed("crouch"):
		_place_cool = .25
		match str(DB.blocks[id].key):
			"kiste": world.set_block(p, 0, true, true); game.loot(p); Sfx.at("kiste", Vector3(p)); return
			"werkbank": game.open_phone(1); return
			"spind": change_clothes(); return
			"bett": game.sleep(); return
			"schild":
				if game.sites.sign_at(p) != "": game.sites.deliver(); return
			"schalter", "schalter_an": game.power.toggle(p); return
			"generator":
				if key == "benzin": inv.take_slot(sel); game.power.add_fuel(p, 180); Bus.quest_event.emit("getankt", 1); Sfx.at("motor_an", Vector3(p)); Bus.toast.emit("Generator läuft", "generator")
				else:
					var f: float = game.power.fuel.get(p, 0.0)
					Bus.toast.emit("Noch %d Sekunden Benzin" % int(f) if f > 0 else "Braucht Benzin: Kanister in die Hand nehmen", "benzin")
				return
			"kuehlschrank", "waschmaschine", "automat", "schaltschrank", "server":
				Bus.toast.emit("Abbauen zerlegt das Gerät und bringt Baupläne", DB.blocks[id].key); return
	if key == "betonsack":
		if not fresh and _place_cool > 0: return
		var cell: Vector3i = p + Vector3i(hit.normal)
		var cells := game.concrete.plan(cell, 8)
		if cells.is_empty():
			# Auch der Rand der Schalung zählt: Hohlraum direkt daneben suchen
			for o: Vector3i in [Vector3i(0, -1, -1), Vector3i(0, -1, 1), Vector3i(-1, -1, 0), Vector3i(1, -1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)]:
				for from: Vector3i in [cell, p]:
					if cells.is_empty(): cells = game.concrete.plan(from + o, 8)
		_place_cool = .3
		if cells.is_empty(): Bus.toast.emit("Hier läuft der Beton weg. Bau erst eine dichte Schalung", "schalung"); return
		inv.take_slot(sel); game.concrete.start(cells); _swing = 1
		return
	if not DB.is_block(held()): return
	var at: Vector3i = p if DB.kind[id] == DB.K_CROSS and id != 58 else p + Vector3i(hit.normal)
	var cur := world.gv(at)
	if cur != 0 and cur != 56 and DB.kind[cur] != DB.K_CROSS: return
	if DB.solid[held()] == 1 and _overlaps(at): return
	var nid := held()
	inv.take_slot(sel)
	world.set_block(at, nid, true, true)
	_swing = 1; _place_cool = .2
	Sfx.at("setz_" + str(DB.blocks[nid].snd), Vector3(at), .8)
	Bus.quest_event.emit("gesetzt_" + str(DB.blocks[nid].key), 1)
	if nid == 57: game.check_richtfest(at)

func _overlaps(c: Vector3i) -> bool:
	var a := AABB(body.pos - Vector3(HW, 0, HW), Vector3(HW * 2, HEIGHT, HW * 2)).grow(-.02)
	return a.intersects(AABB(Vector3(c), Vector3.ONE)) or game.machines.blocks_cell(c)
