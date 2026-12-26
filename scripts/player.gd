class_name Player
extends Node3D
## Laufen, abreißen, bauen, schießen, einsteigen. Ich-Perspektive oder Schulterkamera.
const HW := .3
const HEIGHT := 1.72
const EYE := 1.58
const REACH := 5.6
var world: World
var game: Main
var inv := Inventory.new()
var body := {"pos": Karte.HEIM, "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
var yaw := PI
var pitch := 0.0
var sel := 0
var hp := 100.0
var panzer := 0.0
var active := false
var riding: Vehicle = null
var cam := Camera3D.new()
var hand := Node3D.new()
var hand_mesh := MeshInstance3D.new()
var hand_mat: ShaderMaterial
var hand_tool_mat: ShaderMaterial
var target := MeshInstance3D.new()
var tmat := ShaderMaterial.new()
var hit: Dictionary = {}
var third := true
var _arm: MeshInstance3D          # Unterarm in der Ich-Perspektive
var _nah := false
var figure: Person
var mag: Dictionary = {}          # Waffe -> Schuss im Magazin
var laedt := 0.0
var ziel := 0.0                    # 0 Hüfte, 1 angelegt
var kill_look := {}
var _cam_d := 6.0
var _foot_d := 0.0
var _dig := 0.0
var _dig_pos := Vector3i(0, -99, 0)
var _swing := 0.0
var _cool := 0.0
var _place_cool := 0.0
var _step_smooth := 0.0
var _bob := 0.0
var _walk := 0.0
var _fall_from := 25.0
var _hurt_t := 0.0
var _shake := 0.0
var _regen := 0.0
var _hand_id := -1
var _carried := -1
var _carry: MeshInstance3D = null
var _kick := 0.0
var _waffe_t := 0.0                # so lange nach dem letzten Schuss noch im Anschlag
var _seit := 0.0
var _hoch := 0
const OUTFITS: Array[Dictionary] = [
	{"name": "Straßenkluft", "muster": 2, "zier": "d8332a", "kette": true, "shirt": "24272e", "pants": "2f3e55", "hat": "d8332a", "hair": "2c2320", "schuh": "f4f4f0", "price": 0},
	{"name": "Freizeit", "muster": 1, "zier": "f7f5ee", "shirt": "17b6b0", "pants": "c9b48c", "hat": "", "hair": "2c2320", "frisur": 0, "schuh": "f4f4f0", "price": 0},
	{"name": "Maßanzug", "shirt": "1d2026", "pants": "1d2026", "hat": "", "hair": "2c2320", "frisur": 0, "extra": "boss", "schuh": "15171c", "price": 1200},
	{"name": "Strandhemd", "muster": 1, "zier": "ffd35a", "shirt": "ff6b8a", "pants": "f7f5ee", "hat": "", "hair": "2c2320", "frisur": 0, "extra": "brille", "schuh": "c9b48c", "price": 250},
	{"name": "Bauarbeiter", "muster": 0, "zier": "f7f5ee", "shirt": "ff8a1f", "pants": "2f3e55", "hat": "ffc533", "hair": "2c2320", "weste": "ffc533", "schuh": "6b4326", "price": 180},
	{"name": "Einbrecher", "muster": 3, "zier": "2f3e55", "shirt": "17191f", "pants": "17191f", "hat": "17191f", "extra": "maske", "hair": "2c2320", "schuh": "17191f", "price": 400},
	{"name": "Goldener Boss", "muster": 2, "zier": "f7f5ee", "kette": true, "shirt": "e8b62a", "pants": "f7f5ee", "hat": "e8b62a", "extra": "brille", "hair": "2c2320", "schuh": "e8b62a", "price": 25000},
	{"name": "Wachdienst", "muster": 4, "zier": "ffc533", "shirt": "2f3e55", "pants": "1f2329", "hat": "1b2740", "weste": "3a4a63", "hair": "2c2320", "schuh": "15171c", "price": 0}]
var outfit := 0
var vorher := 0                    # Kleidung vor der Verkleidung
var owned: Array = [0, 1]

func _ready() -> void:
	cam.fov = 74; cam.near = .05; cam.far = 1300; add_child(cam); cam.add_child(hand); hand.add_child(hand_mesh)
	hand_mat = Toon.held_mat(); hand_tool_mat = Toon.mat(); hand_tool_mat.set_shader_parameter("near_view", true); hand_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arm = Toon.node([["b", Vector3.ZERO, Vector3.ONE * .01, "24272e"]], hand_tool_mat, hand); _arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := BoxMesh.new(); bm.size = Vector3.ONE * 1.004; target.mesh = bm; tmat.shader = load("res://shaders/target.gdshader"); target.material_override = tmat; target.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; target.top_level = true; target.visible = false; add_child(target)

func style() -> Dictionary:
	var o := OUTFITS[outfit].duplicate(); o.erase("name"); o.erase("price"); o.skin = "e0a878"
	for k: Array in [["hat", ""], ["frisur", 0], ["extra", ""]]: if not o.has(k[0]): o[k[0]] = k[1]
	return o
func dress(i: int) -> void:
	outfit = i
	if is_instance_valid(figure): figure.queue_free()
	figure = Person.make(game, body.pos, "", style()); figure.job = "spieler"; figure.top_level = true; add_child(figure); figure.set_process(false); _carried = -1
	var l := Figur.voll(figure.look); var haut: bool = l.muster in [0, 1] and l.get("extra", "") != "boss" and l.get("weste", "") == ""; var h := Vector3(-24, 0, 0)
	if _arm: _arm.mesh = Toon.mesh([["k", Vector3(.02, -.345, .22), Vector3(.14, .15, .46), l.skin if haut else l.shirt, h, false, [.022, 1.0, 1.0]], ["b", Vector3(.02, -.275, .05), Vector3(.152, .162, .04), Color(l.shirt).darkened(.2).to_html(false), h], ["k", Vector3(.02, -.262, -.035), Vector3(.155, .15, .16), l.skin, h, false, [.03, 1.0, 1.0]], ["k", Vector3(-.055, -.235, -.05), Vector3(.05, .06, .09), l.skin, h, false, [.014, 1.0, 1.0]]])
func umziehen(i: int) -> void:
	dress(i); Sfx.play("setz_erde"); Bus.quest_event.emit("umgezogen", 1); var pol := game.police
	Bus.toast.emit("Umgezogen: %s" % OUTFITS[i].name + (". So erkennt dich keiner" if pol.stars > 0 and pol.known_outfit != i and not pol.seen else ""), "tuch")

func held() -> int: return inv.slots[sel][0]
func held_key() -> String: return DB.items[held()].key if held() > 0 else ""
func waffe() -> Dictionary: var g: Variant = DB.items[held()].get("gun") if held() > 0 else null; return g if g is Dictionary else {}
func bewaffnet() -> bool: return not waffe().is_empty() or _waffe_t > 0
func ruhig() -> bool: return _waffe_t <= 0 and Vector2(body.vel.x, body.vel.z).length() < 2.5
func eye() -> Vector3: return cam.global_position + (look() * _foot_d if third and riding == null else Vector3.ZERO)
func look() -> Vector3: return -cam.global_transform.basis.z
func pos() -> Vector3: return body.pos
func turn(rel: Vector2) -> void: var k := .0023 * (1.0 - ziel * .5); yaw -= rel.x * k; pitch = clampf(pitch - rel.y * k, -1.5, 1.5); _seit = 0
func select(i: int) -> void: sel = posmod(i, 9); laedt = 0; Bus.inventory_changed.emit()
func versetzen(p: Vector3, y: float) -> void: body.pos = p; body.vel = Vector3.ZERO; yaw = y; _fall_from = p.y; _hurt_t = .5; world.center = Vector2i(99999, 0)

var _puffer := 55.0
var _puffer_t := 0.0
func hurt(n: float, from := Vector3.ZERO) -> void:
	if hp <= 0 or not active or _hurt_t > .3: return
	# Kugelhagel begrenzen: mehr als dieser Vorrat geht je Sekunde nicht durch, damit Zeit zum Reagieren bleibt
	var jetzt := game.zeit; _puffer = minf(55, _puffer + (jetzt - _puffer_t) * (38.0 if game.touch.on else 55.0)); _puffer_t = jetzt
	if n < 45: n = minf(n, _puffer); _puffer -= n
	if panzer > 0: var a := minf(panzer, n * .75); panzer -= a; n -= a
	hp = maxf(0, hp - n); _hurt_t = .12; _shake = maxf(_shake, clampf(n * .04, .15, 1)); _regen = -6; game.hud.getroffen(from, n)
	if n > 6: Sfx.play("autsch", .6)
	if game.touch.on: Input.vibrate_handheld(25)
	if hp <= 0: game.respawn()
func heal(n: float) -> void: hp = minf(100, hp + n)

func _process(dt: float) -> void:
	if not active or game.intro > 0:
		target.visible = false
		return
	if game.paused: return
	dt = minf(dt, .05); _cool -= dt; _place_cool -= dt; _hurt_t -= dt; _regen += dt; _waffe_t -= dt; _seit += dt
	var ganz := 100.0 if game.crew.hat("doc") else 60.0
	if _regen > 0 and hp < ganz and hp > 0: hp = minf(ganz, hp + dt * 5)
	var lv := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if lv != Vector2.ZERO and game.playing(): turn(lv * dt * 900)
	if riding: _ride(dt)
	else: _move(dt)
	_view(dt); _target()
	var spielt := game.playing(); var g := waffe()
	if laedt > 0:
		laedt -= dt
		if laedt <= 0: _geladen()
	ziel = move_toward(ziel, 1.0 if spielt and riding == null and g.size() and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not game.touch.on or game.touch.zielt) else 0.0, dt * 6)
	if Input.is_action_pressed("dig") and spielt:
		if game.plan.aktiv(): pass
		elif g.size(): _feuer(g, dt)
		elif riding == null: _digging(dt)
	else: _dig = 0; _dig_pos.y = -99; tmat.set_shader_parameter("progress", 0.0)
	# Ein kurzer Druck kann bei wenigen Bildern je Sekunde ganz zwischen zwei Bilder fallen: zählt trotzdem
	var neu := Input.is_action_just_pressed("use")
	if (Input.is_action_pressed("use") or neu) and _place_cool <= 0 and spielt: _use(game.touch.fresh("use"))
	if Input.is_action_just_released("use"): _place_cool = 0

