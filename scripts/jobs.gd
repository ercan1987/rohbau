class_name Jobs
extends Node
## Jobs aus dem Handy: Wagen besorgen, Kurier, Taxi, Straßenrennen. Immer nur einer zur Zeit.
const LIST: Dictionary = {
	"wagen": {"title": "Wagen auf Bestellung", "by": "Manni", "pay": "150 bis 260 €", "text": "Manni braucht ein bestimmtes Auto. Knacken oder von der Straße holen, Polizei abhängen, in der Werkstatt abstellen."},
	"kurier": {"title": "Eilkurier", "by": "Stadtfunk", "pay": "60 bis 140 €", "text": "Paket abholen und rechtzeitig abliefern."},
	"taxi": {"title": "Schwarztaxi", "by": "Tante Hilde", "pay": "50 bis 120 €", "text": "Jemand muss dringend irgendwohin. Du brauchst ein Auto."},
	"rennen": {"title": "Straßenrennen", "by": "Aylin", "pay": "bis 250 €", "text": "Drei Autos, sieben Kreuzungen, keine Regeln. Du brauchst ein Auto."}}
const SHOP: Array[Array] = [["dietrich", 3, 30], ["benzin", 1, 20], ["betonsack", 4, 60], ["stahl", 4, 80], ["hackmodul", 1, 90], ["motor", 1, 70], ["platine", 1, 70], ["presslufthammer", 1, 220], ["scanner", 1, 260]]
const SELL: Dictionary = {"altmetall": 4, "kupferdraht": 4, "motor": 25, "platine": 25, "quarzsplitter": 8, "stahl": 8}
const GARAGE := Rect2(-19.2, -22, 6.4, 13)
const MANNI := Vector3(-7.5, 41.02, -16.2)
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
var _guest: Person = null
var _t := 0.0
var _spray := 0.0
var free_spray := true

func in_garage(p: Vector3) -> bool: return GARAGE.has_point(Vector2(p.x, p.z)) and p.y < 45 and p.y > 39

func _corner(near: float, far: float, from: Vector3) -> Vector3:
	var g := game.world.gen; var c := Vector2i(floori(from.x / 32), floori(from.z / 32)); var best := Vector3.ZERO; var bd := INF
	for i in 60:
		var k := c + Vector2i(randi_range(-5, 5), randi_range(-5, 5))
		if g.biome(k) == "wild" or g.biome(k + Vector2i(1, 0)) == "wild" and g.biome(k + Vector2i(0, 1)) == "wild" and g.biome(k - Vector2i(1, 0)) == "wild" and g.biome(k - Vector2i(0, 1)) == "wild": continue
		var p := Vector3(k.x * 32 + 7.5, 41, k.y * 32 + 7.5); var d := p.distance_to(from)
		if d >= near and d <= far: return p
		if absf(d - near) < bd and d > 20: bd = absf(d - near); best = p
	return best

func start(k: String) -> void:
	if cur != "": Bus.toast.emit("Bring erst den laufenden Job zu Ende", "schild"); return
	var pp := game.player.pos()
	if k in ["taxi", "rennen"] and not game.player.riding is Vehicle: Bus.toast.emit("Dafür musst du in einem Auto sitzen", "schluessel_rot"); return
	cur = k; step = 0; mark = Vector3.INF
	match k:
		"wagen":
			want = "transporter" if game.quests.count.get("job_fertig", 0) == 0 else ["transporter", "pritsche", "mischer", "kleinwagen"].pick_random(); pay = {"transporter": 160, "pritsche": 180, "mischer": 260, "kleinwagen": 150}[want]
			Bus.say.emit("Manni", "Ich brauch einen %s, egal welche Farbe. Woher du ihn hast, will ich nicht wissen. Lass dich nicht erwischen!" % Vehicle.KINDS[want].name, People.MANNI_LOOK)
		"kurier": a = _corner(45, 90, pp); b = _corner(80, 150, a); pay = 40 + int(a.distance_to(b) * .6)
		"taxi": a = _corner(40, 80, pp); b = _corner(80, 150, a); pay = 40 + int(a.distance_to(b) * .5)
		"rennen": _race()
	Bus.quest_event.emit("job_%s_start" % k, 1); Sfx.play("auftrag", .6)

func cancel() -> void:
	if cur == "": return
	_end(); Bus.toast.emit("Job abgebrochen", "schild")

func _end() -> void:
	cur = ""; mark = Vector3.INF; line = ""; points.clear()
	if is_instance_valid(_guest): _guest.queue_free()
	for r: Variant in rivals: if is_instance_valid(r): r.race = false
	rivals.clear()

