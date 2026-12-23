class_name ModuleTool
extends Node3D
## Fertigteil-Scanner: zwei Ecken markieren, dann den Bau als Modul setzen. R dreht.
const MAX := 14
var world: World
var game: Main
var a := Vector3i(0, -99, 0)
var data: Dictionary = {}         # Vector3i (relativ) -> id
var size := Vector3i.ZERO
var rot := 0
var queue: Array = []
var _at := Vector3i.ZERO
var _box := MeshInstance3D.new()
var _ghost := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _t := 0.0

func _ready() -> void:
	top_level = true
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(.35, .85, 1, .28); _mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_box.mesh = BoxMesh.new(); _box.material_override = _mat; add_child(_box); add_child(_ghost); _ghost.material_override = _mat
	_box.visible = false; _ghost.visible = false

func active() -> bool: return game.player.held_key() == "scanner"

func hint() -> String:
	if not data.is_empty(): return "Rechtsklick setzt das Modul, R dreht, X verwirft es"
	return "Rechtsklick: erste Ecke markieren" if a.y < 0 else "Rechtsklick: gegenüberliegende Ecke markieren"

func aim(hit: Dictionary) -> void:
	_box.visible = false; _ghost.visible = false
	if not active() or hit.is_empty() or not game.playing(): return
	if data.is_empty():
		if a.y < 0: return
		var lo: Vector3i = a.min(hit.pos); var s: Vector3i = (a - hit.pos).abs() + Vector3i.ONE
		_box.visible = true; _box.scale = Vector3(s) * 1.01; _box.global_position = Vector3(lo) + Vector3(s) * .5
		_mat.albedo_color = Color(.35, .85, 1, .28) if maxi(s.x, maxi(s.y, s.z)) <= MAX else Color(1, .3, .2, .35)
	else:
		var s := _rsize()
		_at = hit.pos + hit.normal - Vector3i(s.x / 2, 0, s.z / 2)
		if hit.normal.y < 0: _at.y -= s.y - 1
		# Vom Spieler wegschieben, damit man nicht eingemauert wird
		var me := AABB(game.player.pos() - Vector3(.4, 0, .4), Vector3(.8, 1.8, .8)); var l := game.player.look()
		var away := Vector3i(signi(int(signf(l.x))), 0, 0) if absf(l.x) > absf(l.z) else Vector3i(0, 0, signi(int(signf(l.z))))
		for i in MAX:
			if me.intersects(AABB(Vector3(_at), Vector3(s))): _at += away
		_ghost.visible = true; _ghost.global_position = Vector3(_at); _mat.albedo_color = Color(.35, .85, 1, .34)

func _rsize() -> Vector3i: return size if rot % 2 == 0 else Vector3i(size.z, size.y, size.x)

func _rp(p: Vector3i) -> Vector3i:
	match rot:
		1: return Vector3i(size.z - 1 - p.z, p.y, p.x)
		2: return Vector3i(size.x - 1 - p.x, p.y, size.z - 1 - p.z)
		3: return Vector3i(p.z, p.y, size.x - 1 - p.x)
	return p

func rotate_module() -> void: rot = (rot + 1) % 4; _build()
func clear() -> void: data.clear(); a.y = -99; rot = 0; Bus.toast.emit("Scanner geleert", "scanner")

func use(hit: Dictionary) -> void:
	if hit.is_empty(): return
	if data.is_empty():
		if a.y < 0: a = hit.pos; Sfx.play("klick"); return
		var s: Vector3i = (a - hit.pos).abs() + Vector3i.ONE
		if maxi(s.x, maxi(s.y, s.z)) > MAX: Bus.toast.emit("Zu groß. Höchstens %d Blöcke je Kante" % MAX, "scanner"); return
		var lo: Vector3i = a.min(hit.pos); size = s; rot = 0
		for x in s.x:
			for y in s.y:
				for z in s.z:
					var id := world.gv(lo + Vector3i(x, y, z))
					if id == 0 or DB.blocks[id].hard < 0 or DB.blocks[id].drop == "" : continue
					data[Vector3i(x, y, z)] = DB.id(DB.blocks[id].drop) if DB.is_block(DB.id(DB.blocks[id].drop)) else 0
					if data[Vector3i(x, y, z)] == 0: data.erase(Vector3i(x, y, z))
		a.y = -99
		if data.is_empty(): return
		Sfx.play("fertig"); Bus.toast.emit("Modul gespeichert: %d Blöcke" % data.size(), "scanner"); Bus.quest_event.emit("modul", 1)
		_build(); return
	var need := cost()
	for id: int in need:
		if game.player.inv.count(id) < need[id]:
			Bus.toast.emit("Es fehlen %d × %s" % [need[id] - game.player.inv.count(id), DB.item_name(id)], DB.items[id].key); return
	for id: int in need: game.player.inv.take(id, need[id])
	var cells := data.keys()
	cells.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return p.y * 1000 + p.x * 30 + p.z < q.y * 1000 + q.x * 30 + q.z)
	for c: Vector3i in cells: queue.append([_at + _rp(c), data[c]])
	Bus.quest_event.emit("modul_gesetzt", 1)

func cost() -> Dictionary:
	var n := {}
	for c: Vector3i in data: n[data[c]] = n.get(data[c], 0) + 1
	return n

func _build() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells := {}
	for c: Vector3i in data: cells[_rp(c)] = true
	for c: Vector3i in cells:
		for d in 6:
			if cells.has(c + DB.DIRS[d]): continue
			if Mesher._corners.is_empty(): Mesher._setup()
			var q := Mesher._corners[d]
			for i: int in [0, 1, 2, 0, 2, 3]: st.add_vertex(Vector3(c) + q[i])
	_ghost.mesh = st.commit()

func _process(dt: float) -> void:
	_t += dt
	while _t > .025 and not queue.is_empty():
		_t -= .025
		var e: Array = queue.pop_front()
		var cur := world.gv(e[0])
		if cur != 0 and cur != 56 and DB.kind[cur] != DB.K_CROSS or game.player._overlaps(e[0]): game.player.inv.add(e[1]); continue
		world.set_block(e[0], e[1])
		if queue.size() % 3 == 0: Sfx.at("setz_" + str(DB.blocks[e[1]].snd), Vector3(e[0]), .6)
	if queue.is_empty(): _t = 0
