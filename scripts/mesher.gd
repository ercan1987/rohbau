class_name Mesher
extends RefCounted
## Baut das Netz eines Abschnitts (16x32x16) in kleinen Zeitscheiben.
## Farbe je Ecke: r=Verdeckung, g=Himmelslicht, b=Lampenlicht, a=Texturebene
const SX := 18 * 96
const SZ := 96
const OFF: Array[int] = [SX, -SX, 1, -1, SZ, -SZ]
static var _idx := PackedInt32Array()
static var _corners: Array[PackedVector3Array] = []
static var _norm: Array[PackedVector3Array] = []
static var _ao: Array[PackedInt32Array] = []     # je Richtung 4 Ecken * (s1, s2, c)

var key: Vector3i
var b := PackedByteArray()
var sky := PackedByteArray()
var blk := PackedByteArray()
var col := 0
var y0 := 0
var y1 := 0
var hts := PackedByteArray()
var _v: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _n: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _c: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray()]
var _u := PackedVector2Array()      # nur für Ausschnitte: Pflanzen haben eigene Koordinaten (+2)

static func _setup() -> void:
	_grow(8000)
	# u, v je Richtung so, dass die Ecken im Uhrzeigersinn von außen liegen
	var uv := [[Vector3i(0,0,1), Vector3i(0,1,0)], [Vector3i(0,1,0), Vector3i(0,0,1)], [Vector3i(1,0,0), Vector3i(0,0,1)], [Vector3i(0,0,1), Vector3i(1,0,0)], [Vector3i(0,1,0), Vector3i(1,0,0)], [Vector3i(1,0,0), Vector3i(0,1,0)]]
	var st := Vector3i(SX, 1, SZ)
	for d in 6:
		var n: Vector3i = DB.DIRS[d]; var u: Vector3i = uv[d][0]; var v: Vector3i = uv[d][1]
		var o := Vector3(maxi(n.x, 0), maxi(n.y, 0), maxi(n.z, 0))
		var cs := PackedVector3Array(); var ao := PackedInt32Array()
		for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			cs.append(o + Vector3(u) * q.x + Vector3(v) * q.y)
			var su: int = _dot(u, st) * (q.x * 2 - 1); var sv: int = _dot(v, st) * (q.y * 2 - 1); var sn := _dot(n, st)
			ao.append_array(PackedInt32Array([sn + su, sn + sv, sn + su + sv]))
		_corners.append(cs); _ao.append(ao)
		_norm.append(PackedVector3Array([n, n, n, n]))

static func _grow(quads: int) -> void:
	for i in range(_idx.size() / 6, quads):
		var k := i * 4
		_idx.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))

static func _dot(a: Vector3i, s: Vector3i) -> int: return a.x * s.x + a.y * s.y + a.z * s.z

func _init(w: World, k: Vector3i) -> void:
	if _corners.is_empty(): _setup()
	key = k
	y0 = k.y * 32; y1 = y0 + 31
	var bx := k.x * 16 - 1; var bz := k.z * 16 - 1
	var low := 96
	# 18x18 Säulen am Stück aus bis zu vier Grundstücken kopieren
	for x in range(bx, bx + 18):
		var z := bz
		while z < bz + 18:
			var n := mini(32 - (z & 31), bz + 18 - z)
			var p := w.plot_at(x, z)
			var o := ((x & 31) * 32 + (z & 31)) * 96
			if p:
				b.append_array(p.blocks.slice(o, o + n * 96)); sky.append_array(p.sky.slice(o, o + n * 96)); blk.append_array(p.blk.slice(o, o + n * 96))
				hts.append_array(p.ht.slice(o / 96, o / 96 + n)); low = mini(low, p.low)
			else:
				var e := PackedByteArray(); e.resize(n * 96); b.append_array(e); blk.append_array(e); e.fill(15); sky.append_array(e)
				var e2 := PackedByteArray(); e2.resize(n); hts.append_array(e2)
			z += n
	y0 = maxi(y0, low - 1)

func step(until: int) -> bool:
	while col < 256:
		_column(col >> 4, col & 15)
		col += 1
		if Time.get_ticks_usec() > until: return col >= 256
	return true

