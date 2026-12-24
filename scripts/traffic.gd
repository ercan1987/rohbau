class_name Traffic
extends Node3D
## Verkehr und geparkte Autos. Bewegte Autos des Spielers werden gespeichert.
var game: Main
var recs: Dictionary = {}         # Kennung -> {kind, color, pos, yaw, mine}
var nodes: Dictionary = {}        # Kennung -> Vehicle
var _seen: Dictionary = {}
var _t := 0.0

var _list: Array = []
var _list_f := -1
var _list_n := -1
## Liste je Bild nur einmal bauen
func cars() -> Array:
	if _list_f != Engine.get_process_frames() or _list_n != get_child_count():
		_list_f = Engine.get_process_frames(); _list_n = get_child_count(); _list = get_children().filter(func(m: Node) -> bool: return not m.is_queued_for_deletion())
	return _list

var _ob: Array = []
var _ob_f := -1
## Alles, wofür Autos bremsen: [Knoten, Ort]
func obstacles() -> Array:
	if _ob_f != Engine.get_process_frames():
		_ob_f = Engine.get_process_frames(); _ob = [[game.player, game.player.pos()]]
		for n: Node in game.people.all() + cars() + game.machines.all(): _ob.append([n, n.body.pos])
	return _ob

func _ready() -> void:
	recs["home"] = {"kind": "kleinwagen", "color": "rot", "pos": Vector3(22.5, 41.05, 10.2), "yaw": -PI / 2}
	recs["rita"] = {"kind": "pritsche", "color": "blau", "pos": Vector3(24.5, 41.05, 40.1), "yaw": PI / 2}
	recs["werk"] = {"kind": "mischer", "color": "gelb", "pos": Vector3(-22.5, 41.05, 18.0 + 32 - 9.5), "yaw": PI / 2}
	Bus.plot_loaded.connect(_park)

func _park(k: Vector2i) -> void:
	if _seen.has(k) or k in [Vector2i(0, 1), Vector2i(-1, 1), Vector2i(0, 0)]: return
	_seen[k] = true
	var g := game.world.gen; var b := g.biome(k)
	if b == "wild" or g.h2(k.x, k.y, 51) > .55: return
	var id := "p%d_%d" % [k.x, k.y]
	if recs.has(id): return
	var kind: String = ["kleinwagen", "kleinwagen", "transporter", "pritsche"][int(g.h2(k.x, k.y, 52) * 4)]
	if b == "gewerbe" and g.h2(k.x, k.y, 55) < .25: kind = "mischer"
	var col: String = ["rot", "blau", "gelb", "gruen"][int(g.h2(k.x, k.y, 53) * 4)]
	var o := g.h2(k.x, k.y, 54) * 7
	var p := Vector3(k.x * 32 + 20 + o, 41.05, k.y * 32 + 8.0); var y := PI / 2
	if posmod(k.y, 3) == 0 or b != "siedlung": p = Vector3(k.x * 32 + 9.95, 41.05, k.y * 32 + 16 + o); y = 0.0 if o > 3 else PI
	recs[id] = {"kind": kind, "color": col, "pos": p, "yaw": y, "auto": true}

func _process(dt: float) -> void:
	if not game.active or game.paused: return
	_t -= dt
	if _t > 0: return
	_t = .5
	var pp := game.player.pos()
	for id: String in recs:
		var r: Dictionary = recs[id]; var n: Variant = nodes.get(id)
		if n != null and not is_instance_valid(n): nodes.erase(id); n = null
		if n:
			r.pos = n.body.pos; r.yaw = n.yaw
			if n.body.pos.distance_to(pp) > 88 and not n.rider: n.queue_free(); nodes.erase(id)
		elif not r.get("bad", false) and (r.pos as Vector3).distance_to(pp) < 78 and game.world.is_loaded(floori(r.pos.x), floori(r.pos.z)):
			if r.get("auto", false) and not r.get("mine", false) and (game.world.box_hits(r.pos, Vehicle.HW, Vehicle.HGT) or not game.world.solid(floori(r.pos.x), 40, floori(r.pos.z))): r["bad"] = true; continue
			var v := Vehicle.new(); v.game = game; v.kind = r.kind; v.color = r.color; v.rec = r; v.body.pos = r.pos; v.yaw = r.yaw
			add_child(v); nodes[id] = v
	var n := 0
	for c: Vehicle in cars():
		if not c.ai or c.cop:
			if c.cop and c.ai and game.police.stars == 0 and c.body.pos.distance_to(pp) > 50: c.queue_free()
			continue
		if c.body.pos.distance_to(pp) > 85 or c.body.pos.y < 38: c.queue_free()
		else: n += 1
	if n < roundi((2 if game.sky.is_night else 5 + game.sites.done.size()) * game.quality.folk): _spawn(pp)