# ---------- Schießen ----------
func nachladen() -> void:
	var g := waffe()
	if g.is_empty() or laedt > 0 or mag.get(held_key(), 0) >= int(g.mag): return
	if inv.count(DB.id(g.ammo)) == 0: Bus.toast.emit("Keine %s mehr. Nachschub gibt es im Handy" % DB.item_name(DB.id(g.ammo)), g.ammo); _cool = .6; return
	laedt = g.reload; Sfx.play("nachladen", .8)
func _geladen() -> void:
	var g := waffe()
	if g.is_empty(): return
	var k := held_key(); var n := mini(int(g.mag) - int(mag.get(k, 0)), inv.count(DB.id(g.ammo))); if n > 0: inv.take(DB.id(g.ammo), n); mag[k] = int(mag.get(k, 0)) + n

func _feuer(g: Dictionary, _dt: float) -> void:
	if riding and (riding.fliegt() == false and not held_key() in ["pistole", "mp"]): return
	if _cool > 0 or laedt > 0: return
	var k := held_key()
	if mag.get(k, 0) <= 0: nachladen(); return
	mag[k] -= 1; _cool = g.rate; _waffe_t = 4.0; _swing = .5
	var from := eye(); var d := look()
	if game.touch.on: d = _zielhilfe(from, d, g)
	var bew := clampf(Vector2(body.vel.x, body.vel.z).length() * .003, 0, .02); var streu: float = float(g.spread) * (1.0 - ziel * .6) + (bew if ziel < .5 else 0.0)
	var mu := pos() + Vector3(0, 1.22, 0) + d * .8 + cam.global_transform.basis.x * .2 if third or riding else cam.global_position + d * .7 + cam.global_transform.basis.x * .2 - cam.global_transform.basis.y * .14
	if riding: mu = riding.body.pos + Vector3(0, 1.5, 0) + d * 1.4; from = cam.global_position + look() * _cam_d
	# Erst sehen, was das Fadenkreuz trifft, dann von der Mündung dorthin
	if k == "raketenwerfer": var z := game.kampf.strahl(from, d, 120, self); game.kampf.schuss(mu, (from + d * z.t - mu).normalized(), g, self, streu)
	else: game.kampf.schuss(from, d, g, self, streu, 1.0, mu)
	pitch = clampf(pitch + float(g.kick) * (1.0 - ziel * .4), -1.5, 1.5); yaw += randf_range(-.4, .4) * float(g.kick); _kick = 1.0; _shake = maxf(_shake, float(g.kick) * 6)
	if mag[k] == 0: nachladen()