func _column(lx: int, lz: int) -> void:
	var hc := (lx + 1) * 18 + lz + 1
	var base := hc * 96
	var yt := mini(y1, hts[hc])
	var kind := DB.kind; var op := DB.opaque; var tex := DB.tex
	var bb := b
	for y in range(y0, yt + 1):
		var i := base + y
		var id := bb[i]
		if id == 0: continue
		var k := kind[id]
		if k == 1:
			if op[bb[i + SX]] == 0: _face(0, i, tex[id * 6], Vector3(lx, y, lz), 0)
			if op[bb[i - SX]] == 0: _face(1, i, tex[id * 6 + 1], Vector3(lx, y, lz), 0)
			if y == 95 or op[bb[i + 1]] == 0: _face(2, i, tex[id * 6 + 2], Vector3(lx, y, lz), 0)
			if y > 0 and op[bb[i - 1]] == 0: _face(3, i, tex[id * 6 + 3], Vector3(lx, y, lz), 0)
			if op[bb[i + SZ]] == 0: _face(4, i, tex[id * 6 + 4], Vector3(lx, y, lz), 0)
			if op[bb[i - SZ]] == 0: _face(5, i, tex[id * 6 + 5], Vector3(lx, y, lz), 0)
		elif k <= 3:
			for d in 6:
				if y == 0 or y == 95: continue
				var nb := bb[i + OFF[d]]
				if op[nb] == 0 and nb != id:
					if id == 50 and d != 2: continue
					_face(d, i, tex[id * 6 + d], Vector3(lx, y - (.12 if id == 50 else 0.0), lz), k - 1)
		elif k == 5: _cross(i, tex[id * 6], Vector3(lx, y, lz))
		elif k == 4:
			for bx: Array in DB.blocks[id].boxes: _box(i, tex[id * 6], Vector3(lx, y, lz), Vector3(bx[0], bx[1], bx[2]) / 16.0, Vector3(bx[3], bx[4], bx[5]) / 16.0)
		elif k == 6: _blatt(i, tex[id * 6], Vector3(lx, y, lz))
		elif k == 7: _keil(i, tex[id * 6], Vector3(lx, y, lz))

func _face(d: int, i: int, layer: int, at: Vector3, s: int) -> void:
	var ao := _ao[d]; var cs := _corners[d]; var op := DB.opaque
	var f := i + OFF[d]
	if f % 96 == 0 and d == 2: f = i
	var s0 := sky[f]; var b0 := blk[f]
	var la := layer / 255.0
	var c0: Color; var c1: Color; var c2: Color; var c3: Color
	for q in 4:
		var a1 := i + ao[q * 3]; var a2 := i + ao[q * 3 + 1]; var a3 := i + ao[q * 3 + 2]
		var o1 := op[bb_safe(a1)]; var o2 := op[bb_safe(a2)]
		var occ := 3; var sk := s0; var bl := b0; var n := 1
		if o1 == 0: sk += sky[a1]; bl += blk[a1]; n += 1
		else: occ -= 1
		if o2 == 0: sk += sky[a2]; bl += blk[a2]; n += 1
		else: occ -= 1
		if o1 + o2 == 2: occ = 0
		elif op[b[a3]] == 0: sk += sky[a3]; bl += blk[a3]; n += 1
		else: occ -= 1
		var c := Color(occ / 3.0, sk / (15.0 * n), bl / (15.0 * n), la)
		match q:
			0: c0 = c
			1: c1 = c
			2: c2 = c
			3: c3 = c
	var v := _v[s]; var cc := _c[s]
	if c0.r + c2.r >= c1.r + c3.r:
		v.append(at + cs[0]); v.append(at + cs[1]); v.append(at + cs[2]); v.append(at + cs[3])
		cc.append(c0); cc.append(c1); cc.append(c2); cc.append(c3)
	else:
		v.append(at + cs[1]); v.append(at + cs[2]); v.append(at + cs[3]); v.append(at + cs[0])
		cc.append(c1); cc.append(c2); cc.append(c3); cc.append(c0)
	_n[s].append_array(_norm[d])
	if s == 1: _u.append_array(_u0)

static var _u0 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _u1 := PackedVector2Array([Vector2(2, 3), Vector2(2, 2), Vector2(3, 2), Vector2(3, 3)])
func bb_safe(i: int) -> int: return b[i]