func _win(t: String) -> void:
	game.earn(pay, t); Bus.quest_event.emit("job_fertig", 1); Bus.quest_event.emit("job_%s_fertig" % cur, 1)
	game.post(LIST[cur].by, {"wagen": "Feiner Wagen. Der hat hier nie gestanden, klar?", "kurier": "Paket da, Kunde glücklich, Kurier verschwitzt.", "taxi": "Fünf Sterne. Der Fahrer hat nur zweimal den Bordstein geküsst.", "rennen": "Was für ein Rennen! Revanche?"}[cur]); _end()

func _race() -> void:
	var k := Vector2i(floori(game.player.pos().x / 32), floori(game.player.pos().z / 32)); var g := game.world.gen; var d := -1
	if g.biome(k) == "wild":
		for q: Vector2i in Vehicle.DV + [Vector2i(1, 1)]: if g.biome(k + q) != "wild": k += q; break
	points = []; var lanes: Array[Vector3] = []; var prev := -1
	for i in 7:
		var opt: Array[int] = []
		for e in 4: if (prev < 0 or e != (prev ^ 1)) and g.biome(k + Vehicle.DV[e]) != "wild": opt.append(e)
		d = opt.pick_random() if opt.size() else (prev ^ 1 if prev >= 0 else 0)
		if prev >= 0: lanes.append(Vehicle.lane(k, prev, d))
		k += Vehicle.DV[d]; prev = d; points.append(Vector3(k.x * 32 + 3.5, 41, k.y * 32 + 3.5))
	lanes.append(points[-1]); pay = 250; left = 3.0
	var pv: Vehicle = game.player.riding
	for i in 2:
		var o: Vector3 = pv.body.pos + pv.heading() * (5.5 if i == 0 else -5.5)
		if game.world.box_hits(o, Vehicle.HW, Vehicle.HGT): o = pv.body.pos + pv.heading() * (6 + i * 5)
		if game.world.box_hits(o, Vehicle.HW, Vehicle.HGT): continue
		var v := Vehicle.new(); v.game = game; v.ai = true; v.race = true; v.hold = true; v.kind = "kleinwagen"; v.color = ["gelb", "gruen"][i]; v.body.pos = o; v.yaw = pv.yaw
		v.way = [points[0] - Vector3(0, 0, 0)] as Array[Vector3]; v.way.append_array(lanes); v.dir = prev; v.corner = k; game.traffic.add_child(v); rivals.append(v)

func _process(dt: float) -> void:
	if not game.active or game.paused or game.intro > 0: return
	_shop_garage(dt)
	if cur == "": return
	var pp := game.player.pos(); var car: Vehicle = game.player.riding as Vehicle
	match cur:
		"wagen":
			if car and car.kind == want and not car.cop:
				if step == 0: step = 1; Bus.quest_event.emit("job_wagen", 1)
				if game.police.stars > 0: line = "Häng die Polizei ab"; mark = Vector3.INF
				else: Bus.quest_event.emit("job_sauber", 1); line = "Stell den Wagen in Mannis Werkstatt ab"; mark = Vector3(-16, 43, -16)
				if in_garage(pp) and game.police.stars == 0 and absf(car.speed) < 1.2: _hand_over(car)
			else:
				line = "Besorg einen %s" % Vehicle.KINDS[want].name; _t -= dt
				if _t <= 0: _t = .5; mark = _find(want)
		"kurier":
			if step == 0:
				line = "Hol das Paket ab"; mark = a + Vector3(0, 1.8, 0)
				if pp.distance_to(a) < 4: step = 1; left = a.distance_to(b) / 5.2 + 16; Sfx.play("plopp"); Bus.toast.emit("Paket an Bord, jetzt schnell!", "kiste")
			else:
				left -= dt; line = "Liefere das Paket ab: noch %d s" % ceili(left); mark = b + Vector3(0, 1.8, 0)
				if pp.distance_to(b) < 4.5: _win("Eilkurier")
				elif left <= 0: Bus.toast.emit("Zu spät. Der Kunde ist sauer", "kiste"); _end()
		"taxi":
			if step == 0:
				line = "Hol den Fahrgast ab"; mark = a + Vector3(0, 2, 0)
				if not is_instance_valid(_guest) and game.world.is_loaded(floori(a.x), floori(a.z)): _guest = Person.make(game, a + Vector3(0, .05, 0), People.NAMES.pick_random(), false); _guest.job = "stehen"; game.people.add_child(_guest); _guest.shout("Taxi!", 60)
				if car and absf(car.speed) < 1.5 and pp.distance_to(a) < 7:
					step = 1; left = a.distance_to(b) / 4.4 + 22; var l := {}; var n := "Fahrgast"
					if is_instance_valid(_guest): l = _guest.look; n = _guest.who; _guest.queue_free()
					Bus.say.emit(n, ["Bitte schnell, ich hab den Herd angelassen!", "Zum Vorstellungsgespräch. Beim Konzern. Ja, ich weiß.", "Folgen Sie einfach dem blauen Licht. Und kein Wort zu meinem Chef."].pick_random(), l if l.size() else People.MANNI_LOOK)
			else:
				left -= dt; line = "Fahr den Gast ans Ziel" + (": noch %d s für das Trinkgeld" % ceili(left) if left > 0 else ""); mark = b + Vector3(0, 2, 0)
				if car and absf(car.speed) < 1.5 and pp.distance_to(b) < 8: pay += 25 if left > 0 else 0; _win("Taxifahrt")
		"rennen":
			if step == 0:
				left -= dt; line = "Start in %d" % ceili(left); mark = points[0] + Vector3(0, 2, 0)
				if car: car.speed = 0
				if left <= 0:
					step = 1; Sfx.play("hupe"); Bus.toast.emit("Los!", "schluessel_rot")
					for r: Variant in rivals: if is_instance_valid(r): r.hold = false
			elif not car: Bus.toast.emit("Ausgestiegen heißt ausgeschieden", "schluessel_rot"); _end()
			else:
				var done_before := rivals.filter(func(r: Variant) -> bool: return not is_instance_valid(r) or r.way.is_empty() or not r.race).filter(func(r: Variant) -> bool: return is_instance_valid(r)).size()
				line = "Kontrollpunkt %d von 7, Platz %d" % [8 - points.size(), done_before + 1]; mark = points[0] + Vector3(0, 2, 0)
				if Vector2(pp.x - points[0].x, pp.z - points[0].z).length() < 6.5:
					points.pop_front(); Sfx.play("plopp")
					if points.is_empty(): points = [Vector3.ZERO]; pay = [250, 120, 50][mini(done_before, 2)]; Bus.toast.emit("Platz %d!" % (done_before + 1), "schluessel_rot"); _win("Straßenrennen")

