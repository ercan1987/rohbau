class_name Fern
extends RefCounted
## Grobes Modell eines Grundstücks für die Ferne: nur Flächen unter freiem Himmel, zu großen Rechtecken zusammengefasst.
var v := PackedVector3Array()
var n := PackedVector3Array()
var col := PackedColorArray()
var u := PackedVector2Array()
var d := 0
var p: Plot
var nr := 0
const G := Karte.G
static var skip: Dictionary = {}

func _init(pl: Plot, nummer: int) -> void:
	p = pl; nr = nummer
	if skip.is_empty(): for k: String in ["mast", "laterne", "zaun", "geruest", "blume", "farn", "glas", "palmblatt", "fahnenmast"]: skip[DB.id(k)] = true

func _b(x: int, y: int, z: int) -> int: return p.blocks[(x * 32 + z) * 96 + y]
func _voll(id: int) -> bool: return id != 0 and not skip.has(id) and DB.kind[id] in [1, 2, 3, 4]

## Eine der sechs Richtungen je Aufruf, liefert true wenn fertig
func step() -> bool:
	if d >= 6: return true
	var dir := DB.DIRS[d]; var ax := 0 if dir.x != 0 else 1 if dir.y != 0 else 2; var tief := 96 if ax == 1 else 32
	var a1 := 2 if ax == 0 else 0; var a2 := 1 if ax != 1 else 2; var n1 := 32; var n2 := 96 - G if a2 == 1 else 32
	for s in range(G if ax == 1 else 0, tief):
		var m := PackedInt32Array(); m.resize(n1 * n2); var any := false
		for i in n1:
			for j in n2:
				var c := Vector3i.ZERO; c[ax] = s; c[a1] = i; c[a2] = j + (G if a2 == 1 else 0)
				var id := _b(c.x, c.y, c.z)
				if id == 0 or not _voll(id): continue
				var q := c + dir; var nb := 0; var li := 15
				if q.x >= 0 and q.x < 32 and q.z >= 0 and q.z < 32 and q.y < 96: nb = _b(q.x, q.y, q.z); li = p.sky[(q.x * 32 + q.z) * 96 + q.y]
				elif q.y < 96: if c.y <= G: continue
				if nb == id or DB.opaque[nb] == 1 or (_voll(nb) and DB.kind[nb] != 3) or li < 9: continue
				m[i * n2 + j] = DB.tex[id * 6 + d] + 1; any = true
		if any: _rechtecke(m, n1, n2, ax, a1, a2, s)
	d += 1
	return d >= 6

func _rechtecke(m: PackedInt32Array, n1: int, n2: int, ax: int, a1: int, a2: int, s: int) -> void:
	var dir := DB.DIRS[d]; var off := G if a2 == 1 else 0
	for i in n1:
		var j := 0
		while j < n2:
			var t := m[i * n2 + j]
			if t == 0: j += 1; continue
			var h := 1
			while j + h < n2 and m[i * n2 + j + h] == t: h += 1
			var w := 1; var ok := true
			while i + w < n1 and ok:
				for k in h: if m[(i + w) * n2 + j + k] != t: ok = false; break
				if ok: w += 1
			for x in w: for k in h: m[(i + x) * n2 + j + k] = 0
			if w * h > 1 or s > G + 6 or ax == 1:
				var o := Vector3.ZERO; o[ax] = s + (1 if dir[ax] > 0 else 0); o[a1] = i; o[a2] = j + off
				var e1 := Vector3.ZERO; e1[a1] = w; var e2 := Vector3.ZERO; e2[a2] = h
				var q := [o, o + e2, o + e2 + e1, o + e1]
				if (q[1] - q[0]).cross(q[2] - q[0]).dot(Vector3(dir)) > 0: q.reverse()
				for x: Vector3 in q: v.append(x + Vector3((nr % 14 - 7) * 32, 0, (nr / 14 - 7) * 32)); n.append(Vector3(dir)); col.append(Color(1, 1, 0, (t - 1) / 255.0)); u.append(Vector2(nr, 0))
			j += h

static func netz(v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray, u: PackedVector2Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	Mesher._grow(v.size() / 4); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = Mesher._idx.slice(0, v.size() / 4 * 6)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
