class_name Wegfeld
extends RefCounted
## Wegekarte zu einem Ziel durch die Blockwelt, mit Treppen, Leitern und dem Preis fürs Einreißen gebauter Wände.
## Wird über mehrere Bilder verteilt gerechnet (rechne), danach liefert naechste() für jede Zelle den nächsten Schritt.
const S := 72
const H := 36
const VOLL := 1 << 28
var w: World
var o: Vector3i
var dist := PackedInt32Array()
var kk := PackedInt32Array()
var fertig := false
var _e: Array = []
var _d := 0
var _leer := 0
const DV: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

func _init(welt: World, ziel: Vector3i) -> void:
	w = welt; o = Vector3i(ziel.x - S / 2, 6, ziel.z - S / 2); dist.resize(S * S * H); dist.fill(VOLL); kk.resize(S * S * H); kk.fill(-1)
	for i in 128: _e.append(PackedInt32Array())
	for d: Vector3i in DV: for y in [0, 1, -1]: var c := ziel + d + Vector3i(0, y, 0); if DB.solid[w.gv(c)] == 0: var i := _i(c); if i >= 0: dist[i] = 0; _e[0].append(i)
func _i(c: Vector3i) -> int: var q := c - o; return (q.x * S + q.z) * H + q.y if q.x >= 0 and q.z >= 0 and q.x < S and q.z < S and q.y >= 0 and q.y < H - 3 else -1
func _c(i: int) -> Vector3i: return o + Vector3i(i / (S * H), i % H, (i / H) % S)
func _block(c: Vector3i) -> int:
	var id := w.gv(c)
	if DB.solid[id] == 0: return 0
	if DB.climb[id] == 1 or id == 101 or not w.placed.has(c): return VOLL
	return 4 + int(minf(DB.hard[id], 20) * 5)
func kost(c: Vector3i, i: int) -> int:
	if kk[i] < 0: kk[i] = mini(VOLL, _block(c) + _block(c + Vector3i.UP))
	return kk[i]
func leiter(c: Vector3i) -> bool:
	for d: Vector3i in DV: if DB.climb[w.gv(c + d)] == 1: return true
	return false
func boden(c: Vector3i) -> bool: return DB.solid[w.gv(c + Vector3i.DOWN)] == 1 or leiter(c)

func rechne(us: int) -> bool:
	if fertig: return true
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < us:
		var b: PackedInt32Array = _e[_d & 127]
		if b.is_empty():
			_d += 1; _leer += 1
			if _leer > 128: fertig = true; _e.clear(); return true
			continue
		_leer = 0; var i := b[-1]; b.remove_at(b.size() - 1); _e[_d & 127] = b
		if dist[i] != _d: continue
		var c := _c(i); var k := kost(c, i); if k >= VOLL: continue
		var n := _d + 1 + k
		for d: Vector3i in DV:
			var p := c + d; _setz(p, n)
			if DB.solid[w.gv(p + Vector3i.UP)] == 0 and w.gv(c + Vector3i.DOWN) != 0: _setz(p + Vector3i.DOWN, n + 1)
			for h in range(1, 4):
				if DB.solid[w.gv(c + Vector3i(0, h + 1, 0))] == 1: break
				_setz(p + Vector3i(0, h, 0), n + h)
		# Über einem Loch: von hier geht es einfach nach unten
		if DB.solid[w.gv(c + Vector3i.UP)] == 0:
			for h in range(1, 4):
				var q := c + Vector3i(0, h, 0)
				if DB.solid[w.gv(q)] == 1 or boden(q): break
				var j := _i(q); if j >= 0 and dist[j] >= VOLL: dist[j] = _d + h
		if leiter(c): _setz(c + Vector3i.UP, n + 1, true); _setz(c + Vector3i.DOWN, n + 1, true)
	return false
func _setz(p: Vector3i, n: int, senkrecht := false) -> void:
	var i := _i(p)
	if i < 0 or dist[i] <= n or n > 900: return
	if not boden(p) or senkrecht and not leiter(p) or kost(p, i) >= VOLL: return
	dist[i] = n; _e[n & 127].append(i)

func wert(c: Vector3i) -> int: var i := _i(c); return dist[i] if i >= 0 else VOLL
## Weg samt Aufwand, die Zelle selbst frei zu machen. Ohne ihn graben sich Leute längs durch Mauern
func _mit(c: Vector3i) -> int: var i := _i(c); return mini(VOLL, dist[i] + kost(c, i)) if i >= 0 and dist[i] < VOLL else VOLL
## Nächste Zelle auf dem Weg, oder MAX
func naechste(p: Vector3) -> Vector3i:
	var c := Vector3i((p + Vector3(0, .1, 0)).floor()); var b := wert(c); var r := Vector3i.MAX
	if b >= VOLL: for d: Vector3i in DV + [Vector3i.DOWN, Vector3i.UP]: if _mit(c + d) < b: b = _mit(c + d); r = c + d
	if r != Vector3i.MAX or b >= VOLL: return r
	for d: Vector3i in DV: for y in [0, 1, -1, -2, -3]: var q := c + d + Vector3i(0, y, 0); var v := _mit(q); if v < b: b = v; r = q
	for d: Vector3i in [Vector3i.UP, Vector3i.DOWN]: if _mit(c + d) < b and (leiter(c) or leiter(c + d) or d == Vector3i.DOWN and DB.solid[w.gv(c + d)] == 0): b = _mit(c + d); r = c + d
	return r