## Am Handy rastet der Schuss auf den nächsten Gegner im Sichtkegel ein und die Kamera zieht mit
func _zielhilfe(from: Vector3, d: Vector3, g: Dictionary) -> Vector3:
	var best := .955; var o: Node3D = null
	for m: Person in game.people.all():
		if m.tot >= 0 or m.job == "freund" or not (m.feindlich() or m.job in ["cop", "gang"]): continue
		var v := m.body.pos + Vector3(0, 1.15, 0) - from as Vector3; var l := v.length()
		if l > float(g.range): continue
		var c := v.dot(d) / l + (.012 if m.feindlich() else 0.0)
		if c > best and world.sees(from, m.body.pos + Vector3(0, 1.3, 0)): best = c; o = m
	if o == null: return d
	var z := (o.body.pos + Vector3(0, 1.15, 0) - from as Vector3).normalized(); yaw = lerp_angle(yaw, atan2(-z.x, -z.z), .3); pitch = lerpf(pitch, asin(z.y), .3); return z

# ---------- Laufen ----------
func climbing() -> bool:
	var p: Vector3 = body.pos; return DB.climb[world.gb(floori(p.x), floori(p.y + .3), floori(p.z))] == 1 or DB.climb[world.gb(floori(p.x), floori(p.y + 1.2), floori(p.z))] == 1 or _leiter
