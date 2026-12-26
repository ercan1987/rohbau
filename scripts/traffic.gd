class_name Traffic
extends Node3D
## Verkehr, geparkte Autos und dein Fuhrpark.
var game: Main
var recs: Dictionary = {}         # Kennung -> {kind, color, pos, yaw, mine, auto}
var nodes: Dictionary = {}
var _seen: Dictionary = {}
var _t := 0.0
var _no := 0
var _list: Array = []
var _list_f := -1
var _list_n := -1
func cars() -> Array:
	if _list_f != Engine.get_process_frames() or _list_n != get_child_count(): _list_f = Engine.get_process_frames(); _list_n = get_child_count(); _list = get_children().filter(func(m: Node) -> bool: return not m.is_queued_for_deletion())
	return _list
var _ob: Array = []
var _ob_f := -1
func obstacles() -> Array:
	if _ob_f != Engine.get_process_frames():
		_ob_f = Engine.get_process_frames(); _ob = [[game.player, game.player.pos()]]
		for n: Node in game.people.all(): if n.tot < 0: _ob.append([n, n.body.pos])
		for n: Node in cars(): _ob.append([n, n.body.pos])
	return _ob

func _ready() -> void:
	# Feste Plätze: der heiße Wagen vom Anfang, Mannis Hof, Flugplatz, Wache
	recs["heiss"] = {"kind": "sportwagen", "color": "d8332a", "pos": Vector3(20.5, Karte.Y, 6.9), "yaw": -PI / 2, "mine": true, "fest": true}
	recs["boot"] = {"kind": "boot", "color": "f4b41a", "pos": Vector3(200.5, 22.7, 51.5), "yaw": -PI / 2, "fest": true}
	recs["boot2"] = {"kind": "boot", "color": "ff4f9a", "pos": Vector3(-20, 22.7, 206), "yaw": PI / 2, "fest": true}
	recs["heli"] = {"kind": "heli", "color": "f4b41a", "pos": Karte.FLUGPLATZ, "yaw": PI, "fest": true}
	var q := Karte.finde("Q"); recs["wache"] = {"kind": "polizei", "color": "f4f4f0", "pos": Vector3(q.x * 32 + 14, Karte.Y, q.y * 32 + 12.5), "yaw": PI / 2, "fest": true}
	recs["wache2"] = {"kind": "swat", "color": "2b3038", "pos": Vector3(q.x * 32 + 26, Karte.Y, q.y * 32 + 12.5), "yaw": PI / 2, "fest": true}
	var v := Karte.finde("v"); recs["villa"] = {"kind": "sportwagen", "color": "17b6b0", "pos": Vector3(v.x * 32 + 26, Karte.Y, v.y * 32 + 13.5), "yaw": PI / 2, "fest": true}
	Bus.plot_loaded.connect(_park)

