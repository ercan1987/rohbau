class_name Jobs
extends Node
## Jobs aus dem Handy. Immer nur einer zur Zeit. Dazu Mannis Werkstatt: hineinfahren, neue Farbe, neue Identität.
const LIST: Dictionary = {
	"wagen": {"title": "Wagen auf Bestellung", "by": "Manni", "pay": "900 bis 3.500 $", "text": "Manni braucht ein bestimmtes Auto. Knacken oder von der Straße holen, Polizei abhängen, in der Werkstatt abstellen."},
	"rennen": {"title": "Straßenrennen", "by": "Aylin", "pay": "bis 2.500 $", "text": "Drei Gegner, acht Kreuzungen, keine Regeln. Du musst in einem Auto sitzen."},
	"kurier": {"title": "Heiße Ware", "by": "Vega", "pay": "500 bis 1.200 $", "text": "Paket abholen, abliefern. Unterwegs wollen es dir ein paar Leute wegnehmen."},
	"taxi": {"title": "Schwarztaxi", "by": "Tante Hilde", "pay": "300 bis 900 $", "text": "Jemand muss dringend irgendwohin. Du brauchst ein Auto."},
	"jagd": {"title": "Kopfgeld", "by": "Ein Unbekannter", "pay": "1.500 $", "text": "Drei schwer bewaffnete Störenfriede an einer Kreuzung. Räum auf, bevor die Polizei es tut."}}
const GARAGE := Rect2(12.6, 44.4, 9.0, 16.8)   # halb drin zählt schon
var game: Main
var cur := ""
var step := 0
var a := Vector3.ZERO
var b := Vector3.ZERO
var pay := 0
var left := 0.0
var want := ""
var points: Array[Vector3] = []
var rivals: Array = []
var mark := Vector3.INF
var line := ""
var fertig := 0
var _guest: Person = null
var _t := 0.0
var _spray := 0.0
var free_spray := true
var _ziele: Array = []

func in_garage(p: Vector3) -> bool: return GARAGE.has_point(Vector2(p.x, p.z)) and p.y < 28 and p.y > 23
func _corner(near: float, far: float, from: Vector3) -> Vector3:
	var best := Vector3.ZERO; var bd := INF
	for i in 60:
		var k := Vector2i(randi_range(-5, 5), randi_range(-5, 4)); var p := Vector3(k.x * 32 + 9.5, Karte.Y, k.y * 32 + 9.5); var d := p.distance_to(from)
		if d >= near and d <= far: return p
		if absf(d - near) < bd and d > 30: bd = absf(d - near); best = p
	return best

func start(k: String) -> void:
	if cur != "": Bus.toast.emit("Bring erst den laufenden Job zu Ende", "schluessel"); return
	var pp := game.player.pos()
	if k in ["taxi", "rennen"] and (not game.player.riding or game.player.riding.fliegt()): Bus.toast.emit("Dafür musst du in einem Auto sitzen", "schluessel"); return
	cur = k; step = 0; mark = Vector3.INF
	match k:
		"wagen": want = "limousine" if fertig == 0 else ["limousine", "gelaende", "sportwagen", "pickup", "transporter", "motorrad"].pick_random(); pay = int(500 + Vehicle.KINDS[want].preis * .32); Bus.say.emit("Manni", "Ich brauch: %s. Farbe egal. Woher du ihn hast, will ich nicht wissen." % Vehicle.KINDS[want].name, People.MANNI)
		"kurier": a = _corner(60, 120, pp); b = _corner(130, 260, a); pay = 300 + int(a.distance_to(b) * 3.4)
		"taxi": a = _corner(50, 100, pp); b = _corner(130, 260, a); pay = 200 + int(a.distance_to(b) * 2.6)
		"rennen": _race()
		"jagd": a = _corner(90, 170, pp); pay = 1500
	Bus.quest_event.emit("job_%s_start" % k, 1); Sfx.play("auftrag", .6)
