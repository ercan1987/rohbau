class_name Bau
extends RefCounted
## Formen aus Code. Farbe.a sagt dem Shader, was es ist: 1 außen, .75 Schnittkante, .5 innen, .25 Lampe
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
var tf := Transform3D.IDENTITY

const SCHNITT := Color(.95, .33, .22, .75)
const TINTE := Color("1e2340")
static func innen(h: String) -> Color: var k := Color(h); k.a = .5; return k
static func lampe(h: String) -> Color: var k := Color(h); k.a = .25; return k

func _add(p: Vector3, no: Vector3, k: Color) -> void: v.append(tf * p); n.append((tf.basis * no).normalized()); c.append(k)

## Quader mit runden Kanten. taper verjüngt nach oben (Dächer, Pfosten)
func box(at: Vector3, size: Vector3, k: Color, r := .07, seg := 1, rot := Basis.IDENTITY, taper := Vector2.ONE) -> Bau:
	var h := size * .5; r = minf(r, minf(h.x, minf(h.y, h.z)) * .98); var inn := h - Vector3.ONE * r
	var st := PackedFloat32Array()
	for i in seg + 1: st.append(-1.0 + float(i) / (seg + 1))
	var m := st.size() * 2
	for f in 6:
		var ax := f / 2; var sg := 1.0 if f % 2 == 0 else -1.0; var u := (ax + 1) % 3; var w := (ax + 2) % 3; var b := v.size()
		for i in m:
			for j in m:
				var p := Vector3.ZERO; p[ax] = h[ax] * sg
				# In den Ecken fein, dazwischen eine einzige Fläche
				p[u] = -inn[u] - r * (1.0 - float(i) / seg) if i <= seg else inn[u] + r * float(i - seg - 1) / seg
				p[w] = -inn[w] - r * (1.0 - float(j) / seg) if j <= seg else inn[w] + r * float(j - seg - 1) / seg
				var q := p.clamp(-inn, inn); var d := (p - q).normalized(); var o := q + d * r
				var t := (o.y + h.y) / size.y
				if taper != Vector2.ONE:
					d.y += absf(d.x) * (1 - taper.x) * h.x / size.y + absf(d.z) * (1 - taper.y) * h.z / size.y
					o.x *= lerpf(1, taper.x, t); o.z *= lerpf(1, taper.y, t); d = d.normalized()
				_add(at + rot * o, rot * d, k)
		for i in m - 1:
			for j in m - 1:
				var a := b + i * m + j
				if sg > 0: ix.append_array([a, a + 1, a + m, a + 1, a + m + 1, a + m])
				else: ix.append_array([a, a + m, a + 1, a + 1, a + m, a + m + 1])
	return self

## Drehkörper: Profil aus [Radius, Höhe], von unten nach oben
func lathe(at: Vector3, prof: Array, k: Color, seg := 14, rot := Basis.IDENTITY) -> Bau:
	var b := v.size(); var m := prof.size()
	for j in m:
		var a: Array = prof[maxi(0, j - 1)]; var z: Array = prof[mini(m - 1, j + 1)]; var dn := Vector2(z[1] - a[1], a[0] - z[0]).normalized()
		for i in seg + 1:
			var w := TAU * i / seg; var d := Vector3(cos(w), 0, sin(w))
			_add(at + rot * (d * prof[j][0] + Vector3(0, prof[j][1], 0)), rot * (d * dn.x + Vector3(0, dn.y, 0)), k)
	for j in m - 1:
		for i in seg:
			var a := b + j * (seg + 1) + i
			ix.append_array([a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1])
	return self

func cyl(at: Vector3, r: float, h: float, k: Color, seg := 14, rot := Basis.IDENTITY, e := .06) -> Bau:
	e = minf(e, minf(r * .5, h * .4))
	return lathe(at, [[0.0, 0.0], [r - e, 0.0], [r - e * .3, e * .3], [r, e], [r, h - e], [r - e * .3, h - e * .3], [r - e, h], [0.0, h]], k, seg, rot)

func ball(at: Vector3, r: Vector3, k: Color, seg := 12, rot := Basis.IDENTITY) -> Bau:
	var b := v.size(); var rows := maxi(4, seg / 2 + 1)
	for j in rows + 1:
		var t := PI * j / rows - PI * .5
		for i in seg + 1:
			var w := TAU * i / seg; var d := Vector3(cos(w) * cos(t), sin(t), sin(w) * cos(t))
			_add(at + rot * (d * r), rot * (d / r), k)
	for j in rows:
		for i in seg:
			var a := b + j * (seg + 1) + i
			ix.append_array([a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1])
	return self

func mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m


static func kreis(rx: float, ry: float, m: int, von := 0.0, bis := TAU) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in m: var w := lerpf(von, bis, float(i) / (m if bis - von >= TAU - .01 else m - 1)); o.append(Vector2(cos(w) * rx, sin(w) * ry))
	return o

