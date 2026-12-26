class_name Police
extends Node3D
## Fahndung mit fünf Sternen. Die Polizei weiß nur, was jemand gesehen hat: Kleidung, Auto und den letzten Ort.
var game: Main
var stars := 0
var known_outfit := -1
var known_car := ""
var last := Vector3.ZERO
var unseen := 0.0
var seen := false
var hot := 0.0
var arrest := 0.0
var _t := 0.0
var _siren := 0.0
var _grab := false
var _spawn_t := 0.0
var _kam: Vector3 = Vector3.INF
var _kam_t := 0.0

func _pl() -> Player: return game.player
func car_sig() -> String: return _pl().riding.sig() if _pl().riding else ""
func lose_time() -> float: return 10.0 + stars * 5.0
func recognized(d: float) -> bool:
	if _pl().riding: return known_car == car_sig() or d < 8 and known_outfit == _pl().outfit
	return known_outfit == _pl().outfit or d < 2.6 or known_outfit < 0 and known_car == "" and d < 9
func eyes() -> Vector3: return _pl().pos() + Vector3(0, 1.3, 0)
func officers() -> Array: return game.people.all().filter(func(p: Person) -> bool: return p.job == "cop" and p.tot < 0)
func patrol() -> Array: return game.traffic.cars().filter(func(c: Vehicle) -> bool: return c.cop and c.ai)

func watched(reach := 34.0, must_know := true) -> String:
	var e := eyes(); var w := game.world; var r := reach * (.72 if game.sky.is_night else 1.0)
	for c: Node3D in officers() + patrol():
		var d: float = c.body.pos.distance_to(_pl().pos())
		if d < (r if not c is Vehicle or not c.fliegt() else 44.0) and (not must_know or recognized(d) or c is Vehicle and c.fliegt()) and w.sees(c.body.pos + Vector3(0, 1.5, 0), e): return "cop"
	if _kam != Vector3.INF and _kam.distance_to(e) < 14 and (not must_know or recognized(20)) and w.gv(Vector3i(_kam.floor())) == 61 and w.sees(_kam + (e - _kam).normalized() * .95, e): return "kamera"
	return ""

## Eine Tat. Gemeldet wird sie nur, wenn sie jemand sieht
func crime(what: String, sev: int, reach := 24.0) -> void:
	if game.story.schonzeit(): return
	var by := watched(26, false)
	if by != "": report(what, sev, true); return
	var best: Person = null; var bd := reach
	for p: Person in game.people.all():
		if p.job in ["cop", "gang", "freund"] or p.tot >= 0 or p.calling > 0 or p == game.people.vega or p == game.people.manni: continue
		var d: float = p.body.pos.distance_to(_pl().pos())
		if d < bd and game.world.sees(p.body.pos + Vector3(0, 1.5, 0), eyes()): best = p; bd = d
	if best: best.call_police(what, sev); Bus.toast.emit("%s ruft die Polizei. Hau ab oder steck ihm 50 $ zu" % best.who, "kamera")
	elif stars > 0 and sev > 1: report(what, 1, false)
func gesehen(what: String, sev: int) -> void: if watched(26, false) != "": report(what, sev, true)

func report(what: String, sev: int, look := true) -> void:
	var vor := stars; stars = clampi(maxi(stars, sev) if stars < sev else stars + (1 if sev > 1 or randf() < .4 else 0), 1, 5); last = _pl().pos(); unseen = 0; hot = 0
	if look or vor == 0:
		if _pl().riding: known_car = car_sig()
		else: known_outfit = _pl().outfit
	if vor == 0: Sfx.play("sirene", .4); game.post("Stadtfunk", "Polizeimeldung: %s. Täter flüchtig." % what); _spawn_t = 1.5

func clear(why := "") -> void:
	if stars == 0: return
	var s := stars; stars = 0; known_car = ""; known_outfit = -1; arrest = 0; seen = false; Bus.quest_event.emit("entkommen", 1); Sfx.play("auftrag", .7)
	Bus.toast.emit(why if why != "" else "Abgehängt! Die Fahndung ist eingestellt", "dietrich"); game.reich.ruhm(s * s * 14, "Verfolgung überlebt")
	game.post(People.NAMES.pick_random(), ["Und weg war er. Die Polizei steht da wie bestellt und nicht abgeholt.", "Drei Streifenwagen, null Ergebnis.", "Hat jemand die Verfolgungsjagd gefilmt?"].pick_random())
	for p: Person in officers(): p.home = p.body.pos

func _process(dt: float) -> void:
	if not game.laeuft(): return
	arrest = arrest + dt / 1.7 if _grab else maxf(0, arrest - dt * .8); _grab = false
	if arrest >= 1: busted(); return
	_siren -= dt; _spawn_t -= dt; _kam_t -= dt
	if _kam_t <= 0: _kam_t = 1.0; _kam = game.world.nearest(61, eyes(), 1)
	if stars > 0 and _siren <= 0:
		_siren = 1.15
		for c: Vehicle in patrol(): if not c.fliegt() and c.body.pos.distance_to(_pl().pos()) < 70: Sfx.at("sirene", c.body.pos, .7); break
	_t -= dt
	if _t > 0: return
	_t = .2
	if stars == 0:
		for p: Person in officers(): if p.body.pos.distance_to(_pl().pos()) > 30: p.queue_free()
		return
	seen = watched() != ""
	if seen:
		unseen = 0; last = _pl().pos(); hot += .2
		if _pl().riding: known_car = car_sig()
		else: known_outfit = _pl().outfit
		if hot > 32 and stars < 4: hot = 0; stars += 1; Bus.toast.emit("Verstärkung rückt an", "kamera")
	else:
		unseen += .2; hot = maxf(0, hot - .1)
		if unseen > lose_time(): clear(); return
	if _spawn_t <= 0: _spawn_t = 1.6; _units()

