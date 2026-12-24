class_name World
extends Node3D
## Verwaltet Grundstücke, Licht, Änderungen und das Nachladen rund um den Spieler.
const PS := 32
const H := 96
const CS := 16
const SEC := 32

var gen: PlotGen
var world_seed := 1
var plots: Dictionary = {}          # Vector2i -> Plot
var edits: Dictionary = {}          # Vector2i -> {index: id}
var placed: Dictionary = {}         # Vector3i -> true, vom Spieler gebaut
var sections: Dictionary = {}       # Vector3i(cx, sy, cz) -> Node3D
var radius := 6
var dirty: Dictionary = {}
var center := Vector2i(99999, 0)
var mats: Array[ShaderMaterial] = []
var _want: Array[Vector3i] = []
var _want_plots: Array[Vector2i] = []
var _job: Mesher = null
var _last_key := Vector2i(99999, 99999)
var _last: Plot = null
var budget_us := 7000

func setup(s: int) -> void:
	world_seed = s
	gen = PlotGen.new(s)
	for n: String in ["chunk", "chunk_cut", "chunk_blend"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % n)
		m.set_shader_parameter("tex", DB.tex_array)
		mats.append(m)

# ---------- Zugriff ----------
func plot_at(x: int, z: int) -> Plot:
	var k := Vector2i(x >> 5, z >> 5)
	if k != _last_key:
		_last = plots.get(k)
		_last_key = k
	return _last

func gb(x: int, y: int, z: int) -> int:
	if y < 0: return 2
	if y >= H: return 0
	var p := plot_at(x, z)
	return p.blocks[((x & 31) * 32 + (z & 31)) * 96 + y] if p else 0

## Wie gv, kennt aber auch gespeicherte Änderungen in nicht geladenen Grundstücken
func at_any(v: Vector3i) -> int:
	var k := Vector2i(v.x >> 5, v.z >> 5)
	if plots.has(k): return gv(v)
	return edits.get(k, {}).get(((v.x & 31) * 32 + (v.z & 31)) * 96 + v.y, 0)

## Nächster Block einer Sorte in den Nachbargrundstücken
func nearest(id: int, from: Vector3, ymin := 1) -> Vector3:
	var best := INF; var at := Vector3.INF
	var c := Vector2i(floori(from.x / 32), floori(from.z / 32))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var p: Plot = plots.get(c + Vector2i(dx, dz))
			if not p: continue
			var i := p.blocks.find(id)
			while i >= 0:
				var v := Vector3((c.x + dx) * 32 + i / 3072 + .5, i % 96 + .5, (c.y + dz) * 32 + ((i / 96) & 31) + .5)
				var d := v.distance_squared_to(from)
				if d < best and v.y > ymin: best = d; at = v
				i = p.blocks.find(id, i + 1)
	return at

## Freie Sicht zwischen zwei Punkten? Glas, Gerüst und Laub lassen Blicke durch
func sees(a: Vector3, b: Vector3) -> bool:
	var d := b - a; var n := maxi(1, ceili(d.length() / .4)); var st := d / n; var p := a; var lc := Vector3i(0, -99, 0)
	for i in n - 1:
		p += st
		var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
		if c == lc: continue
		lc = c
		if DB.opaque[gb(c.x, c.y, c.z)] == 1: return false
	return true

func gv(v: Vector3i) -> int: return gb(v.x, v.y, v.z)
func is_loaded(x: int, z: int) -> bool: return plot_at(x, z) != null
func solid(x: int, y: int, z: int) -> bool: return DB.solid[gb(x, y, z)] == 1

func light_at(pos: Vector3) -> Vector2:
	var x := floori(pos.x); var y := clampi(floori(pos.y), 0, H - 1); var z := floori(pos.z)
	var p := plot_at(x, z)
	if not p: return Vector2(1, 0)
	var i := ((x & 31) * 32 + (z & 31)) * 96 + y
	return Vector2(p.sky[i] / 15.0, p.blk[i] / 15.0)

