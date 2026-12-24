class_name Kit
extends RefCounted
## Baukasten: runde Formen aus Code, alle in einem Netz gesammelt. Farbe.a = Glanz
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
var tf := Transform3D.IDENTITY

static func col(h: String, gloss := .35) -> Color: var k := Color(h); k.a = gloss; return k

func _add(p: Vector3, no: Vector3, k: Color) -> void: v.append(tf * p); n.append((tf.basis * no).normalized()); c.append(k)

## Quader mit runden Kanten. taper verjüngt nach oben (Dächer, Pfosten)
func box(at: Vector3, size: Vector3, k: Color, r := .07, seg := 1, rot := Basis.IDENTITY, taper := Vector2.ONE) -> Kit:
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
func lathe(at: Vector3, prof: Array, k: Color, seg := 14, rot := Basis.IDENTITY) -> Kit:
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

func cyl(at: Vector3, r: float, h: float, k: Color, seg := 14, rot := Basis.IDENTITY, e := .06) -> Kit:
	e = minf(e, minf(r * .5, h * .4))
	return lathe(at, [[0.0, 0.0], [r - e, 0.0], [r - e * .3, e * .3], [r, e], [r, h - e], [r - e * .3, h - e * .3], [r - e, h], [0.0, h]], k, seg, rot)

func ball(at: Vector3, r: Vector3, k: Color, seg := 12, rot := Basis.IDENTITY) -> Kit:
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

static var mat: ShaderMaterial
static func material() -> ShaderMaterial:
	if not mat: mat = ShaderMaterial.new(); mat.shader = load("res://shaders/toy.gdshader")
	return mat

func node(shadow := true) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = mesh(); o.material_override = material()
	if not shadow: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o
