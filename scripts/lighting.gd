class_name Lighting
extends RefCounted
## Himmels- und Lampenlicht, je 0..15, breitet sich blockweise aus.
static var _sky_cols: Array[PackedByteArray] = []

static func init_plot(p: Plot) -> void:
	var q := begin(p); flood(p.blocks, p.sky, q, 0, 0x7fffffffffffffff)
	q = begin_lamps(p); flood(p.blocks, p.blk, q, 0, 0x7fffffffffffffff)

## Himmelslicht senkrecht einfüllen, liefert die Startpunkte für das Ausbreiten
static func begin(p: Plot) -> PackedInt32Array:
	if _sky_cols.is_empty():
		for t in 97:
			var c := PackedByteArray(); c.resize(96)
			for y in 96: c[y] = 15 if y > t else 0
			_sky_cols.append(c)
	var b := p.blocks
	var op := DB.opaque
	var top := PackedByteArray(); top.resize(1024)
	var sky := PackedByteArray()
	for c in 1024:
		var y: int = p.ht[c]
		var o := c * 96
		while y > 0 and b[o + y] == 0: y -= 1
		p.ht[c] = y
		while y > 0 and op[b[o + y]] == 0: y -= 1
		top[c] = y
		sky.append_array(_sky_cols[y])
	p.top = top; p.sky = sky
	var q := PackedInt32Array()
	for c in 1024:
		var t := top[c]; var x := c >> 5; var z := c & 31
		var m := t
		if x > 0: m = maxi(m, top[c - 32])
		if x < 31: m = maxi(m, top[c + 32])
		if z > 0: m = maxi(m, top[c - 1])
		if z < 31: m = maxi(m, top[c + 1])
		for y in range(t + 1, m + 1): q.append(c * 96 + y)
	return q

static func begin_lamps(p: Plot) -> PackedInt32Array:
	var blk := PackedByteArray(); blk.resize(PlotGen.S * PlotGen.S * 96)
	var q := PackedInt32Array()
	for i in p.lamps:
		if DB.light[p.blocks[i]] > 0: blk[i] = DB.light[p.blocks[i]]; q.append(i)
	p.blk = blk
	return q

## Ausbreiten ab Stelle h, bricht zur Zeit until ab und liefert, wie weit es kam
static func flood(b: PackedByteArray, a: PackedByteArray, q: PackedInt32Array, h: int, until: int) -> int:
	var op := DB.opaque
	while h < q.size():
		if h & 255 == 255 and Time.get_ticks_usec() > until: return h
		var i := q[h]; h += 1
		var l := a[i] - 1
		if l <= 0: continue
		var y := i % 96; var z := (i / 96) & 31; var x := i / 3072
		if y > 0 and a[i - 1] < l and op[b[i - 1]] == 0: a[i - 1] = l; q.append(i - 1)
		if y < 95 and a[i + 1] < l and op[b[i + 1]] == 0: a[i + 1] = l; q.append(i + 1)
		if z > 0 and a[i - 96] < l and op[b[i - 96]] == 0: a[i - 96] = l; q.append(i - 96)
		if z < 31 and a[i + 96] < l and op[b[i + 96]] == 0: a[i + 96] = l; q.append(i + 96)
		if x > 0 and a[i - 3072] < l and op[b[i - 3072]] == 0: a[i - 3072] = l; q.append(i - 3072)
		if x < 31 and a[i + 3072] < l and op[b[i + 3072]] == 0: a[i + 3072] = l; q.append(i + 3072)
	return h

## Licht über die Grenzen zu schon geladenen Nachbarn austauschen
static func join_neighbours(w: World, p: Plot) -> void:
	var op := DB.opaque
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Plot = w.plots.get(p.key + d)
		if not n: continue
		var lo := mini(p.low, n.low)
		var qs: Array[Vector3i] = []; var qb: Array[Vector3i] = []
		for i in 32:
			var ax := 31 if d.x > 0 else 0 if d.x < 0 else i; var az := 31 if d.y > 0 else 0 if d.y < 0 else i
			var bx := 31 - ax if d.x != 0 else i; var bz := 31 - az if d.y != 0 else i
			var ca := (ax * 32 + az) * 96; var cb := (bx * 32 + bz) * 96
			for y in range(lo, maxi(p.top[ax * 32 + az], n.top[bx * 32 + bz]) + 1):
				var sa := p.sky[ca + y]; var sb := n.sky[cb + y]
				var la := p.blk[ca + y]; var lb := n.blk[cb + y]
				if sa > sb + 1 and op[n.blocks[cb + y]] == 0: qs.append(Vector3i(p.key.x * 32 + ax, y, p.key.y * 32 + az))
				elif sb > sa + 1 and op[p.blocks[ca + y]] == 0: qs.append(Vector3i(n.key.x * 32 + bx, y, n.key.y * 32 + bz))
				if la > lb + 1 and op[n.blocks[cb + y]] == 0: qb.append(Vector3i(p.key.x * 32 + ax, y, p.key.y * 32 + az))
				elif lb > la + 1 and op[p.blocks[ca + y]] == 0: qb.append(Vector3i(n.key.x * 32 + bx, y, n.key.y * 32 + bz))
		if qs.size(): _spread(w, qs, true)
		if qb.size(): _spread(w, qb, false)