var _leiter := false
func _move(dt: float) -> void:
	var p: Vector3 = body.pos
	if not world.is_loaded(floori(p.x), floori(p.z)): return
	var i := game.touch.stick() if game.playing() and hp > 0 else Vector2.ZERO; var run := (Input.is_action_pressed("run") or game.touch.run) and ziel < .3; var wet := world.gb(floori(p.x), floori(p.y + .5), floori(p.z)) == 50
	# Gerüste sind fest: Man klettert davor, sobald man dagegen läuft
	var vor := Vector3(-sin(yaw), 0, -cos(yaw)) * .55; _leiter = false
	for h: float in [.2, 1.1]: if DB.climb[world.gb(floori(p.x + vor.x), floori(p.y + h), floori(p.z + vor.z))] == 1: _leiter = true
	var cl := climbing(); var sp := (7.4 if run else 4.7) * (.55 if wet else 1.0) * (1.0 - ziel * .45); var d := Vector3(i.x, 0, i.y).rotated(Vector3.UP, yaw); var v: Vector3 = body.vel; var acc := 14.0 if body.on_floor else 4.0
	v.x = lerpf(v.x, d.x * sp, 1 - exp(-acc * dt)); v.z = lerpf(v.z, d.z * sp, 1 - exp(-acc * dt)); var jump := Input.is_action_pressed("jump") and game.playing()
	if cl and (jump or not body.on_floor): v.y = 5.0 if jump else (-5.0 if Input.is_action_pressed("crouch") else maxf(v.y - 20 * dt, -2.2)); _fall_from = p.y
	elif wet: v.y = lerpf(v.y, 3.8 if jump else -1.2, 1 - exp(-6 * dt)); _fall_from = p.y
	else:
		if jump and body.on_floor: v.y = 8.6; Sfx.play("schritt_stein", .4)
		v.y = maxf(v.y - 25 * dt, -45)
	body.vel = v; var was: bool = body.on_floor; var vy := v.y; world.move_body(body, HW, HEIGHT, dt, i != Vector2.ZERO); _step_smooth = maxf(0, _step_smooth + body.stepped); _schieben()
	if body.on_floor and not was:
		var fall: float = _fall_from - body.pos.y
		if vy < -6: _sound_step(1.0)
		if fall > 7: hurt((fall - 6) * 6.5)
	if body.on_floor: _fall_from = body.pos.y
	else: _fall_from = maxf(_fall_from, body.pos.y)
	if body.on_floor and i != Vector2.ZERO:
		var hs := Vector2(body.vel.x, body.vel.z).length(); _walk += hs * dt; _bob += hs * dt
		if _walk > 2.3: _walk = 0; _sound_step(.3)
	if body.on_floor and int(p.y) >= 60 and int(p.y / 10) > _hoch: _hoch = int(p.y / 10); game.reich.ruhm(20 * (_hoch - 5), "Über den Dächern: %d Meter" % int(p.y - 25))
	if body.pos.y < -8: hurt(200)
func _sound_step(vol: float) -> void: var id := world.gv(Vector3i((body.pos - Vector3(0, .5, 0)).floor())); if id: Sfx.play("schritt_" + str(DB.blocks[id].snd), vol)
## Nicht durch Autos laufen
func _schieben() -> void:
	for c: Vehicle in game.traffic.cars():
		var o := body.pos - c.body.pos as Vector3
		if absf(o.y) > 1.3 or o.length_squared() > 9: continue
		var h := c.heading(); var s := h.cross(Vector3.UP); var x := o.dot(s); var z := o.dot(h); var bx := (1.2 if c.kind != "motorrad" else .6) - absf(x); var bz := 2.5 - absf(z)
		if bx <= 0 or bz <= 0: continue
		var q: Vector3 = body.pos + (s * signf(x) * bx if bx < bz else h * signf(z) * bz)
		if not world.box_hits(q + Vector3(0, .02, 0), HW, HEIGHT): body.pos = q
		if (c.body.vel as Vector3).length() > 5 and not c.fliegt() and _hurt_t < -.6: hurt((c.body.vel as Vector3).length() * 2.0, c.body.pos); body.vel += (c.body.vel as Vector3) * .7 + Vector3(0, 5, 0); body.on_floor = false

# ---------- Fahren ----------
func _ride(dt: float) -> void:
	if not is_instance_valid(riding) or riding.is_queued_for_deletion(): riding = null; hand.visible = true; Sfx.radio(false); return
	riding.drive(game.touch.stick() if game.playing() else Vector2.ZERO, Input.is_action_pressed("jump") and game.playing(), dt)
	if not riding: return
	# Ohne Umsehen schwenkt die Kamera hinter das Fahrzeug
	if (_seit > .9 and (not game.touch.on or game.touch.looking > .8)) and absf(riding.speed) > 2 and _waffe_t < 2:
		var kk := 1 - exp(-2.6 * dt); yaw = lerp_angle(yaw, riding.yaw if riding.speed > 0 else riding.yaw, kk); pitch = lerpf(pitch, -.17 if not riding.fliegt() else -.3, kk)
	body.pos = riding.body.pos; body.vel = Vector3.ZERO; _fall_from = body.pos.y
	if game.playing() and (game.touch.fresh("leave") or game.touch.fresh("use") and waffe().is_empty()): _place_cool = .4; dismount()
func mount(v: Vehicle) -> void:
	Sfx.radio(not v.fliegt()); if Sfx.station > 0 and not v.fliegt(): game.hud.station(Sfx.STATIONS[Sfx.station][1])
	game.crew.einsteigen(); riding = v; yaw = v.yaw; pitch = -.18; hand.visible = false; _place_cool = .5; _dig = 0; ziel = 0
