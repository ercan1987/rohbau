class_name Police
extends Node3D
## Fahndung mit sechs Sternen. Die Polizei weiß nur, was jemand gesehen hat:
## Kleidung, Auto und den letzten Ort. Sichtlinien laufen durch die Blockwelt, eine Mauer schützt also wirklich.
var game: Main
var stars := 0
var known_outfit := -1
var known_car := ""
var last := Vector3.ZERO
var unseen := 0.0
var seen := false
var hot := 0.0               # wie lange am Stück gesehen
var arrest := 0.0
var alarm := -1.0            # stiller Alarm im Tresor
var alarm_done := false
var _t := 0.0
var _siren := 0.0
var _grab := false

func _pl() -> Player: return game.player
func car_sig() -> String: return "" if not (_pl().riding is Vehicle) else "%s_%s" % [_pl().riding.color, _pl().riding.kind]
func lose_time() -> float: return 9.0 + stars * 4.0

func recognized(d: float) -> bool:
	if _pl().riding is Vehicle: return known_car == car_sig() or (d < 7 and known_outfit == _pl().outfit)
	if _pl().riding: return known_outfit == _pl().outfit and d < 14
	return known_outfit == _pl().outfit or d < 2.6

func eyes() -> Vector3: return _pl().pos() + Vector3(0, 1.3, 0)

func officers() -> Array: return game.people.all().filter(func(p: Person) -> bool: return p.job == "cop")
func patrol() -> Array: return game.traffic.cars().filter(func(c: Vehicle) -> bool: return c.cop and c.ai)
func robots() -> Array: return game.machines.all().filter(func(m: Machine) -> bool: return m.cop)

## Wer gerade hinsieht: "cop", "kamera" oder ""
func watched(reach := 26.0, must_know := true) -> String:
	var e := eyes(); var w := game.world; var r := reach * (.7 if game.sky.is_night else 1.0)
	for c: Node3D in officers() + patrol() + robots():
		var d: float = c.body.pos.distance_to(_pl().pos())
		if d < r and (not must_know or recognized(d)) and w.sees(c.body.pos + Vector3(0, 1.5 if not c is Machine else .2, 0), e): return "cop"
	var cam := w.nearest(71, e, 1)
	if cam != Vector3.INF and cam.distance_to(e) < 14 and (not must_know or recognized(20)) and _cam_sees(cam, e): return "kamera"
	return ""

func _cam_sees(c: Vector3, e: Vector3) -> bool: return game.world.sees(c + (e - c).normalized() * .95, e)

## Eine Tat. Gemeldet wird sie nur, wenn sie jemand sieht
func crime(what: String, sev: int, reach := 22.0) -> void:
	var by := watched(24, false)
	if by != "":
		report(what, sev, true); Bus.toast.emit("Die Polizei hat dich gesehen!" if by == "cop" else "Eine Kamera hat dich gefilmt!", "kamera"); return
	var best: Person = null
	for p: Person in game.people.all():
		if p.job == "cop" or p == game.people.rita or p.calling > 0: continue
		var d: float = p.body.pos.distance_to(_pl().pos())
		if d < reach and (best == null or d < best.body.pos.distance_to(_pl().pos())) and game.world.sees(p.body.pos + Vector3(0, 1.5, 0), eyes()): best = p
	if best: best.call_police(what, sev); Bus.toast.emit("%s ruft die Polizei! Hau ab oder steck ihm 50 € zu" % best.who, "kamera")
	else: Bus.toast.emit("Keine Zeugen", "dietrich")

func crime_seen_by_cops(what: String, sev: int) -> void:
	if watched(24, false) != "": report(what, sev, true)

func report(what: String, sev: int, look := true) -> void:
	var before := stars
	stars = mini(6, stars + sev); last = _pl().pos(); unseen = 0; hot = 0
	if look:
		if _pl().riding is Vehicle: known_car = car_sig()
		else: known_outfit = _pl().outfit
	if before == 0: Sfx.play("schicht", .35); game.post("Stadtfunk", "Polizeimeldung: %s. Täter flüchtig." % what)