func _park(k: Vector2i) -> void:
	if _seen.has(k) or not Karte.stadt(k) or Karte.ch(k) in "bXMQAT~": return
	_seen[k] = true; var r := RandomNumberGenerator.new(); r.seed = hash(k) + 11; var v := Karte.viertel(k)
	for s in 2:
		if r.randf() > .62: continue
		var a: Array = {"bank": ["limousine", "limousine", "sportwagen", "gelaende", "taxi"], "neon": ["sportwagen", "flitzer", "motorrad", "limousine", "motorrad"], "hafen": ["transporter", "pickup", "pickup", "gelaende"], "villen": ["gelaende", "limousine", "sportwagen", "flitzer"]}.get(v, ["flitzer", "flitzer", "pickup", "transporter", "motorrad"])
		var p := Vector3(k.x * 32 + 24.4, Karte.Y, k.y * 32 + 10.95) if s == 0 else Vector3(k.x * 32 + 10.95, Karte.Y, k.y * 32 + 24.4)
		recs["p%d_%d_%d" % [k.x, k.y, s]] = {"kind": a[r.randi() % a.size()], "color": Vehicle.LACK[r.randi() % Vehicle.LACK.size()], "pos": p, "yaw": (PI / 2 if r.randf() < .5 else -PI / 2) if s == 0 else (0.0 if r.randf() < .5 else PI), "auto": true}

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_t -= dt
	if _t > 0: return
	_t = .4; var pp := game.player.pos(); var weit := 76.0 if game.quality.folk > .6 else 56.0
	for id: String in recs.keys():
		var r: Dictionary = recs[id]; var n: Variant = nodes.get(id)
		if n != null and (not is_instance_valid(n) or n.is_queued_for_deletion()): nodes.erase(id); n = null
		if n:
			r.pos = n.body.pos; r.yaw = n.yaw; r.hp = n.hp
			if n.body.pos.distance_to(pp) > weit + 10 and not n.rider: n.queue_free(); nodes.erase(id)
		elif not r.get("bad", false) and not r.get("weg", false) and (r.pos as Vector3).distance_to(pp) < weit and game.world.is_loaded(floori(r.pos.x), floori(r.pos.z)):
			if r.get("auto", false) and (game.world.box_hits(r.pos, .9, 1.4) or not game.world.solid(floori(r.pos.x), 24, floori(r.pos.z))): r["bad"] = true; continue
			stelle(id)
	var n := 0
	for c: Vehicle in cars():
		if not c.ai or c.cop:
			if c.cop and c.ai and game.police.stars == 0 and c.body.pos.distance_to(pp) > 50 and not c.fliegt(): c.queue_free()
			elif c.cop and c.ai and c.body.pos.distance_to(pp) > 130: c.queue_free()
			continue
		if not c.race and (not c.has_meta("bote") or c.has_meta("frei")) and c.body.pos.distance_to(pp) > 96 or c.body.pos.y < 22 and not c.schwimmt(): c.queue_free()
		else: n += 1
	if n < roundi((5 if game.sky.is_night else 10) * game.quality.folk) and pp.y < 70: _spawn(pp)

func stelle(id: String) -> Vehicle:
	var r: Dictionary = recs[id]; var v := Vehicle.neu(game, r.kind, r.color, r.pos, r.yaw); v.rec = r; v.hp = r.get("hp", v.maxhp()); if v.hp <= 0: v.hp = 40
	add_child(v); nodes[id] = v; return v

func _spawn(pp: Vector3) -> void:
	for i in 10:
		var k := Karte.bei(pp) + Vector2i(randi_range(-2, 2), randi_range(-2, 2)); var d := randi() % 4; var nx := k + Vehicle.DV[d]
		if not Karte.fahrbar(k) or not Karte.fahrbar(nx): continue
		var p := Vehicle.lane(k, d, d).lerp(Vehicle.lane(nx, d, d), randf_range(.3, .7)); var weite := p.distance_to(pp)
		if weite < 30 or weite > 84 or (weite < 52 and game.people._seen(p)) or not game.world.is_loaded(floori(p.x), floori(p.z)) or game.world.box_hits(p, .9, 1.4): continue
		if cars().any(func(c: Vehicle) -> bool: return c.body.pos.distance_to(p) < 9): continue
		var a: Array = {"bank": ["taxi", "limousine", "limousine", "sportwagen", "gelaende"], "hafen": ["transporter", "pickup", "transporter", "gelaende"], "neon": ["sportwagen", "taxi", "motorrad", "flitzer", "limousine"], "villen": ["gelaende", "limousine", "sportwagen"]}.get(Karte.viertel(k), ["flitzer", "flitzer", "taxi", "transporter", "pickup", "motorrad"])
		if randf() * 130 < game.stadt.w(Karte.viertel(k), "glanz"): a = ["sportwagen", "sportwagen", "limousine", "gelaende"]
		elif randf() * 130 < game.stadt.w(Karte.viertel(k), "nacht"): a = ["sportwagen", "taxi", "motorrad", "taxi"]
		var v := Vehicle.neu(game, a.pick_random(), Vehicle.LACK.pick_random(), p, atan2(-Vehicle.DV[d].x, -Vehicle.DV[d].y)); v.ai = true; v.dir = d; v.corner = nx; v.speed = 6; add_child(v); return

