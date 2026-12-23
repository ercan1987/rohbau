class_name Sites
extends Node3D
## Bauplätze: feste Vorhaben mit blauem Bauplan. Material am Bauschild abgeben, der Rest baut sich selbst.
## Wer mag, kann die blauen Stellen auch von Hand füllen.
const HOUSE := Vector3i(9, 40, 41)
const POWER := Vector3i(-20, 40, 46)
const TOWER := Vector3i(51, 40, -13)
const SIGNS := {"haus": Vector3i(19, 41, 40), "werk": Vector3i(-14, 41, 43), "turm": Vector3i(46, 41, -8)}
const NAMES := {"haus": "Ritas Haus", "werk": "Umspannwerk", "schaft": "Fernsehturm: Schaft", "kanzel": "Fernsehturm: Kanzel", "antenne": "Fernsehturm: Antenne"}
const SIGN_OF := {"haus": "haus", "werk": "werk", "schaft": "turm", "kanzel": "turm", "antenne": "turm"}
## Benötigtes Material. Ein Stück kann mehrere Blöcke des Bauplans ergeben
const NEED := {"haus": {"bretter": 24, "glas": 4}, "werk": {"beton": 16, "stahl": 4}, "schaft": {"beton": 40}, "kanzel": {"stahl": 10, "glas": 12}, "antenne": {"stahl": 6, "strahler": 2, "richtkranz": 1}}

static var _cache: Dictionary = {}
var game: Main
var done: Dictionary = {}
var queue: Array = []
var _ghost := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _shown := ""
var _missing: Dictionary = {}     # Material -> Array[Vector3i]
var _dirty := true
var _t := 0.0

## Bauplan eines Vorhabens: Position -> Block
static func cells(n: String) -> Dictionary:
	if _cache.has(n): return _cache[n]
	var c: Dictionary = {}
	match n:
		"haus":
			var h := HOUSE
			for i in 5:
				for x in range(h.x + 2, h.x + 9):
					c[Vector3i(x, h.y + 4 + i, h.z + i)] = DB.id("bretter")
					if i == 0: c[Vector3i(x, h.y + 4, h.z - 1)] = DB.id("bretter")
			for x: int in [h.x + 2, h.x + 6]:
				for y: int in [2, 3]: c[Vector3i(x, h.y + y, h.z)] = DB.id("glas")
		"werk":
			var p := POWER
			for x in range(0, 9):
				for z in range(0, 7):
					if x in [0, 8] or z in [0, 6]:
						for y in range(2, 5):
							if not (z == 0 and x in [3, 4, 5] and y < 4): c[p + Vector3i(x, y, z)] = DB.id("beton")
			for q: Vector2i in [Vector2i(1, 1), Vector2i(7, 1), Vector2i(1, 5), Vector2i(7, 5)]:
				for y in range(5, 9): c[p + Vector3i(q.x, y, q.y)] = DB.id("stahl")
			for x in range(2, 7): c[p + Vector3i(x, 8, 1)] = DB.id("stahl"); c[p + Vector3i(x, 8, 5)] = DB.id("stahl")
		"schaft": _ring(c, 18, 30, 2.0, 2.9, "beton")
		"kanzel":
			_ring(c, 31, 31, 0.9, 5.2, "stahl"); _ring(c, 32, 34, 4.3, 5.2, "glas"); _ring(c, 35, 35, 0.0, 5.2, "stahl"); _ring(c, 36, 36, 0.0, 3.2, "stahl")
		"antenne":
			for y in range(37, 49): c[TOWER + Vector3i(0, y, 0)] = DB.id("stahl")
			for y: int in [40, 44]:
				for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]: c[TOWER + Vector3i(0, y, 0) + d] = DB.id("strahler")
			c[TOWER + Vector3i(0, 49, 0)] = DB.id("richtkranz")
	_cache[n] = c
	return c

static func _ring(c: Dictionary, y0: int, y1: int, r0: float, r1: float, key: String) -> void:
	for x in range(-6, 7):
		for z in range(-6, 7):
			var d := Vector2(x, z).length()
			if d >= r0 and d <= r1:
				for y in range(y0, y1 + 1): c[TOWER + Vector3i(x, y, z)] = DB.id(key)

func _ready() -> void:
	_mat.shader = load("res://shaders/plan.gdshader")
	_ghost.material_override = _mat; _ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _ghost.extra_cull_margin = 400
	add_child(_ghost)
	Bus.block_changed.connect(func(p: Vector3i, _o: int, _n: int) -> void:
		if _shown != "" and cells(_shown).has(p): _dirty = true)

func active() -> String: return _shown
func show_site(n: String) -> void:
	if n != _shown: _shown = n; _dirty = true; _missing.clear(); _refresh()