func clear(why := "") -> void:
	if stars == 0: return
	stars = 0; known_car = ""; known_outfit = -1; arrest = 0; seen = false
	Bus.quest_event.emit("entkommen", 1); Sfx.play("auftrag", .7)
	Bus.toast.emit(why if why != "" else "Abgehängt! Die Fahndung ist eingestellt", "schluessel_blau")
	game.post(People.NAMES.pick_random(), ["Und weg war er. Die Polizei steht da wie bestellt und nicht abgeholt.", "Drei Streifenwagen, null Ergebnis.", "Hat jemand die Verfolgungsjagd gefilmt?"].pick_random())
	for m: Machine in robots(): m.queue_free()

func _process(dt: float) -> void:
	if not game.active or game.paused or game.intro > 0: return
	if alarm > 0:
		alarm -= dt
		if alarm <= 0:
			report("Einbruch in den Tresor der Konzernbank", 3, filmed); Sfx.play("alarm")
			Bus.toast.emit("Alarm! " + ("Die Kamera hat deine Kleidung gefilmt" if filmed else "Aber niemand weiß, wie du aussiehst"), "kamera")
	arrest = arrest + dt / 1.9 if _grab else maxf(0, arrest - dt * .8)
	_grab = false
	if arrest >= 1: busted(); return
	_siren -= dt
	if stars > 0 and _siren <= 0:
		_siren = 1.15
		for c: Vehicle in patrol():
			if c.body.pos.distance_to(_pl().pos()) < 60: Sfx.at("sirene", c.body.pos, .8 * clampf(1.6 - c.body.pos.distance_to(_pl().pos()) / 40, .35, 1)); break
	_t -= dt
	if _t > 0: return
	_t = .2
	_film()
	if stars == 0:
		for p: Person in officers(): if p.body.pos.distance_to(_pl().pos()) > 24 and p.goal == Vector3.INF: p.queue_free()
		return
	seen = watched() != ""
	if seen:
		unseen = 0; last = _pl().pos(); hot += .2
		if _pl().riding is Vehicle: known_car = car_sig()
		else: known_outfit = _pl().outfit
		if hot > 30 and stars < 5: hot = 0; stars += 1; Bus.toast.emit("Verstärkung rückt an", "kamera")
	else:
		unseen += .2; hot = maxf(0, hot - .1)
		if unseen > lose_time(): clear(); return
	_units()

## Die Tresorkamera filmt dich, solange sie heil ist
var filmed := false
func _film() -> void:
	var v := Vector3(51.5, 34, 51.5)
	if filmed or _pl().pos().distance_to(v) > 7: return
	var c := game.world.nearest(71, v, 1)
	if c != Vector3.INF and c.y < 38 and _cam_sees(c, eyes()): filmed = true

func _units() -> void:
	if patrol().size() < [0, 1, 2, 3, 3, 4, 4][stars]: _spawn_car()
	var rb := robots(); var dr := rb.filter(func(m: Machine) -> bool: return m.kind == "drohne").size()
	if dr < [0, 0, 0, 0, 1, 1, 2][stars]: _spawn_robot("drohne")
	if stars >= 5 and rb.size() - dr < 1: _spawn_robot("bagger")

func _spawn_robot(k: String) -> void:
	var a := randf() * TAU; var p := last + Vector3(cos(a) * 34, 0, sin(a) * 34)
	if not game.world.is_loaded(floori(p.x), floori(p.z)): return
	p.y = game.world.top_y(floori(p.x), floori(p.z)) + (12.0 if k == "drohne" else 1.1)
	if game.world.box_hits(p, .8, 1.9): return
	var m := Machine.make(k, game, p); m.cop = true; game.machines.add_child(m)

func _spawn_car() -> void:
	var g := game.world.gen; var pp := _pl().pos()
	for i in 14:
		var k := Vector2i(floori(last.x / 32), floori(last.z / 32)) + Vector2i(randi_range(-2, 2), randi_range(-2, 2)); var d := randi() % 4; var nx := k + Vehicle.DV[d]
		if g.biome(k) == "wild" or g.biome(nx) == "wild": continue
		var p := Vehicle.lane(k, d, d).lerp(Vehicle.lane(nx, d, d), randf_range(.2, .8)); p.y = 41.05
		if p.distance_to(pp) < 36 or p.distance_to(pp) > 80 or not game.world.is_loaded(floori(p.x), floori(p.z)) or game.world.box_hits(p, Vehicle.HW, Vehicle.HGT): continue
		var v := Vehicle.new(); v.game = game; v.ai = true; v.cop = true; v.kind = "polizei"; v.color = "blau"
		v.body.pos = p; v.yaw = atan2(-Vehicle.DV[d].x, -Vehicle.DV[d].y); v.dir = d; v.corner = nx; game.traffic.add_child(v); return