func _units() -> void:
	var autos := patrol().filter(func(c: Vehicle) -> bool: return not c.fliegt()); var k := game.quality.folk
	if autos.size() < ceili([0, 1, 2, 3, 4, 5][stars] * maxf(k, .6)): _spawn_car("swat" if stars >= 4 and randf() < .45 else "polizei")
	if stars >= 3 and not patrol().any(func(c: Vehicle) -> bool: return c.fliegt()) and randf() < .4:
		var a := randf() * TAU; var v := Vehicle.neu(game, "heli", "1f6fd0", last + Vector3(cos(a) * 60, 34, sin(a) * 60), 0); v.ai = true; v.cop = true; game.traffic.add_child(v)

func _spawn_car(kind: String) -> void:
	var pp := _pl().pos()
	for i in 14:
		var k := Karte.bei(last) + Vector2i(randi_range(-2, 2), randi_range(-2, 2)); var d := randi() % 4; var nx := k + Vehicle.DV[d]
		if not Karte.fahrbar(k) or not Karte.fahrbar(nx): continue
		var p := Vehicle.lane(k, d, d).lerp(Vehicle.lane(nx, d, d), randf_range(.25, .75)); var w := p.distance_to(pp)
		if w < 34 or w > 86 or w < 56 and game.people._seen(p) or not game.world.is_loaded(floori(p.x), floori(p.z)) or game.world.box_hits(p, .9, 1.4): continue
		var v := Vehicle.neu(game, kind, "f4f4f0", p, atan2(-Vehicle.DV[d].x, -Vehicle.DV[d].y)); v.ai = true; v.cop = true; v.dir = d; v.corner = nx; v.speed = 9; game.traffic.add_child(v); return

func aussteigen(v: Vehicle) -> void:
	v.deployed = 2; var swat := v.kind == "swat"
	if officers().size() > roundi(9 * game.quality.folk): return
	for s: float in ([-1.8, 1.8] if not swat else [-1.8, 1.8, -2.8, 2.8]):
		var q := v.body.pos + Vector3(cos(v.yaw), 0, -sin(v.yaw)) * s + Vector3(0, .05, 0) as Vector3
		if game.world.box_hits(q, Person.HW, Person.H): continue
		var o := Person.make(game, q, "SWAT" if swat else "Polizei", People.SWAT_LOOK if swat else People.COP_LOOK); o.job = "cop"; o.home = v.body.pos; o.gun = "sturmgewehr" if swat else "pistole"; o.hp = 110 if swat else 60; o.maxhp = o.hp; game.people.add_child(o)

func goal() -> Vector3: return _pl().pos() if seen else last

func walk(p: Person, dt: float) -> Vector3:
	var pl := _pl(); var pp := pl.pos(); var d := (p.body.pos as Vector3).distance_to(pp)
	# Erst ab zwei Sternen wird geschossen, vorher wollen sie dich festnehmen
	if stars >= 2 and d < 40 and (recognized(d) or seen) and pl.hp > 0: 
		if stars == 2 and pl.riding == null and not pl.bewaffnet() and d < 12: pass
		else: return p.kampf(pl, dt)
	if d < 2.4 and recognized(d) and absf(p.body.pos.y - pp.y) < 2.2 and pl.hp > 0 and (pl.riding == null or absf(pl.riding.speed) < 2 and not pl.riding.fliegt()): _grab = true
	if d < 1.1: return Vector3.ZERO
	if randf() < dt * .14: p.sagt(["Stehen bleiben!", "Polizei!", "Hände weg vom Beton!", "Da ist er!"].pick_random() if seen else ["Wo ist er hin?", "Sucht den Block ab!", "Nichts zu sehen"].pick_random(), 2)
	var ziel := goal()
	if not seen: ziel += Vector3(sin(p.get_instance_id() * 1.7) * 6, 0, cos(p.get_instance_id() * 2.3) * 6)
	if p.stuck > 3 and stars >= 3:      # Rammbock gegen selbst gebaute Mauern
		p.stuck = 0; var c := Vector3i((p.body.pos + (ziel - p.body.pos as Vector3).normalized() * .9 + Vector3(0, .2, 0)).floor())
		for y in 2: var q := c + Vector3i(0, y, 0); var id := game.world.gv(q); if game.world.placed.has(q) and DB.hard[id] < 10: game.world.set_block(q, 0, false); game.fx.chips(Vector3(q) + Vector3.ONE * .5, id, 12); Sfx.at("weg_stein", Vector3(q), 1)
	return p._geh(ziel, 5.2 + minf(stars, 4) * .25, dt, .9 if seen else 1.5)

func busted() -> void:
	var fine := maxi(mini(game.money, 80), int(game.money * .12)); game.money -= fine; _reset(); game.jobs.cancel(); game.schwarz(1.6); Sfx.play("autsch")
	if game.player.riding: game.player.dismount()
	game.player.versetzen(Karte.WACHE, 0); game.hud.kapitel("Verhaftet!", "Kaution: %d $" % fine); game.post("Stadtfunk", "Festnahme nach Verfolgungsjagd. Der Täter war nach vier Minuten wieder draußen.")
func _reset() -> void:
	stars = 0; known_car = ""; known_outfit = -1; arrest = 0; seen = false
	for p: Person in officers(): p.queue_free()
	for c: Vehicle in patrol(): c.queue_free()

## Fremde Wände einreißen fällt erst auf, wenn es jemand sieht und es viele werden
var _schutt := 0
func sachschaden(_p: Vector3i) -> void:
	_schutt += 1
	if _schutt % 14 == 0 and watched(20, false) != "": report("Sachbeschädigung", 1)