## Trefferprüfung am gedrehten Kasten: {t, car}
func hit(from: Vector3, dir: Vector3, reach: float, ausser: Node = null) -> Dictionary:
	var o := {}
	for m: Vehicle in cars():
		if m == ausser: continue
		if (m.body.pos - from as Vector3).length() > reach + 5: continue
		var inv := Basis(Vector3.UP, m.yaw).inverse(); var a: Vector3 = inv * (from - m.body.pos); var b := AABB(Vector3(-.95, .15, -2.3), Vector3(1.9, 1.5, 4.6)) if m.kind != "heli" else AABB(Vector3(-1, .2, -1.8), Vector3(2, 2.2, 6))
		if m.kind == "motorrad": b = AABB(Vector3(-.45, 0, -1.1), Vector3(.9, 1.4, 2.2))
		var h: Variant = b.intersects_segment(a, a + inv * dir * reach)
		if h != null: reach = a.distance_to(h); o = {"t": reach, "car": m}
	return o

func remove_rec(v: Vehicle) -> void:
	for id: String in recs.keys(): if nodes.get(id) == v:
		nodes.erase(id)
		if recs[id].get("gekauft", false): recs[id]["weg"] = true; recs[id].hp = Vehicle.KINDS[v.kind].hp
		else: recs.erase(id)

func besitz(v: Vehicle) -> void:
	if v.rec.is_empty(): _no += 1; var id := "s%d_%d" % [_no, randi() % 100000]; recs[id] = {"kind": v.kind, "color": v.color, "pos": v.body.pos, "yaw": v.yaw}; v.rec = recs[id]; nodes[id] = v
	v.rec["mine"] = true; v.rec.erase("auto")
	# Höchstens acht gestohlene Wagen merken
	var alt := recs.keys().filter(func(i: String) -> bool: return i.begins_with("s") and not recs[i].get("gekauft", false) and recs[i] != v.rec)
	if alt.size() > 8: var i: String = alt[0]; if is_instance_valid(nodes.get(i)): nodes[i].queue_free(); nodes.erase(i); recs.erase(i)

func einsteigen(v: Vehicle) -> void:
	v.rider = game.player; if v.kind == "motorrad": v._setz_fahrer()
	game.player.mount(v); Sfx.at("motor_an" if not v.fliegt() else "rotor", v.body.pos, .8); Bus.quest_event.emit("einsteigen", 1); Bus.quest_event.emit("faehrt_" + v.kind, 1)

## Fahrer raus, du rein
func hijack(v: Vehicle) -> void:
	v.ai = false; v.race = false; v.way.clear(); v.speed = 0; v.body.vel = Vector3.ZERO; var war := v.cop; v.cop = false; besitz(v)
	for s: float in [-1.8, 1.8]:
		var q: Vector3 = v.body.pos + Vector3(cos(v.yaw), 0, -sin(v.yaw)) * s + Vector3(0, .1, 0)
		if game.world.box_hits(q, Person.HW, Person.H): continue
		var p := Person.make(game, q, People.NAMES.pick_random(), People.COP_LOOK if war else {}); game.people.add_child(p); p.body.vel = Vector3(cos(v.yaw), 0, -sin(v.yaw)) * s * 2 + Vector3(0, 3, 0)
		if war: p.job = "cop"; p.home = q; p.ruesten("pistole")
		elif randf() < .5: p.call_police("Autoraub", 1, 7)
		else: p.angst = 14; p.sagt(["Mein Auto!", "Der hat noch drei Raten!", "Nimm es, aber fahr vorsichtig!"].pick_random())
		break
	if war: game.police.crime("Streifenwagen gestohlen", 2)
	else: game.police.gesehen("Autoraub", 1)
	einsteigen(v); Bus.quest_event.emit("geklaut", 1); game.reich.ruhm(3, "")

func enter(v: Vehicle) -> void:
	if v._brand >= 0: return
	if v.ai: hijack(v); return
	if v.rec.get("mine", false): einsteigen(v); return
	if game.player.inv.count(DB.id("dietrich")) > 0 and not v.fliegt() and not v.schwimmt(): game.lock.start(v)
	elif v.fliegt() or v.schwimmt(): knacken(v)
	else:
		# Scheibe einschlagen geht immer, macht aber Lärm
		Sfx.at("weg_glas", v.body.pos, 1); Bus.toast.emit("Scheibe eingeschlagen. Mit einem Dietrich geht es leise", "dietrich"); knacken(v, 24)