## Umriss um d nach innen versetzen (gleiche Punktzahl, Umriss gegen den Uhrzeigersinn)
static func ein(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var m := p.size()
	for i in m:
		var a := (p[i] - p[(i - 1 + m) % m]).normalized(); var b := (p[(i + 1) % m] - p[i]).normalized()
		var na := Vector2(-a.y, a.x); var nb := Vector2(-b.y, b.x); var q := (na + nb).normalized()
		o.append(p[i] + q * d / maxf(.35, q.dot(na)))
	return o

func platte(p: PackedVector2Array, z: float, k: Color, vorn := true) -> Bau:
	var b := v.size(); var t := Geometry2D.triangulate_polygon(p)
	for q in p: _add(Vector3(q.x, q.y, z), Vector3(0, 0, 1 if vorn else -1), k)
	for i in range(0, t.size(), 3):
		var u := p[t[i]]; var w := p[t[i + 1]]; var x := p[t[i + 2]]; var cw := (w - u).cross(x - u) < 0
		if cw == vorn: ix.append_array([b + t[i], b + t[i + 1], b + t[i + 2]])
		else: ix.append_array([b + t[i], b + t[i + 2], b + t[i + 1]])
	return self

## Band entlang des Umrisses von z0 bis z1. aussen: Normale nach außen. boden: eigene Farbe für waagerechte Unterkanten
func band(p: PackedVector2Array, z0: float, z1: float, k: Color, aussen := true, boden := Color(0, 0, 0, 0)) -> Bau:
	var m := p.size()
	for i in m:
		var a := p[i]; var e := p[(i + 1) % m]; var d := (e - a).normalized(); var no := Vector2(d.y, -d.x)
		var vor := (a - p[(i - 1 + m) % m]).normalized(); var nach := (p[(i + 2) % m] - e).normalized()
		var na := no; var ne := no
		if vor.dot(d) > .8: na = (no + Vector2(vor.y, -vor.x)).normalized()
		if nach.dot(d) > .8: ne = (no + Vector2(nach.y, -nach.x)).normalized()
		var f := k; if boden.a > 0 and no.y < -.8: f = boden
		var s := 1.0 if aussen else -1.0; var b := v.size()
		_add(Vector3(a.x, a.y, z0), Vector3(na.x, na.y, 0) * s, f); _add(Vector3(e.x, e.y, z0), Vector3(ne.x, ne.y, 0) * s, f)
		_add(Vector3(e.x, e.y, z1), Vector3(ne.x, ne.y, 0) * s, f); _add(Vector3(a.x, a.y, z1), Vector3(na.x, na.y, 0) * s, f)
		if aussen: ix.append_array([b, b + 2, b + 1, b, b + 3, b + 2])
		else: ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return self

func ring(p: PackedVector2Array, q: PackedVector2Array, z: float, k: Color) -> Bau:
	var m := p.size(); var b := v.size()
	for i in m: _add(Vector3(p[i].x, p[i].y, z), Vector3.BACK, k); _add(Vector3(q[i].x, q[i].y, z), Vector3.BACK, k)
	for i in m: var a := b + i * 2; var e := b + (i + 1) % m * 2; ix.append_array([a, a + 1, e, e, a + 1, e + 1])
	return self

const TIEFE := 2.0
## Aufgeschnittener Raum: Hülle, Tapete, Sockel, Boden, rote Schnittkante, Tintenrand
func raum(p: PackedVector2Array, hülle: String, tapete: String, sockel: String, boden: String, w := .17) -> PackedVector2Array:
	var q := ein(p, w); var h := Color(hülle)
	band(p, -TIEFE, TIEFE, h); platte(p, -TIEFE, h, false)
	band(q, -TIEFE + w, TIEFE, innen(tapete).darkened(.06), false, innen(boden)); platte(q, -TIEFE + w, innen(tapete))
	var y := INF; for e in q: y = minf(y, e.y)
	var s := Geometry2D.intersect_polygons(q, PackedVector2Array([Vector2(-20, y - 1), Vector2(20, y - 1), Vector2(20, y + .85), Vector2(-20, y + .85)]))
	for e in s: platte(e, -TIEFE + w + .02, innen(sockel))
	ring(p, q, TIEFE, SCHNITT); ring(ein(p, -.075), p, TIEFE - .02, TINTE)
	return q

func fenster(x: float, y: float, b := .9, h := 1.0, k := "bfe3ee") -> Bau:
	box(Vector3(x, y, -TIEFE + .2), Vector3(b + .16, h + .16, .1), innen("f7f2e6"), .03); return box(Vector3(x, y, -TIEFE + .25), Vector3(b, h, .06), lampe(k), .02)