func dismount() -> void:
	if is_instance_valid(riding) and riding.schwimmt() and Vehicle.draussen(riding.body.pos):
		if riding.hp > 0: Bus.toast.emit("So weit draußen steigst du besser nicht aus", "ware"); return
		riding.body.pos = (riding.body.pos as Vector3).clamp(Vector3(-214, 0, -214), Vector3(214, 99, 214))
	var r := riding; riding = null; hand.visible = true; Sfx.radio(false)
	if is_instance_valid(r):
		r.rider = null
		if r.kind == "motorrad" and r.fahrer: r.fahrer.visible = false
		if r.schwimmt():
			for d: float in [2.2, 3.2, 4.4]: for i in 8:
				var q: Vector3 = r.body.pos + Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * d; q.y = 25.05
				if world.solid(floori(q.x), 24, floori(q.z)) and not world.box_hits(q, HW, HEIGHT): body.pos = q; body.vel = Vector3.ZERO; _fall_from = q.y; return
		for o: Vector3 in [Vector3(-1.6, .1, 0), Vector3(1.6, .1, 0), Vector3(0, .1, 2.9), Vector3(0, .1, -2.9), Vector3(0, 2.2, 0)].map(func(q: Vector3) -> Vector3: return q.rotated(Vector3.UP, r.yaw)): if not world.box_hits(r.body.pos + o, HW, HEIGHT): body.pos = r.body.pos + o; body.vel = r.body.vel * .5; break

# ---------- Bild ----------
func _view(dt: float) -> void:
	_step_smooth *= exp(-12 * dt); _shake *= exp(-6 * dt); _kick *= exp(-14 * dt); position = body.pos
	cam.position = Vector3(0, EYE - _step_smooth + sin(_bob * 2.6) * .03, 0); cam.rotation = Vector3(pitch, yaw, 0)
	cam.fov = lerpf(cam.fov, (74.0 if not riding else 74.0 + clampf(absf(riding.speed) - 12, 0, 20) * .9) - ziel * (20.0 if held_key() != "scharfschuetze" else 54.0), 1 - exp(-10 * dt))
	if riding:
		var up := Vector3(0, 1.8 if not riding.fliegt() else 2.6, 0); var back := cam.global_transform.basis.z; var want := 6.4 if not riding.fliegt() else 10.0
		if riding.kind in ["transporter", "swat"]: want = 8.0
		want += clampf(absf(riding.speed) * .05, 0, 1.4) if not riding.fliegt() else 0.0
		var sei := cam.global_transform.basis.x; var frei := want
		for q: Vector3 in [Vector3.ZERO, sei * .55, -sei * .55, Vector3(0, .4, 0)]: frei = minf(frei, _platz(riding.position + up + q, back, want + .4) - .4)
		want = maxf(1.4, frei)
		_cam_d = lerpf(_cam_d, want, 1 - exp(-(20.0 if want < _cam_d else 4.0) * dt)); cam.position = riding.position - body.pos + up + back * _cam_d
	elif third:
		# Erst zur Schulter, dann nach hinten: Eine Wand neben dir schiebt die Kamera nur zur Seite, nicht in den Kopf
		var b := cam.global_transform.basis; var piv := Vector3(0, 1.62 - _step_smooth, 0); var o: Vector3 = body.pos + piv; var seite := lerpf(.62, .5, ziel); seite = minf(seite, maxf(0, _platz(o, b.x, seite + .3) - .3)); _schulter = lerpf(_schulter, seite, 1 - exp(-10 * dt))
		var L := lerpf(3.4, 1.7, ziel); var von := o + b.x * _schulter; var d := L
		for q: Vector3 in [Vector3.ZERO, b.x * .16, -b.x * .16, b.y * .14, -b.y * .14]: d = minf(d, _platz(von + q, b.z, L + .25) - .25)
		_foot_d = lerpf(_foot_d, maxf(.05, d), 1 - exp(-(25.0 if d < _foot_d else 6.0) * dt)); cam.position = piv + b.x * _schulter + b.z * _foot_d
	if _shake > .01: cam.rotation += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * .018
	_nah = _foot_d < (.95 if _nah else .7); var close: bool = not third or _nah
	if is_instance_valid(figure):
		figure.visible = riding == null and not close; hand.visible = riding == null and close; figure.position = body.pos - Vector3(0, _step_smooth, 0); figure._zielt = _waffe_t if waffe().size() and _waffe_t > 0 or ziel > .1 and waffe().size() else 0.0; if ziel > .1 and waffe().size(): figure._zielt = 1
		var bv := Vector2(body.vel.x, body.vel.z); var fy := yaw if figure._zielt > 0 or _swing > 0 or bv.length() < .6 else atan2(-bv.x, -bv.y); figure.rotation = Vector3(0, lerp_angle(figure.rotation.y, fy, 1 - exp(-14 * dt)), 0); figure.fig.schlag = _swing if waffe().is_empty() else 0.0
		var nass := world.gb(floori(body.pos.x), floori(body.pos.y + .9), floori(body.pos.z)) == 50; var dreh := wrapf(yaw - figure.rotation.y, -PI, PI); _am_boden = .12 if body.on_floor or climbing() else _am_boden - dt
		figure.pose(bv.length(), dt, {"boden": _am_boden > 0 or nass, "vy": body.vel.y, "winkel": atan2(-bv.x, -bv.y) - figure.rotation.y, "nick": pitch * .8, "dreh": dreh if absf(dreh) < 1.7 else 0.0, "nass": nass})
		_trage()
		if is_instance_valid(_carry): _carry.transform = figure.fig.hand() * Transform3D(Basis().scaled(Vector3.ONE * .26), Vector3(0, -.18, -.02))
		var fl := world.light_at(body.pos + Vector3(0, 1, 0)); figure.mat.set_shader_parameter("lsky", fl.x); figure.mat.set_shader_parameter("lblk", fl.y); figure.mat.set_shader_parameter("flash", 1.0 if _hurt_t > .04 else 0.0)
	var l := world.light_at(cam.global_position); var hell := maxf(l.x * (.55 if game.sky.is_night else 1.0), l.y); RenderingServer.global_shader_parameter_set("g_head", clampf((.42 - hell) * 2.2, 0, .8) if riding == null else (.55 if game.sky.is_night else 0.0))
	for m: ShaderMaterial in [hand_mat, hand_tool_mat]: m.set_shader_parameter("lsky", l.x); m.set_shader_parameter("lblk", l.y)
	if held() != _hand_id: _set_hand(held())
	_swing = maxf(0, _swing - dt * 4.5); var s := sin(_swing * PI) if waffe().is_empty() else 0.0
	hand.position = Vector3(lerpf(.44, .0, ziel) - s * .12 + cos(_bob * 1.3) * .012 * (1 - ziel), lerpf(-.3, -.2, ziel) + s * .06 + absf(sin(_bob * 1.3)) * .016 * (1 - ziel) - (.25 if laedt > 0 else 0.0), -.74 - s * .14 + _kick * .09); if held() == 0: hand.position += Vector3(.02, .15, -.04)
	hand.rotation = Vector3(-s * .9 + _kick * .09, s * .25, 0)