func _quad(s: int, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c: Color, uv := false) -> void:
	if s == 1: _u.append_array(_u1 if uv else _u0)
	_v[s].append_array(PackedVector3Array([p0, p1, p2, p3]))
	_n[s].append_array(PackedVector3Array([n, n, n, n]))
	_c[s].append_array(PackedColorArray([c, c, c, c]))

func _cross(i: int, layer: int, at: Vector3) -> void:
	var c := Color(1, sky[i] / 15.0, blk[i] / 15.0, layer / 255.0)
	_quad(1, at + Vector3(0, 0, 0), at + Vector3(0, 1, 0), at + Vector3(1, 1, 1), at + Vector3(1, 0, 1), Vector3(0, 1, .02), c, true)
	_quad(1, at + Vector3(1, 0, 0), at + Vector3(1, 1, 0), at + Vector3(0, 1, 1), at + Vector3(0, 0, 1), Vector3(0, 1, .02), c, true)

func _box(i: int, layer: int, at: Vector3, lo: Vector3, hi: Vector3) -> void:
	var c := Color(1, sky[i] / 15.0, blk[i] / 15.0, layer / 255.0)
	for d in 6:
		var cs := _corners[d]; var sz := hi - lo
		_quad(1, at + lo + cs[0] * sz, at + lo + cs[1] * sz, at + lo + cs[2] * sz, at + lo + cs[3] * sz, DB.DIRS[d], c)

## Palmwedel: hängt vom Stamm weg nach außen
func _blatt(i: int, layer: int, at: Vector3) -> void:
	var c := Color(1, sky[i] / 15.0, blk[i] / 15.0, layer / 255.0); var m := at + Vector3(.5, .5, .5)
	for d: int in [0, 1, 4, 5]:
		var nb := b[i + OFF[d]]
		if nb != 49 and nb != 52: continue
		if nb == 52 and b[i - OFF[d]] == 52: continue
		var o := -Vector3(DB.DIRS[d]); var s := o.cross(Vector3.UP) * .85; var tip := nb == 52
		var a := m - o * .6 + Vector3(0, .25 if not tip else .05, 0); var e := m + o * (.6 if not tip else .9) + Vector3(0, .05 if not tip else -.75, 0)
		_quad(1, a - s, e - s, e + s, a + s, Vector3(0, 1, .02), c); _u.resize(_u.size() - 4)
		var v0 := 2.0 if not tip else 2.5; var v1 := 2.5 if not tip else 3.0
		_u.append_array(PackedVector2Array([Vector2(2, v0), Vector2(2, v1), Vector2(3, v1), Vector2(3, v0)]))

## Sprungrampe: steigt nach -z an, Nachbarrampen in x schließen an
func _keil(i: int, layer: int, at: Vector3) -> void:
	var c := Color(1, sky[i] / 15.0, blk[i] / 15.0, layer / 255.0); var hz := b[i + SZ] == 86; var h0 := 0.0; var h1 := 1.0
	if hz: h0 = 0.0
	var a := at + Vector3(0, h1, 0); var b2 := at + Vector3(1, h1, 0); var c2 := at + Vector3(1, h0, 1); var d2 := at + Vector3(0, h0, 1)
	_quad(1, a, b2, c2, d2, Vector3(0, .8, .6), c); _quad(1, at + Vector3(1, 0, 0), b2, a, at, Vector3(0, 0, -1), c)
	_quad(1, at, a, d2, d2, Vector3(-1, 0, 0), c); _quad(1, at + Vector3(1, 0, 0), c2, c2, b2, Vector3(1, 0, 0), c)

func build(mats: Array[ShaderMaterial]) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.position = Vector3(key.x * 16, 0, key.z * 16)
	var m := ArrayMesh.new()
	for s in 3:
		var n := _v[s].size()
		if n == 0: continue
		_grow(n / 4)
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v[s]; a[Mesh.ARRAY_NORMAL] = _n[s]; a[Mesh.ARRAY_COLOR] = _c[s]
		if s == 1: a[Mesh.ARRAY_TEX_UV] = _u
		a[Mesh.ARRAY_INDEX] = _idx.slice(0, n / 4 * 6)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mats[s])
	if m.get_surface_count() > 0: mi.mesh = m
	return mi