func top_y(x: int, z: int) -> int:
	var p := plot_at(x, z)
	return p.ht[(x & 31) * 32 + (z & 31)] if p else 40

func biome_name(pos: Vector3) -> String:
	if pos.y < 34: return "Unterwelt"
	return PlotGen.BIOME_NAMES[gen.biome(Vector2i(floori(pos.x / 32), floori(pos.z / 32)))]

# ---------- Nachladen ----------
func update_center(pos: Vector3) -> void:
	var c := Vector2i(floori(pos.x / CS), floori(pos.z / CS))
	if c == center: return
	center = c
	if _pj and maxi(absi(_pj.key.x - (c.x >> 1)), absi(_pj.key.y - (c.y >> 1))) > radius: _pj = null
	_want.clear(); _want_plots.clear()
	var pr := ceili((radius + 1) / 2.0) + 1
	var pc := Vector2i(c.x >> 1, c.y >> 1)
	for dx in range(-pr, pr + 1):
		for dz in range(-pr, pr + 1):
			var k := pc + Vector2i(dx, dz)
			if not plots.has(k) and not (_pj and _pj.key == k): _want_plots.append(k)
	_want_plots.sort_custom(func(a: Vector2i, d: Vector2i) -> bool: return (a - pc).length_squared() > (d - pc).length_squared())
	for dx in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			if dx * dx + dz * dz > (radius + .5) * (radius + .5): continue
			for sy in 3:
				var k := Vector3i(c.x + dx, sy, c.y + dz)
				if not sections.has(k): _want.append(k)
	_want.sort_custom(func(a: Vector3i, d: Vector3i) -> bool: return _rank(a) > _rank(d))
	# Fernes entladen
	for k: Vector3i in sections.keys():
		if maxi(absi(k.x - c.x), absi(k.z - c.y)) > radius + 2:
			sections[k].queue_free(); sections.erase(k)
	for k: Vector2i in plots.keys():
		if maxi(absi(k.x - pc.x), absi(k.y - pc.y)) > pr + 1: plots.erase(k)
	_last_key = Vector2i(99999, 99999)

func _rank(k: Vector3i) -> int:
	var d := (k.x - center.x) * (k.x - center.x) + (k.z - center.y) * (k.z - center.y)
	return d * 2 + (6 if k.y == 0 else 0)

func pending() -> int: return _want.size() + (_want_plots.size() + (1 if _pj else 0)) * 3

var _cull_t := 0
func _process(_d: float) -> void:
	if gen: work(budget_us)
	_cull_t -= 1
	if _cull_t > 0: return
	_cull_t = 10
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var p := cam.global_position; var deep := p.y < 37
	for k: Vector3i in sections:
		if k.y == 0: (sections[k] as Node3D).visible = deep or Vector2(k.x * 16 + 8 - p.x, k.z * 16 + 8 - p.z).length_squared() < 700

func work(us: int) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < us:
		if _job:
			if _job.step(t0 + us): _finish_job()
			continue
		if _pj: _load_step(t0 + us); continue
		if not dirty.is_empty():
			var k: Vector3i = dirty.keys()[0]
			dirty.erase(k)
			if sections.has(k): _job = Mesher.new(self, k)
			continue
		# Grundstücke nur so weit voraus wie nötig
		if not _want.is_empty() and _ready_for(_want[-1]):
			var k: Vector3i = _want.pop_back()
			if not sections.has(k): _job = Mesher.new(self, k)
			continue
		if not _want_plots.is_empty():
			var pk: Vector2i = _want_plots.pop_back()
			if not plots.has(pk): _pj = Plot.new(); _pj.key = pk; _stage = 0
			continue
		if not _want.is_empty(): center = Vector2i(99999, 0)
		return