var _schulter := .6
var _am_boden := 0.0
## Freie Strecke für die Kamera. Zäune, Glas, Laub, Masten und Gerüste stören nicht
func _platz(o: Vector3, d: Vector3, l: float) -> float:
	var frei := _strecke(o, d, l); var r := frei
	# Nie mitten in einem Zaun, Ast oder Gerüst stehen bleiben: lieber ein Stück näher heran
	while r > 1.1 and _eng(o + d * r): r -= .2
	return r if r > 1.1 else frei

func _eng(p: Vector3) -> bool:
	for x: float in [-.28, .28]:
		for z: float in [-.28, .28]:
			for y: float in [-.2, .2]:
				var id := world.gb(floori(p.x + x), floori(p.y + y), floori(p.z + z))
				if id != 0 and id != 50: return true
	return false

func _strecke(o: Vector3, d: Vector3, l: float) -> float:
	var weg := 0.0
	for i in 5:
		var h := world.ray(o + d * weg, d, l - weg)
		if h.is_empty(): return l
		if DB.opaque[h.id] == 1 and h.id != 47: return weg + h.t
		weg += maxf(h.t, 0) + .55
		if weg >= l: return l
	return weg

## Waffe oder Werkzeug steckt im Netz der Figur, Blöcke hängen als kleines Teil daran
func _trage() -> void:
	if _carried == held(): return
	_carried = held(); var k := held_key(); var tool := k if held() and not DB.is_block(held()) and Toon.tool_parts(k).size() else ""; figure.ruesten(tool)
	if is_instance_valid(_carry): _carry.queue_free(); _carry = null
	if held() and DB.is_block(held()): _carry = MeshInstance3D.new(); _carry.mesh = Toon.block_mesh(held()); _carry.material_override = hand_mat; _carry.scale = Vector3.ONE * .24; figure.add_child(_carry)

func _set_hand(id: int) -> void:
	_hand_id = id; hand_mesh.mesh = null; hand_mesh.transform = Transform3D.IDENTITY
	if id == 0: return
	if DB.is_block(id): hand_mesh.mesh = Toon.block_mesh(id); hand_mesh.material_override = hand_mat; hand_mesh.scale = Vector3.ONE * .3; hand_mesh.rotation = Vector3(.1, .7, 0); hand_mesh.position = Vector3(0, -.06, 0); return
	var parts := Toon.tool_parts(DB.items[id].key)
	if parts.size():
		hand_mesh.mesh = Toon.mesh(parts); hand_mesh.material_override = hand_tool_mat; hand_mesh.position = Vector3(0, 0, -.05)
		if DB.items[id].get("tool") != null: hand_mesh.rotation = Vector3(.9, 0, 0)
	else:
		var q := QuadMesh.new(); q.size = Vector2(.27, .27); hand_mesh.mesh = q; var m := StandardMaterial3D.new(); m.albedo_texture = DB.icon3d(id); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hand_mesh.material_override = m

func _target() -> void:
	hit = world.ray(eye(), look(), REACH) if riding == null else {}
	target.visible = not hit.is_empty() and game.playing() and riding == null and waffe().is_empty() and not game.plan.aktiv()
	if target.visible: target.global_position = Vector3(hit.pos) + Vector3.ONE * .5