func goal() -> Vector3: return _pl().pos() if seen else last

## Bewegung eines Beamten zu Fuß, liefert die waagerechte Geschwindigkeit
func walk(p: Person, dt: float) -> Vector3:
	var pp := _pl().pos(); var to := (goal() if stars > 0 else p.home) - p.body.pos as Vector3; var flat := Vector3(to.x, 0, to.z)
	var d: float = p.body.pos.distance_to(pp)
	if stars > 0 and d < 2.3 and recognized(d) and absf(p.body.pos.y - pp.y) < 2.2:
		var slow: bool = _pl().riding == null or absf(_pl().riding.get("speed") if _pl().riding is Vehicle else 0.0) < 1.5
		if slow and _pl().hp > 0:
			_grab = true
		if d < 1.1: return Vector3.ZERO
	if flat.length() < (1.0 if seen else 4.0 + (p.get_instance_id() % 5)): p.goal = Vector3.INF; return Vector3.ZERO
	p.goal = p.body.pos
	var dir := flat.normalized()
	if p.body.hit_wall:
		p.stuck += dt
		if p.stuck > .5: dir = dir.rotated(Vector3.UP, 1.3 if int(p.stuck * .6 + p.get_instance_id() % 2) % 2 else -1.3)
		if p.stuck > 3.2 and stars >= 3:      # Rammbock gegen selbst gebaute Mauern
			p.stuck = 0
			var c := Vector3i((p.body.pos + flat.normalized() * .8 + Vector3(0, .2, 0)).floor())
			for y in 2:
				var q := c + Vector3i(0, y, 0); var id := game.world.gv(q)
				if game.world.placed.has(q) and DB.blocks[id].hard >= 0: game.world.set_block(q, 0); game.fx.chips(Vector3(q) + Vector3.ONE * .5, id, 12); Sfx.at("weg_stein", Vector3(q), 1)
	else: p.stuck = maxf(0, p.stuck - dt)
	p.yaw = lerp_angle(p.yaw, atan2(-dir.x, -dir.z), 1 - exp(-9 * dt))
	if randf() < dt * .12 and stars > 0: p.shout(["Stehen bleiben!", "Polizei!", "Hände weg vom Beton!", "Da ist er!"].pick_random() if seen else ["Wo ist er hin?", "Such die Baustelle ab!", "Nichts zu sehen"].pick_random(), 2)
	return dir * (5.0 + minf(stars, 4) * .25 if stars > 0 else 1.6)

func busted() -> void:
	var fine := maxi(mini(game.money, 40), int(game.money * .2)); game.money -= fine
	var b := game.player.inv.count(DB.id("beute")); if b > 0: game.player.inv.take(DB.id("beute"), b)
	stars = 0; known_car = ""; known_outfit = -1; arrest = 0; alarm = -1; game.jobs.cancel()
	for m: Machine in robots(): m.queue_free()
	for p: Person in officers(): p.queue_free()
	game.fade.color.a = 1; Sfx.play("autsch")
	if game.player.riding: game.player.dismount()
	game.player.body.pos = Vector3(84.5, 41.05, 13.5); game.player.body.vel = Vector3.ZERO; game.player.yaw = 0; game.player._fall_from = 41
	game.hud.chapter("Verhaftet!", "Strafe: %d €" % fine); game.post("Stadtfunk", "Festnahme nach Verfolgungsjagd. Der Täter baut angeblich gerade einen Fernsehturm.")
	if b > 0: Bus.toast.emit("Die Lohngelder liegen wieder im Tresor", "beute"); game.refill_vault()
	game.create_tween().tween_property(game.fade, "color:a", 0.0, 1.6)