func knacken(v: Vehicle, laut := 8) -> void: besitz(v); einsteigen(v); Bus.quest_event.emit("geklaut", 1); game.police.crime("Autodiebstahl", 1, laut)

# ---------- Fuhrpark ----------
func fuhrpark() -> Array: return recs.keys().filter(func(i: String) -> bool: return recs[i].get("gekauft", false))
func kaufen(k: String, frei := false) -> void:
	var n: int = Vehicle.KINDS[k].preis
	if not frei: if not game.zahle(n, Vehicle.KINDS[k].marke): return
	_no += 1; var id := "g%d_%d" % [_no, randi() % 100000]; recs[id] = {"kind": k, "color": Vehicle.LACK.pick_random(), "pos": Vector3.ZERO, "yaw": 0.0, "mine": true, "gekauft": true, "weg": true}; Sfx.play("kasse"); liefern(id); Bus.quest_event.emit("gekauft_auto", 1)
func liefern(id: String) -> bool:
	var r: Dictionary = recs[id]; var pp := game.player.pos(); var best := Vector3.INF; var by := 0.0
	if r.kind == "boot":
		for q: Vector3 in [Vector3(202.5, 22.7, 43), Vector3(206.5, 22.7, 43), Vector3(206.5, 22.7, 51.5)]: if best == Vector3.INF and not cars().any(func(c: Vehicle) -> bool: return c.body.pos.distance_to(q) < 4): best = q
		by = -PI / 2; if best != Vector3.INF: game.wegpunkt = best + Vector3(0, 3, 0)
	elif r.kind == "heli":
		for i in 30:
			var q := pp + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)); q.y = game.world.top_y(floori(q.x), floori(q.z)) + 1.05
			if absf(q.y - pp.y) < 3 and q.distance_to(pp) > 4 and not game.world.box_hits(q, 2.5, 3): best = q; break
	else:
		var k := Karte.bei(pp)
		for dx in range(-1, 2): for dz in range(-1, 2): for d: int in [0, 2]:
			var a := k + Vector2i(dx, dz)
			if not Karte.fahrbar(a) or not Karte.fahrbar(a + Vehicle.DV[d]): continue
			for f: float in [.35, .5, .65]:
				var p := Vehicle.lane(a, d, d).lerp(Vehicle.lane(a + Vehicle.DV[d], d, d), f)
				if p.distance_to(pp) < best.distance_to(pp) and p.distance_to(pp) > 4 and not game.world.box_hits(p, .9, 1.4) and not cars().any(func(c: Vehicle) -> bool: return c.body.pos.distance_to(p) < 5): best = p; by = atan2(-Vehicle.DV[d].x, -Vehicle.DV[d].y)
	if best == Vector3.INF: Bus.toast.emit("Hier ist kein Platz. Geh an eine Straße" if r.kind != "heli" else "Der Hubschrauber braucht eine freie Fläche", "schluessel"); return false
	if is_instance_valid(nodes.get(id)) and nodes[id].rider == null: nodes[id].queue_free()
	r.pos = best; r.yaw = by; r.erase("weg"); r.hp = Vehicle.KINDS[r.kind].hp; if r.kind != "boot": stelle(id)
	Bus.toast.emit("%s steht bereit" % Vehicle.KINDS[r.kind].marke if r.kind != "boot" else "Dein Boot liegt am Krummen Steg im Osten", "schluessel"); Sfx.play("hupe", .5); return true

func save() -> Dictionary:
	var o := {}
	for id: String in recs:
		var n: Variant = nodes.get(id)
		if n != null and is_instance_valid(n): recs[id].pos = n.body.pos; recs[id].yaw = n.yaw; recs[id].hp = n.hp
		if recs[id].get("mine", false) or recs[id].get("fest", false): o[id] = recs[id]
	return o