# ---------- Abreißen ----------
func dig_time(id: int) -> float:
	var bl: Dictionary = DB.blocks[id]
	if bl.hard < 0: return INF
	var it: Dictionary = DB.items.get(held(), {}); var sp := 1.0; var lvl := 0
	if it.get("tool") == "hammer": sp = it.speed; lvl = int(it.lvl)
	if id == 57 and game.crew.hat("dieb"): return 2.6
	if lvl < int(bl.lvl): return INF
	return bl.hard * .55 / sp

func _digging(dt: float) -> void:
	var reach := 2.6; var far := reach if hit.is_empty() else minf(reach, hit.t)
	var m := game.people.hit(eye(), look(), far + .4)
	if m and m.job != "freund":
		if _cool <= 0:
			_cool = .42; _swing = 1.0; _waffe_t = 1.5; var it: Dictionary = DB.items.get(held(), {}); m.treffer(12 + (float(it.speed) * 14 if it.get("tool") == "schlag" else 26.0 if it.get("tool") == "hammer" else 0.0), pos(), self, 5); Sfx.at("rums", m.body.pos, .7)
			if m.job in ["gehen", "stehen", "laden", "tanz"] and m.tot < 0: game.police.crime("Schlägerei", 1, 14)
		return
	var c := game.traffic.hit(eye(), look(), far + .6)
	if c.size() and (hit.is_empty() or c.t < hit.t):
		if _cool <= 0: _cool = .45; _swing = 1.0; Sfx.at("hieb_metall", c.car.body.pos, .8); game.fx.funken(eye() + look() * c.t, Color("ffd35a"), 6); c.car.schaden(5 + float(DB.items.get(held(), {}).get("speed", 1.0)) * 2, self)
		return
	if hit.is_empty(): _dig = 0; return
	if hit.pos != _dig_pos: _dig = 0; _dig_pos = hit.pos
	var tt := dig_time(hit.id)
	if _swing <= 0: _swing = 1.0; Sfx.at("hieb_" + str(DB.blocks[hit.id].snd), Vector3(hit.pos), .5); game.fx.chips(Vector3(hit.pos) + Vector3.ONE * .5 + Vector3(hit.normal) * .5, hit.id, 3)
	if tt == INF:
		if DB.blocks[hit.id].hard > 0 and _cool <= 0: _cool = 3; Bus.toast.emit("Zu hart. Hier hilft Dynamit oder ein Bohrhammer", "dynamit")
		return
	_dig += dt / tt; tmat.set_shader_parameter("progress", _dig)
	if _dig >= 1: var p: Vector3i = hit.pos; var id: int = hit.id; _dig = 0; _dig_pos.y = -99; break_block(p, id)

func break_block(p: Vector3i, id: int) -> void:
	var bl: Dictionary = DB.blocks[id]; var c := Vector3(p) + Vector3.ONE * .5; var eigen := world.placed.has(p)
	world.set_block(p, 0, true, true); game.fx.chips(c, id, 14); Sfx.at("weg_" + str(bl.snd), Vector3(p), .9)
	var up := p + Vector3i.UP; var u := world.gv(up); if u and DB.kind[u] == DB.K_CROSS: break_block(up, u)
	match str(bl.key):
		"kiste": game.loot(p)
		"automat": game.fx.geld(c, randi_range(240, 420), 9); Bus.quest_event.emit("automat", 1); game.police.crime("Automat geknackt", 2)
		"tresor" when game.coups.tresor(p, true): pass
		"vitrine": game.fx.drop(c, DB.id("schmuck"), 1); game.police.crime("Einbruch", 1)
		"tresor": game.fx.geld(c, randi_range(900, 1600), 12); Bus.quest_event.emit("tresor", 1); if randf() < .6: game.fx.drop(c, DB.id("schmuck"), 1)
		"kamera": game.give(DB.id("elektronik"), 1); Bus.quest_event.emit("kamera", 1)
		_:
			if bl.drop != "": game.give(DB.id(bl.drop), 1); Bus.quest_event.emit("ab_" + str(bl.drop), 1)
			if bl.snd == "metall" and randf() < .35: game.give(DB.id("schrott"), 1)
			if bl.key in ["teppich", "polster"]: game.give(DB.id("tuch"), 1)
	if not eigen and not bl.key in ["automat", "tresor"]: game.police.sachschaden(p)

# ---------- Benutzen ----------
const USABLE: Array[String] = ["kiste", "werkbank", "aufzug", "dynamit", "fahnenmast", "kasse", "tresen", "dj", "drucker", "server", "roulette", "schild", "beutetresor", "waffenschrank", "planungstisch", "stahltuer", "stahltuer_auf", "geheimregal", "geheimregal_auf", "tunneltor", "lager", "fabrik", "klingel", "rezeption"]
## Zielhilfe am Handy: was man benutzen kann, muss nur ungefähr vor einem stehen
func seek() -> Array:
	var o := [null, null, {}]; var id := held(); if not game.touch.on or riding or (id and DB.is_block(id)): return o
	if hit.size() and DB.blocks[hit.id].key in USABLE: return o
	var from := pos() + Vector3(0, 1, 0); var f := look(); f.y = 0; f = f.normalized(); var best := .0
	for l: Array in [[0, game.people.all(), 3.4], [1, game.traffic.cars(), 4.8]]:
		for n: Node3D in l[1]:
			if n is Person and (n.tot >= 0 or n.job == "gang"): continue
			var v := n.position - pos(); v.y = 0; var d := v.length()
			if d > l[2] or d < .1: continue
			var c := v.normalized().dot(f); if c > .6 and c - d * .05 > best: best = c - d * .05; o = [null, null, {}]; o[l[0]] = n
	if best > 0: return o
	var bd := 9.0
	for x in range(-1, 2): for y in range(-1, 2): for z in range(-1, 2):
		var c := Vector3i((from + f * 1.3 + Vector3(x, y, z)).floor()); var b := world.gv(c); if b == 0 or not DB.blocks[b].key in USABLE: continue
		var d := (Vector3(c) + Vector3.ONE * .5).distance_to(from + f * .8); if d < bd: bd = d; o[2] = {"pos": c, "normal": Vector3i.UP, "id": b, "t": d}
	return o