func cancel() -> void:
	if cur == "": return
	_end(); Bus.toast.emit("Job abgebrochen", "schluessel")
func _end() -> void:
	cur = ""; mark = Vector3.INF; line = ""; points.clear(); _ziele.clear()
	if is_instance_valid(_guest): _guest.queue_free()
	for r: Variant in rivals: if is_instance_valid(r): r.race = false
	rivals.clear()
func _win(t: String, fame := 40) -> void:
	fertig += 1; game.earn(pay, t); game.reich.ruhm(fame, ""); Bus.quest_event.emit("job_fertig", 1); Bus.quest_event.emit("job_%s_fertig" % cur, 1)
	game.post(LIST[cur].by, {"wagen": "Feiner Wagen. Der hat hier nie gestanden, klar?", "kurier": "Paket da, Kunde glücklich, Kurier verschwitzt.", "taxi": "Fünf Sterne. Der Fahrer hat nur zweimal den Bordstein geküsst.", "rennen": "Was für ein Rennen! Revanche?", "jagd": "Sauber. Die Straße atmet auf."}[cur]); _end()

func _race() -> void:
	# Los geht es in Fahrtrichtung zur nächsten Kreuzung
	var pv: Vehicle = game.player.riding; var h := pv.heading(); var pp := pv.body.pos as Vector3; var d := (0 if h.x > 0 else 1) if absf(h.x) > absf(h.z) else (2 if h.z > 0 else 3); var fx := (pp.x - 5) / 32; var fz := (pp.z - 5) / 32
	var k := Vector2i(roundi(fx), roundi(fz))
	match d:
		0: k.x = floori(fx + .25) + 1
		1: k.x = ceili(fx - .25) - 1
		2: k.y = floori(fz + .25) + 1
		3: k.y = ceili(fz - .25) - 1
	k = k.clamp(Vector2i(-6, -6), Vector2i(5, 4)); points = [Vector3(k.x * 32 + 5, 25, k.y * 32 + 5)]; var lanes: Array[Vector3] = []; var prev := d
	for i in 7:
		var opt: Array[int] = []
		for e in 4: if e != (prev ^ 1) and Karte.fahrbar(k + Vehicle.DV[e]): opt.append(e)
		d = prev if prev in opt and randf() < .55 else opt.pick_random()
		lanes.append(Vehicle.lane(k, prev, d)); k += Vehicle.DV[d]; prev = d; points.append(Vector3(k.x * 32 + 5, 25, k.y * 32 + 5))
	lanes.append(points[-1]); pay = 2500; left = 3.0
	for i in 3:
		var o := Vector3.INF
		for f: float in [6.0, -6.0, 12.0, -12.0, 18.0]:
			var q: Vector3 = pv.body.pos + pv.heading() * f + pv.heading().cross(Vector3.UP) * (0.0 if i != 1 else 2.6)
			if not game.world.box_hits(q, .9, 1.4) and not game.traffic.cars().any(func(c: Vehicle) -> bool: return c.body.pos.distance_to(q) < 4.8): o = q; break
		if o == Vector3.INF: continue
		var v := Vehicle.neu(game, ["sportwagen", "flitzer", "motorrad"][i], ["f4b41a", "2f9e5b", "7c4dd6"][i], o, pv.yaw); v.ai = true; v.race = true; v.hold = true; v.way = lanes.duplicate(); v.dir = prev; v.corner = k; game.traffic.add_child(v); rivals.append(v)

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_werkstatt(dt)
	if cur == "": return
	var pp := game.player.pos(); var car: Vehicle = game.player.riding
	match cur:
		"wagen":
			if car and car.kind == want and not car.cop:
				if step == 0: step = 1; Bus.quest_event.emit("job_wagen", 1)
				if game.police.stars > 0: line = "Häng die Polizei ab"; mark = Vector3.INF
				else:
					line = "Stell ihn in Mannis Werkstatt ab"; mark = Karte.WERKSTATT + Vector3(0, 2, 5)
					if in_garage(pp) and absf(car.speed) < 1.5: _abgeben(car)
			else:
				line = "Besorg: %s" % Vehicle.KINDS[want].name; _t -= dt
				if _t <= 0: _t = .5; mark = _find(want)
		"kurier":
			if step == 0:
				line = "Hol das Paket ab"; mark = a + Vector3(0, 1.8, 0)
				if pp.distance_to(a) < 5: step = 1; left = a.distance_to(b) / 7.0 + 24; Sfx.play("plopp"); Bus.toast.emit("Ware an Bord. Und da kommen schon die ersten Interessenten", "kiste"); _hinterhalt(a, 2)
			else:
				left -= dt; line = "Liefere das Paket ab: noch %d s" % ceili(left); mark = b + Vector3(0, 1.8, 0)
				if pp.distance_to(b) < 5.5: _win("Heiße Ware")
				elif left <= 0: Bus.toast.emit("Zu spät. Der Kunde ist sauer", "kiste"); _end()
		"taxi":
			if step == 0:
				line = "Hol den Fahrgast ab"; mark = a + Vector3(0, 2, 0)
				if not is_instance_valid(_guest) and game.world.is_loaded(floori(a.x), floori(a.z)): _guest = Person.make(game, a + Vector3(0, .05, 0), People.NAMES.pick_random()); _guest.job = "stehen"; game.people.add_child(_guest); _guest.sagt("Taxi!", 60)
				if car and absf(car.speed) < 1.8 and pp.distance_to(a) < 8:
					step = 1; left = a.distance_to(b) / 6.5 + 20; var l := {}; var n := "Fahrgast"
					if is_instance_valid(_guest): l = _guest.look; n = _guest.who; _guest.queue_free()
					Bus.say.emit(n, ["Bitte schnell, ich hab den Herd angelassen!", "Fahren Sie so, dass es ins Internet kommt.", "Kein Wort zu meinem Chef. Und Gas!"].pick_random(), l if l.size() else People.MANNI)
			else:
				left -= dt; line = "Fahr den Gast ans Ziel" + (": noch %d s für das Trinkgeld" % ceili(left) if left > 0 else ""); mark = b + Vector3(0, 2, 0)
				if car and absf(car.speed) < 1.8 and pp.distance_to(b) < 9: pay += 200 if left > 0 else 0; _win("Taxifahrt")
		"jagd":
			line = "Schalte die Störenfriede aus"; mark = a + Vector3(0, 2, 0)
			if step == 0 and pp.distance_to(a) < 56 and game.world.is_loaded(floori(a.x), floori(a.z)): step = 1; _hinterhalt(a, 4)
			if step == 1:
				_ziele = _ziele.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0)
				if _ziele.is_empty(): _win("Kopfgeld", 70)
				else: mark = _ziele[0].body.pos + Vector3(0, 2.2, 0); line = "Noch %d übrig" % _ziele.size()
		"rennen":
			if step == 0:
				left -= dt; line = "Start in %d" % ceili(left); mark = points[0] + Vector3(0, 2, 0)
				if car: car.speed = 0; car.body.vel = Vector3.ZERO
				if left <= 0:
					step = 1; Sfx.play("hupe"); Bus.toast.emit("Los!", "schluessel")
					for r: Variant in rivals: if is_instance_valid(r): r.hold = false
			elif not car: Bus.toast.emit("Ausgestiegen heißt ausgeschieden", "schluessel"); _end()
			else:
				var da := rivals.filter(func(r: Variant) -> bool: return is_instance_valid(r) and (r.way.is_empty() or not r.race)).size(); var rest := points.size()
				var platz := da + rivals.filter(func(r: Variant) -> bool: return is_instance_valid(r) and r.race and r.way.size() > 0 and (r.way.size() < rest or r.way.size() == rest and r.body.pos.distance_to(points[0]) < pp.distance_to(points[0]))).size() + 1
				line = "Kontrollpunkt %d von 8, Platz %d" % [9 - rest, platz]; mark = points[0] + Vector3(0, 2, 0)
				if Vector2(pp.x - points[0].x, pp.z - points[0].z).length() < 8:
					points.pop_front(); Sfx.play("plopp")
					if points.is_empty(): points = [Vector3.ZERO]; pay = [2500, 1200, 600, 200][mini(da, 3)]; Bus.toast.emit("Platz %d!" % (da + 1), "schluessel"); if da == 0: Bus.quest_event.emit("rennen_sieg", 1); _win("Straßenrennen", [150, 60, 30, 10][mini(da, 3)])