func _find(k: String) -> Vector3:
	var pp := game.player.pos(); var best := Vector3.INF
	for id: String in game.traffic.recs:
		var r: Dictionary = game.traffic.recs[id]
		if r.kind == k and not r.get("mine", false) and not r.get("bad", false) and not id in ["home", "rita", "werk"] and (r.pos as Vector3).distance_to(pp) < best.distance_to(pp): best = r.pos
	for c: Vehicle in game.traffic.cars():
		if c.ai and not c.cop and c.kind == k and best == Vector3.INF: best = c.body.pos
	return best + Vector3(0, 2.4, 0) if best != Vector3.INF else best

func _hand_over(car: Vehicle) -> void:
	game.player.dismount(); game.traffic.remove_rec(car); car.queue_free(); _win("Wagen für Manni")
	Bus.say.emit("Manni", "Sauber. Wenn du mal heiß bist: Fahr mit dem Wagen hier rein, dann lackier ich ihn um. Und für Werkzeug kommst du zu mir an den Tresen.", People.MANNI_LOOK)

## Einfahren und anhalten genügt: neue Farbe, neue Identität
func _shop_garage(dt: float) -> void:
	var car: Vehicle = game.player.riding as Vehicle
	if not car or not in_garage(car.body.pos) or absf(car.speed) > .6 or (cur == "wagen" and car.kind == want): _spray = 0; return
	if _spray < 0: return
	_spray += dt
	if _spray < .9: return
	_spray = -1
	if car.cop: Bus.toast.emit("Einen Streifenwagen? Spinnst du? Raus damit!", "schluessel_blau"); return
	if game.police.seen: Bus.toast.emit("Nicht solange die Polizei zuschaut!", "kamera"); return
	var cost := 0 if free_spray else 50
	if game.money < cost: Bus.toast.emit("Umlackieren kostet 50 €", "schluessel_rot"); return
	free_spray = false; game.money -= cost; Sfx.play("spray"); game.fade.color.a = 1
	var c: Array = Vehicle.COL.keys(); c.erase(car.color); car.repaint(c.pick_random())
	game.create_tween().tween_property(game.fade, "color:a", 0.0, 1.3)
	Bus.toast.emit("Neu lackiert: %s" % car.title(), "schluessel_" + car.color); Bus.quest_event.emit("lackiert", 1)
	if game.police.stars > 0: game.police.clear("Frischer Lack, keiner erkennt dich")

func buy(e: Array) -> void:
	if game.money < e[2]: Bus.toast.emit("Dafür fehlen dir %d €" % (e[2] - game.money), e[0]); return
	game.money -= e[2]; game.give(DB.id(e[0]), e[1]); Sfx.play("kasse")

func sell(k: String) -> void:
	var n := game.player.inv.count(DB.id(k)); if n == 0: return
	game.player.inv.take(DB.id(k), n); game.earn(n * SELL[k], "%d × %s verkauft" % [n, DB.item_name(DB.id(k))])