static func _lv(w: World, v: Vector3i, sky: bool) -> int:
	if v.y < 0: return 0
	if v.y > 95: return 15 if sky else 0
	var p := w.plot_at(v.x, v.z)
	if not p: return 0
	var i := ((v.x & 31) * 32 + (v.z & 31)) * 96 + v.y
	return p.sky[i] if sky else p.blk[i]

static func _spread(w: World, q: Array[Vector3i], sky: bool) -> void:
	var op := DB.opaque; var h := 0
	while h < q.size():
		var v := q[h]; h += 1
		var l := _lv(w, v, sky)
		for d in 6:
			var n: Vector3i = v + DB.DIRS[d]
			if n.y < 0 or n.y > 95: continue
			var p := w.plot_at(n.x, n.z)
			if not p: continue
			var i := ((n.x & 31) * 32 + (n.z & 31)) * 96 + n.y
			if op[p.blocks[i]] == 1: continue
			var nl := 15 if sky and d == 3 and l == 15 else l - 1
			var a := p.sky if sky else p.blk
			if a[i] >= nl: continue
			a[i] = nl
			w.mark(n.x, n.y, n.z)
			if nl > 1: q.append(n)

static func _remove(w: World, start: Vector3i, sky: bool) -> void:
	var l0 := _lv(w, start, sky)
	var q: Array[Vector3i] = [start]; var ls := PackedInt32Array([l0]); var again: Array[Vector3i] = []
	var sp := w.plot_at(start.x, start.z); var si := ((start.x & 31) * 32 + (start.z & 31)) * 96 + start.y
	if sky: sp.sky[si] = 0
	else: sp.blk[si] = 0
	var h := 0
	while h < q.size():
		var v := q[h]; var l := ls[h]; h += 1
		for d in 6:
			var n: Vector3i = v + DB.DIRS[d]
			if n.y < 0 or n.y > 95: continue
			var p := w.plot_at(n.x, n.z)
			if not p: continue
			var i := ((n.x & 31) * 32 + (n.z & 31)) * 96 + n.y
			var a := p.sky if sky else p.blk
			var nl := a[i]
			if nl == 0: continue
			if nl < l or (sky and d == 3 and l == 15 and nl == 15):
				if not sky and DB.light[p.blocks[i]] >= nl: again.append(n); continue
				a[i] = 0; w.mark(n.x, n.y, n.z); q.append(n); ls.append(nl)
			else: again.append(n)
	_spread(w, again, sky)

static func changed(w: World, v: Vector3i, old: int, id: int) -> void:
	var p := w.plot_at(v.x, v.z); var c := (v.x & 31) * 32 + (v.z & 31); var i := c * 96 + v.y
	var was := DB.opaque[old]; var now := DB.opaque[id]
	if DB.light[old] > 0 and DB.light[id] != DB.light[old]: _remove(w, v, false)
	if now == 1 and was == 0:
		if v.y > p.top[c]: p.top[c] = v.y
		if p.sky[i] > 0: _remove(w, v, true)
		if p.blk[i] > 0 and DB.light[id] == 0: _remove(w, v, false)
	elif now == 0 and was == 1:
		if v.y == p.top[c]:
			var y := v.y
			while y > 0 and DB.opaque[p.blocks[c * 96 + y]] == 0: y -= 1
			p.top[c] = y
		var q: Array[Vector3i] = []
		for d: Vector3i in DB.DIRS: q.append(v + d)
		if v.y == 95: p.sky[i] = 15; q.append(v)
		_spread(w, q, true)
		q = []
		for d: Vector3i in DB.DIRS: q.append(v + d)
		_spread(w, q, false)
	if DB.light[id] > 0:
		p.blk[i] = DB.light[id]
		_spread(w, [v] as Array[Vector3i], false)