func _hinterhalt(o: Vector3, n: int) -> void:
	var fe := game.krieg.feinde(); fe.erase("bank"); var v: String = fe.pick_random() if fe.size() else "hafen"
	for i in n:
		for j in 10:
			var w := randf() * TAU; var at := o + Vector3(cos(w), 0, sin(w)) * randf_range(8, 15)
			if game.world.box_hits(at, Person.HW, Person.H) or not game.world.solid(floori(at.x), 24, floori(at.z)): continue
			var m := game.gangs.neu(v, at); m.wut = 90; _ziele.append(m); break

func _find(k: String) -> Vector3:
	var pp := game.player.pos(); var best := Vector3.INF
	for id: String in game.traffic.recs: var r: Dictionary = game.traffic.recs[id]; if r.kind == k and not r.get("mine", false) and not r.get("bad", false) and not r.get("fest", false) and (r.pos as Vector3).distance_to(pp) < best.distance_to(pp): best = r.pos
	for c: Vehicle in game.traffic.cars(): if c.ai and not c.cop and c.kind == k and c.body.pos.distance_to(pp) < best.distance_to(pp): best = c.body.pos
	return best + Vector3(0, 2.4, 0) if best != Vector3.INF else best
func _abgeben(car: Vehicle) -> void:
	game.player.dismount(); game.player.versetzen(Karte.WERKSTATT + Vector3(-4.5, 0, -4), PI); car.rec.erase("gekauft"); game.traffic.remove_rec(car); car.queue_free(); _win("Wagen für Manni"); Bus.say.emit("Manni", "Sauber. Wenn du mal heiß bist: Fahr hier rein, dann lackier ich ihn um. Und im Handy unter Markt findest du alles, was ich sonst so habe.", People.MANNI)