func _ready_for(k: Vector3i) -> bool:
	# Alle Grundstücke, deren Licht hier hineinreichen kann
	for dx: int in [-15, 31]:
		for dz: int in [-15, 31]:
			if not plots.has(Vector2i((k.x * 16 + dx) >> 5, (k.z * 16 + dz) >> 5)): return false
	return true

func _finish_job() -> void:
	var k := _job.key
	if sections.has(k): sections[k].queue_free()
	var n := _job.build(mats)
	add_child(n)
	sections[k] = n
	_job = null

func remesh_now(k: Vector3i) -> void:
	if not sections.has(k): return
	dirty.erase(k)
	if _job and _job.key == k: _job = null
	var keep := _job
	_job = Mesher.new(self, k)
	_job.step(0x7fffffffffffffff)
	_finish_job()
	_job = keep

## Grundstück laden, verteilt auf mehrere Schritte, damit kein Bild hängen bleibt
var _pj: Plot = null
var _stage := 0
var _q := PackedInt32Array()
var _h := 0
func _load_step(until: int) -> void:
	var p := _pj
	match _stage:
		0: _fill_plot(p)
		1: _q = Lighting.begin(p); _h = 0
		2:
			_h = Lighting.flood(p.blocks, p.sky, _q, _h, until)
			if _h < _q.size(): return
			_q = Lighting.begin_lamps(p); _h = 0
		3:
			_h = Lighting.flood(p.blocks, p.blk, _q, _h, until)
			if _h < _q.size(): return
			_pj = null; _add_plot(p); return
	_stage += 1

func _fill_plot(p: Plot) -> void:
	var k := p.key
	gen.build(p)
	if edits.has(k):
		var e: Dictionary = edits[k]
		for i: int in e:
			p.blocks[i] = e[i]
			var y := i % 96; var c := i / 96
			if e[i] == 0 or DB.opaque[e[i]] == 0: p.low = mini(p.low, y)
			if e[i] != 0:
				p.ht[c] = maxi(p.ht[c], y)
				if DB.light[e[i]] > 0: p.lamps.append(i)

func _add_plot(p: Plot) -> void:
	plots[p.key] = p
	_last_key = Vector2i(99999, 99999)
	Lighting.join_neighbours(self, p)
	Bus.plot_loaded.emit(p.key)

func load_plot(k: Vector2i) -> void:
	if _pj and _pj.key == k: _pj = null
	var p := Plot.new(); p.key = k
	_fill_plot(p); Lighting.init_plot(p); _add_plot(p)

# ---------- Ändern ----------
func set_block(v: Vector3i, id: int, by_player := true, now := false) -> void:
	if v.y < 1 or v.y >= H: return
	var k := Vector2i(v.x >> 5, v.z >> 5)
	var i := ((v.x & 31) * 32 + (v.z & 31)) * 96 + v.y
	if not edits.has(k): edits[k] = {}
	edits[k][i] = id
	if id != 0 and by_player: placed[v] = true
	elif id == 0: placed.erase(v)
	var p: Plot = plots.get(k)
	if _pj and _pj.key == k: _stage = 0      # wird gerade geladen: mit der Änderung neu anfangen
	var old := 0
	if p:
		old = p.blocks[i]
		if old == id: return
		p.blocks[i] = id
		var c := i / 96
		if id != 0: p.ht[c] = maxi(p.ht[c], v.y)
		if id == 0 or DB.opaque[id] == 0: p.low = mini(p.low, v.y)
		mark(v.x, v.y, v.z)
		Lighting.changed(self, v, old, id)
		if now: remesh_now(Vector3i(v.x >> 4, v.y / 32, v.z >> 4))
	Bus.block_changed.emit(v, old, id)