func _use(fresh: bool) -> void:
	if riding: return
	if game.plan.aktiv():
		if fresh: _place_cool = .4; game.plan.setzen()
		return
	var key := held_key(); var it: Dictionary = DB.items.get(held(), {}); var rechts := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not game.touch.on
	if waffe().size() and rechts: return           # rechte Maustaste legt an
	if fresh:
		var far := 4.4 if hit.is_empty() else minf(4.4, hit.t); var soft := seek(); var who := game.people.hit(eye(), look(), far); var ch := game.traffic.hit(eye(), look(), far); var car: Vehicle = ch.get("car")
		if not who and not car: who = soft[0]; car = soft[1]
		if not who and not car and soft[2].size(): hit = soft[2]
		if who and (not car or ch.is_empty() or who.body.pos.distance_to(pos()) < car.body.pos.distance_to(pos())):
			_place_cool = .5
			if who.job == "laden" and waffe().size(): _waffe_t = 3; game.people.ueberfall(who)
			else: game.people.talk(who)
			return
		if car: _place_cool = .5; game.traffic.enter(car); return
		match key:
			"doener", "verband":
				if hp < 100: heal(30 if key == "doener" else 100); inv.take_slot(sel); Sfx.play("mampf" if key == "doener" else "setz_erde"); _place_cool = .5; _swing = 1; return
			"weste": if panzer < 100: panzer = 100; inv.take_slot(sel); Sfx.play("nachladen"); _place_cool = .5; return
			"granate": inv.take_slot(sel); _place_cool = .6; _swing = 1; _waffe_t = 3; game.kampf.werfen("granate", pos() + Vector3(0, 1.5, 0) + look() * .6, look() * 15 + Vector3(0, 4, 0) + body.vel * .4, self); return
	if hit.is_empty(): return
	var p: Vector3i = hit.pos; var id: int = hit.id; var bk := str(DB.blocks[id].key)
	if fresh and not Input.is_action_pressed("crouch"):
		_place_cool = .25
		match bk:
			"kiste": world.set_block(p, 0, true, true); game.loot(p); Sfx.at("kiste", Vector3(p)); return
			"werkbank": game.open_phone("werkbank"); return
			"planungstisch": game.open_phone("coups"); return
			"beutetresor": game.versteck.abliefern(); return
			"waffenschrank": game.versteck.schrank(); return
			"tunneltor": game.schmuggel.tor_info(p); return
			"lager", "fabrik": game.open_phone("handel"); return
			"stahltuer", "stahltuer_auf", "geheimregal", "geheimregal_auf": game.versteck.tuer(p); return
			"dynamit": game.kampf.zuende(p); Bus.toast.emit("Weg hier!", "dynamit"); _place_cool = .6; return
			"fahnenmast": game.gangs.am_mast(p); return
			"aufzug": game.fahrstuhl(p, Vector3i(hit.normal)); _place_cool = .7; return
			"schild": game.reich.schild(p); return
			"kasse", "tresen", "dj", "drucker", "server", "roulette", "klingel", "rezeption": if game.reich.betriebe.has(p): game.open_phone("reich"); return
		if key == "spraydose" and DB.solid[id] == 1 and hit.normal.y == 0: _place_cool = .5; inv.take_slot(sel); game.reich.spruehen(p, Vector3i(hit.normal)); return
	if not DB.is_block(held()): return
	var at: Vector3i = p if DB.kind[id] == DB.K_CROSS else p + Vector3i(hit.normal); var cur := world.gv(at)
	if cur != 0 and cur != 50 and DB.kind[cur] != DB.K_CROSS or DB.solid[held()] == 1 and _overlaps(at): return
	var nid := held(); inv.take_slot(sel); world.set_block(at, nid, true, true); _swing = 1; _place_cool = .14; Sfx.at("setz_" + str(DB.blocks[nid].snd), Vector3(at), .8); Bus.quest_event.emit("gesetzt_" + str(DB.blocks[nid].key), 1); game.reich.gesetzt(at, nid)

func _overlaps(c: Vector3i) -> bool: return AABB(body.pos - Vector3(HW, 0, HW), Vector3(HW * 2, HEIGHT, HW * 2)).grow(-.02).intersects(AABB(Vector3(c), Vector3.ONE))