var _mahn := -9999
## Einfahren und anhalten genügt
func _werkstatt(dt: float) -> void:
	var car: Vehicle = game.player.riding
	if not car or not in_garage(car.body.pos) or absf(car.speed) > .8 or (cur == "wagen" and car.kind == want): _spray = 0; return
	if _spray < 0: return
	_spray += dt
	if _spray < .5: return
	_spray = -1
	# Beim allerersten Mal drückt Manni ein Auge zu, später wartet er, bis keiner mehr hinschaut
	if game.police.seen and game.story.idx > 1:
		_spray = .3
		if Time.get_ticks_msec() - _mahn > 6000: _mahn = Time.get_ticks_msec(); Bus.toast.emit("Nicht, solange die Polizei zuschaut!", "kamera")
		return
	var cost := 0 if free_spray else 150
	if game.money < cost: Bus.toast.emit("Umlackieren kostet 150 $", "spraydose"); return
	free_spray = false; game.money -= cost; Sfx.play("spray"); game.schwarz(1.3); var c := Vehicle.LACK.duplicate(); c.erase(car.color); car.repaint(c.pick_random()); car.hp = car.maxhp()
	Bus.toast.emit("Neu lackiert und repariert: %s" % car.title(), "spraydose"); if game.police.stars > 0: game.police.clear("Frischer Lack, keiner erkennt dich")
	Bus.quest_event.emit("lackiert", 1)