static func same(a: int, b: int) -> bool: return a == b or (a == 49 and b == 48) or (a == 13 and b == 12)

func _refresh() -> void:
	_dirty = false; _missing.clear()
	if _shown == "": _ghost.mesh = null; return
	var pl := cells(_shown); var open := {}
	for p: Vector3i in pl:
		# Jeder feste Block zählt. Nur noch leere Stellen sind offen
		var id := game.world.at_any(p)
		if id == 0 or DB.kind[id] == DB.K_CROSS:
			open[p] = true
			var k: String = DB.items[pl[p]].key
			if not _missing.has(k): _missing[k] = []
			_missing[k].append(p)
	if open.is_empty():
		_ghost.mesh = null
		if queue.is_empty() and not done.has(_shown):
			done[_shown] = true; game.site_done(_shown)
		return
	if Mesher._corners.is_empty(): Mesher._setup()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3i in open:
		for d in 6:
			if open.has(p + DB.DIRS[d]): continue
			st.set_normal(DB.DIRS[d])
			for i: int in [0, 1, 2, 0, 2, 3]: st.add_vertex(Vector3(p) + Mesher._corners[d][i])
	_ghost.mesh = st.commit()

func total(k: String) -> int: return NEED[_shown][k]
## Wie viele Stück eines Materials noch fehlen (Unterwegs-Blöcke zählen als eingebaut)
func left(k: String) -> int:
	var all := 0
	for p: Vector3i in cells(_shown): if DB.items[cells(_shown)[p]].key == k: all += 1
	var miss: int = (_missing.get(k, []) as Array).size()
	for e: Array in queue: if DB.items[e[1]].key == k: miss -= 1
	return clampi(ceili(float(maxi(miss, 0)) * total(k) / all), 0, total(k))

func have(k: String) -> int:
	var n := game.player.inv.count(DB.id(k))
	if k == "beton": n += game.player.inv.count(DB.id("betonsack")) * 8
	return n

func progress() -> float:
	if _shown == "": return 0
	var m := 0
	for k: String in _missing: m += _missing[k].size()
	return 1.0 - float(m) / cells(_shown).size()

func deliver() -> void:
	if _shown == "" or game.quests.current().get("site", "") != _shown: Bus.toast.emit("Hier ist gerade nichts zu tun. Dein Auftrag steht oben links", "schild"); return
	if not queue.is_empty(): Bus.toast.emit("Wird gerade eingebaut", "schild"); return
	var used := false; var lack: Array[String] = []
	for k: String in NEED[_shown]:
		var want := left(k)
		if want == 0: continue
		var n := mini(want, have(k))
		if n < want: lack.append("%d × %s" % [want - n, DB.item_name(DB.id(k))])
		if n == 0: continue
		used = true
		var rest := n; var direct := mini(rest, game.player.inv.count(DB.id(k)))
		game.player.inv.take(DB.id(k), direct); rest -= direct
		if rest > 0:
			var bags := ceili(rest / 8.0); game.player.inv.take(DB.id("betonsack"), bags)
			if bags * 8 > rest: game.player.inv.add(DB.id("beton"), bags * 8 - rest)
		var a: Array = _missing[k]
		a.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return p.y * 10000 + p.x * 100 + p.z < q.y * 10000 + q.x * 100 + q.z)
		var cnt := a.size() if n == want else mini(a.size(), roundi(float(a.size()) * n / want))
		for p: Vector3i in a.slice(0, cnt): queue.append([p, cells(_shown)[p]])
	if used:
		queue.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)
		Sfx.play("kiste"); Bus.quest_event.emit("geliefert", 1)
	if lack.size(): Bus.toast.emit(("Eingebaut. Noch nötig: " if used else "Es fehlt noch: ") + ", ".join(lack), "schild")

func sign_at(p: Vector3i) -> String:
	for k: String in SIGNS:
		if p == SIGNS[k] or p == SIGNS[k] + Vector3i.UP: return k
	return ""

func _process(dt: float) -> void:
	if not game.active: return
	_t += dt
	var step := clampf(5.0 / maxf(1, queue.size() + 20), .02, .09)
	while _t > step and not queue.is_empty():
		_t -= step
		var e: Array = queue.pop_front(); var id: int = e[1]
		if game.world.at_any(e[0]) in [0, 58, 63, 64]:
			game.world.set_block(e[0], id, false)
			if queue.size() % 2 == 0: Sfx.at("setz_" + str(DB.blocks[id].snd), Vector3(e[0]), .8)
			game.fx.chips(Vector3(e[0]) + Vector3.ONE * .5, id, 4)
		_dirty = true
	if queue.is_empty(): _t = 0
	if _dirty and Engine.get_process_frames() % 6 == 0: _refresh()