func _spawn(pp: Vector3) -> void:
	var g := game.world.gen
	for i in 10:
		var k := Vector2i(floori(pp.x / 32), floori(pp.z / 32)) + Vector2i(randi_range(-2, 2), randi_range(-2, 2)); var d := randi() % 4
		var nx := k + Vehicle.DV[d]
		if g.biome(k) == "wild" or g.biome(nx) == "wild": continue
		var a := Vehicle.lane(k, d, d); var b := Vehicle.lane(nx, d, d); var p := a.lerp(b, randf_range(.2, .8)); p.y = 41.05
		if p.distance_to(pp) < 34 or p.distance_to(pp) > 76 or not game.world.is_loaded(floori(p.x), floori(p.z)) or game.world.box_hits(p, Vehicle.HW, Vehicle.HGT): continue
		if cars().any(func(c: Vehicle) -> bool: return c.body.pos.distance_to(p) < 8): continue
		var v := Vehicle.new(); v.game = game; v.ai = true; v.kind = ["kleinwagen", "kleinwagen", "transporter", "pritsche", "mischer"].pick_random(); v.color = Vehicle.COL.keys().pick_random()
		v.body.pos = p; v.yaw = atan2(-Vehicle.DV[d].x, -Vehicle.DV[d].y); v.dir = d; v.corner = nx; add_child(v); return

func hit(from: Vector3, dir: Vector3, reach: float) -> Vehicle:
	var best: Vehicle = null
	for m: Vehicle in cars():
		if m.rider: continue
		var inv := Basis(Vector3.UP, m.yaw).inverse()
		var h: Variant = AABB(Vector3(-.9, 0, -1.9), Vector3(1.8, 1.7, 3.8)).intersects_segment(inv * (from - m.body.pos), inv * (from + dir * reach - m.body.pos))
		if h != null: reach = (inv * (from - m.body.pos)).distance_to(h); best = m
	return best

var _no := 0
func remove_rec(v: Vehicle) -> void:
	for id: String in recs.keys(): if nodes.get(id) == v: recs.erase(id); nodes.erase(id)

## Fahrer raus, du rein
func hijack(v: Vehicle) -> void:
	v.ai = false; v.race = false; v.way.clear(); v.speed = 0
	var was_cop := v.cop; v.cop = false
	_no += 1; var id := "s%d_%d" % [_no, randi() % 100000]
	recs[id] = {"kind": v.kind, "color": v.color, "pos": v.body.pos, "yaw": v.yaw, "mine": true}; v.rec = recs[id]; nodes[id] = v
	for s: float in [-1.7, 1.7]:
		var q: Vector3 = v.body.pos + Vector3(cos(v.yaw), 0, -sin(v.yaw)) * s + Vector3(0, .1, 0)
		if game.world.box_hits(q, Person.HW, Person.H): continue
		var p := Person.make(game, q, People.NAMES.pick_random(), was_cop, People.COP_LOOK if was_cop else {}); p.corner = Vector2i(floori(q.x / 32), floori(q.z / 32)); game.people.add_child(p)
		if was_cop: p.job = "cop"; p.home = q
		else: p.call_police("Autoraub", 1, 7)
		break
	v.repaint(v.color)
	if was_cop: game.police.crime("Streifenwagen gestohlen", 2)
	else: Bus.toast.emit("Der Fahrer ruft die Polizei! 50 € überzeugen ihn vielleicht", "kamera"); game.police.crime_seen_by_cops("Autoraub", 1)
	game.player.mount(v); v.rider = game.player; Sfx.at("motor_an", v.body.pos, .8); Bus.quest_event.emit("einsteigen", 1); Bus.quest_event.emit("geklaut", 1)

func hotwire(v: Vehicle) -> void:
	v.rec["mine"] = true; v.rider = game.player; game.player.mount(v); Sfx.at("motor_an", v.body.pos, .8); Bus.quest_event.emit("einsteigen", 1); Bus.quest_event.emit("geklaut", 1)
	game.police.crime("Autodiebstahl", 1, 9)

func enter(v: Vehicle) -> void:
	if v.ai: hijack(v); return
	if v.rec.get("mine", false): v.rider = game.player; game.player.mount(v); Sfx.at("motor_an", v.body.pos, .8); Bus.quest_event.emit("einsteigen", 1); return
	var key := "schluessel_" + v.color
	if game.player.inv.count(DB.id(key)) == 0 and game.player.inv.count(DB.id("dietrich")) > 0: game.lock.start(v); return
	if game.player.inv.count(DB.id(key)) == 0:
		Sfx.at("klick", v.body.pos, 1); Bus.toast.emit("%s ist abgeschlossen. Du brauchst einen Dietrich oder den %s" % [v.title(), DB.item_name(DB.id(key)).replace("Roter", "roten").replace("Blauer", "blauen").replace("Gelber", "gelben").replace("Grüner", "grünen")], key); return
	v.rec["mine"] = true; v.rider = game.player; game.player.mount(v)
	Sfx.at("motor_an", v.body.pos, .8); Bus.quest_event.emit("einsteigen", 1)

func save() -> Dictionary:
	for id: String in nodes: if is_instance_valid(nodes[id]): recs[id].pos = nodes[id].body.pos; recs[id].yaw = nodes[id].yaw
	var o := {}
	for id: String in recs: if recs[id].get("mine", false) or not id.begins_with("p"): o[id] = recs[id]
	return o