func mark(x: int, y: int, z: int) -> void:
	var cx := x >> 4; var cz := z >> 4; var sy := y / 32
	dirty[Vector3i(cx, sy, cz)] = true
	var lx := x & 15; var lz := z & 15; var ly := y & 31
	if lx == 0: dirty[Vector3i(cx - 1, sy, cz)] = true
	elif lx == 15: dirty[Vector3i(cx + 1, sy, cz)] = true
	if lz == 0: dirty[Vector3i(cx, sy, cz - 1)] = true
	elif lz == 15: dirty[Vector3i(cx, sy, cz + 1)] = true
	if ly == 0 and sy > 0: dirty[Vector3i(cx, sy - 1, cz)] = true
	elif ly == 31 and sy < 2: dirty[Vector3i(cx, sy + 1, cz)] = true

# ---------- Strahl ----------
## Liefert {pos, normal, id} oder leeres Dictionary
func ray(from: Vector3, dir: Vector3, reach: float, water := false) -> Dictionary:
	var c := Vector3i(from.floor())
	var step := Vector3i(signi(int(signf(dir.x))), signi(int(signf(dir.y))), signi(int(signf(dir.z))))
	var td := Vector3(absf(1.0 / dir.x) if dir.x != 0 else INF, absf(1.0 / dir.y) if dir.y != 0 else INF, absf(1.0 / dir.z) if dir.z != 0 else INF)
	var tm := Vector3(
		((c.x + 1 - from.x) if step.x > 0 else (from.x - c.x)) * td.x if dir.x != 0 else INF,
		((c.y + 1 - from.y) if step.y > 0 else (from.y - c.y)) * td.y if dir.y != 0 else INF,
		((c.z + 1 - from.z) if step.z > 0 else (from.z - c.z)) * td.z if dir.z != 0 else INF)
	var n := Vector3i.ZERO
	var t := 0.0
	while t <= reach:
		var id := gb(c.x, c.y, c.z)
		if id != 0 and (water or id != 56): return {"pos": c, "normal": n, "id": id, "t": t}
		if tm.x < tm.y and tm.x < tm.z: c.x += step.x; t = tm.x; tm.x += td.x; n = Vector3i(-step.x, 0, 0)
		elif tm.y < tm.z: c.y += step.y; t = tm.y; tm.y += td.y; n = Vector3i(0, -step.y, 0)
		else: c.z += step.z; t = tm.z; tm.z += td.z; n = Vector3i(0, 0, -step.z)
	return {}

# ---------- Körper ----------
func box_hits(p: Vector3, hw: float, h: float) -> bool:
	for x in range(floori(p.x - hw), floori(p.x + hw) + 1):
		for z in range(floori(p.z - hw), floori(p.z + hw) + 1):
			for y in range(floori(p.y), floori(p.y + h) + 1):
				if DB.solid[gb(x, y, z)] == 1: return true
	return false

## Bewegt einen Quader achsenweise. b braucht pos, vel, on_floor; step_up erlaubt einen Block Stufe.
func move_body(b: Dictionary, hw: float, h: float, dt: float, step_up: bool) -> void:
	var p: Vector3 = b.pos; var v: Vector3 = b.vel
	var was_floor: bool = b.on_floor
	b.hit_wall = false; b.stepped = 0.0
	var n := maxi(1, ceili(v.length() * dt / .4)); var sdt := dt / n
	for _i in n:
		var q := p; q.y += v.y * sdt
		if box_hits(q, hw, h):
			if v.y < 0: q.y = floorf(q.y) + 1.0; b.on_floor = true
			else: q.y = p.y
			if box_hits(q, hw, h): q.y = p.y
			v.y = 0
		elif v.y != 0: b.on_floor = false
		p = q
		for ax in [0, 2]:
			if v[ax] == 0: continue
			q = p; q[ax] += v[ax] * sdt
			if box_hits(q, hw, h):
				var up := q; up.y = floorf(p.y + .01) + 1.001
				if step_up and (was_floor or b.on_floor) and not box_hits(up, hw, h) and not box_hits(Vector3(p.x, up.y, p.z), hw, h):
					b.stepped += up.y - p.y; p = up
				else: v[ax] = 0; b.hit_wall = true
			else: p = q
	b.pos = p; b.vel = v
