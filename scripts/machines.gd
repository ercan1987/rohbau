class_name Machines
extends Node3D
## Setzt nachts Maschinen in dunkle Ecken und hält die Liste.
const MAX := 5
var game: Main
var _t := 8.0
var night_no := 0

var _list: Array = []
var _list_f := -1
var _list_n := -1
## Liste je Bild nur einmal bauen
func all() -> Array:
	if _list_f != Engine.get_process_frames() or _list_n != get_child_count():
		_list_f = Engine.get_process_frames(); _list_n = get_child_count(); _list = get_children().filter(func(m: Node) -> bool: return not m.is_queued_for_deletion())
	return _list

func _ready() -> void:
	Bus.day_changed.connect(func(n: bool) -> void:
		if n: night_no += 1; _t = 6; Sfx.play("schicht", .8); Bus.toast.emit("Nachtbetrieb! Die Maschinen laufen an", "motor")
		else: Bus.toast.emit("Feierabend. Die Maschinen schlafen ein", "kaffee"); Bus.quest_event.emit("nacht", 1))

func _process(dt: float) -> void:
	if not game.active: return
	if not game.sky.is_night: return
	_t -= dt
	if _t > 0: return
	_t = randf_range(9, 16)
	var foes := 0
	for m: Machine in all():
		if not m.hacked and not m.cop: foes += 1
	if foes >= (0 if game.quests.finished() else mini(MAX, night_no)): return
	var pp := game.player.pos()
	for i in 14:
		var a := randf() * TAU; var r := randf_range(20, 38)
		var x := floori(pp.x + cos(a) * r); var z := floori(pp.z + sin(a) * r)
		if not game.world.is_loaded(x, z): continue
		var y := game.world.top_y(x, z)
		if absf(y - pp.y) > 9: continue
		var p := Vector3(x + .5, y + 1.05, z + .5)
		if game.world.light_at(p).y > .3 or game.world.gb(x, y, z) in [56, 29]: continue
		var k: String = ["walze", "bagger", "drohne"][randi() % 3] if night_no > 1 else ["walze", "drohne"][randi() % 2]
		if k == "drohne": p.y += 8
		if game.world.box_hits(p, Machine.STATS[k].hw, Machine.STATS[k].h): continue
		spawn(k, p); return

func spawn(k: String, p: Vector3) -> Machine:
	var m := Machine.make(k, game, p); add_child(m); return m

## Nächste ungehackte Maschine. Steht keine herum, schläft eine in der Baugrube
func nearest_prey(pp: Vector3) -> Vector3:
	var best := Vector3.INF
	for m: Machine in all():
		if not m.hacked and not m.cop and m.body.pos.distance_to(pp) < best.distance_to(pp): best = m.body.pos + Vector3(0, 2.2, 0)
	if best == Vector3.INF:
		var at := Vector3(29.5, 41.1, 22.5)
		if at.distance_to(pp) < 70 and game.world.is_loaded(29, 21): spawn("walze", at)
		return at
	return best

func hit(from: Vector3, dir: Vector3, reach: float) -> Machine:
	var best: Machine = null
	for m: Machine in all():
		if m.rider: continue
		var a := AABB(m.body.pos - Vector3(m.hw, 0, m.hw), Vector3(m.hw * 2, m.h, m.hw * 2)).grow(.15)
		var h: Variant = a.intersects_segment(from, from + dir * reach)
		if h != null: reach = from.distance_to(h); best = m
	return best

func blocks_cell(c: Vector3i) -> bool:
	for m: Machine in all():
		if AABB(m.body.pos - Vector3(m.hw, 0, m.hw), Vector3(m.hw * 2, m.h, m.hw * 2)).grow(-.05).intersects(AABB(Vector3(c), Vector3.ONE)): return true
	return false

## Gehackter Bagger nimmt gleiche Nachbarblöcke mit
func help_dig(p: Vector3i, id: int) -> void:
	for m: Machine in all():
		if m.kind != "bagger" or not m.hacked or m.stay or m.body.pos.distance_to(Vector3(p)) > 9: continue
		m._act = 2.6
		if DB.devices.has(DB.blocks[id].key) or id == 44: return
		var n := 0
		for d: Vector3i in [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(0,0,-1), Vector3i(1,1,0), Vector3i(-1,1,0), Vector3i(0,1,1), Vector3i(0,1,-1)]:
			var q := p + d
			if n < 5 and game.world.gv(q) == id and not (d.y < 0 and Vector3(q).distance_to(game.player.pos()) < 1.6):
				n += 1; game.player.break_block(q, id, true)
		return

func save() -> Array:
	var o := []
	for m: Machine in all():
		if m.hacked: o.append([m.kind, m.body.pos, m.stay])
	return o

func restore(a: Array) -> void:
	for e: Array in a:
		var m := spawn(e[0], e[1] + Vector3(0, .1, 0)); m.hacked = true; m.stay = e[2]
