class_name Toon
extends RefCounted
## Baut Figuren, Autos und Waffen aus einfachen Körpern zu einem einzigen Netz.
## Teil: [Art, Mitte, Größe, Farbe, Drehung(Grad), Oberfläche(true leuchtet, .7 Lack, .85 Glas), Zusatz]
## Art: b Kasten, r runder Kasten (Zusatz: Radius), c Zylinder, e Ellipsoid, t Trapez (Zusatz: [oben x, oben z, Versatz z])
## ["g", Glied, Drehpunkt, [Teile]] bewegt sich im Shader
static var shader: Shader
static var _made: Dictionary = {}
static var _box: Dictionary = {}

## Form und Farbe getrennt: Die Form eines Wagens oder Gesichts wird einmal gerechnet, neue Farben kosten fast nichts.
## fein = false: gleiche Figur aus einfachen Kästen für die Ferne
static var _form: Dictionary = {}
static var _teil: Dictionary = {}
static func mesh(parts: Array, fein := true) -> ArrayMesh:
	var key := hash(parts) * 2 + int(fein)
	if _made.has(key): return _made[key]
	if _made.size() > 900: _made.clear()
	var l: Array = []; _flach(l, parts, 0, Vector3.ZERO, fein); var fk := []; fk.resize(l.size())
	for i in l.size(): var p: Array = l[i][0]; fk[i] = [p[0], p[1], p[2], p[4] if p.size() > 4 else 0, p[6] if p.size() > 6 else 0, l[i][1], l[i][2]]
	var f0 := fk.hash() * 2 + int(fein)
	if not _form.has(f0):
		if _form.size() > 400: _form.clear()
		_form[f0] = _bau(l, fein)
	var f: Array = _form[f0]; var c := PackedColorArray()
	for i in l.size():
		var p: Array = l[i][0]; var ob: Variant = p[5] if p.size() > 5 else false; var col := Color(p[3]); col.a = 1.0 if ob is bool and not ob else 0.0 if ob is bool else float(ob)
		var x := PackedColorArray(); x.resize(f[5][i]); x.fill(col); c.append_array(x)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f[0]; a[Mesh.ARRAY_NORMAL] = f[1]; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = f[2]; a[Mesh.ARRAY_TEX_UV2] = f[3]; a[Mesh.ARRAY_INDEX] = f[4]
	var m := ArrayMesh.new()
	if c.size(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_made[key] = m; return m

static func _flach(o: Array, parts: Array, id: int, pv: Vector3, fein: bool) -> void:
	for p: Array in parts:
		if p[0] == "g": _flach(o, p[3], p[1], p[2], fein)
		elif fein or maxf(p[2].x, maxf(p[2].y, p[2].z)) > .07: o.append([p, id, pv])
static func _bau(l: Array, fein: bool) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array(); var z := PackedInt32Array()
	for e: Array in l:
		var p: Array = e[0]; var ex: Variant = p[6] if p.size() > 6 else null; var k := [p[0], p[2], ex, fein]
		if not _teil.has(k): _teil[k] = _einzel(p[0], p[2], ex, fein)
		var f: Array = _teil[k]; var rot := Transform3D(Basis.from_euler((p[4] if p.size() > 4 else Vector3.ZERO) * PI / 180.0), Vector3.ZERO); var c: int = f[0].size(); var b := v.size()
		v.append_array(Transform3D(rot.basis, p[1]) * (f[0] as PackedVector3Array)); n.append_array(rot * (f[1] as PackedVector3Array)); z.append(c)
		var a := PackedVector2Array(); a.resize(c); a.fill(Vector2(e[1], e[2].x)); u.append_array(a); a.fill(Vector2(e[2].y, e[2].z)); w.append_array(a)
		for i: int in f[2]: ix.append(b + i)
	return [v, n, u, w, ix, z]
static func _einzel(t: String, s: Vector3, ex: Variant, fein: bool) -> Array:
	match t:
		"t": return _kasten(s, Vector2(ex[0], ex[1]), ex[2])
		"k": return _kant(s, ex[0], Vector2(ex[1], ex[2])) if fein else _kasten(s, Vector2(ex[1], ex[2]), 0)
		"r": return _rund(s, ex if ex != null else minf(minf(s.x, s.y), s.z) * .3) if fein else _kasten(s, Vector2.ONE, 0)
		"e":
			var m := SphereMesh.new(); m.radius = .5; m.height = 1; m.radial_segments = 12; m.rings = 6; var a := m.get_mesh_arrays(); var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]
			for i in v.size(): v[i] *= s; n[i] = (n[i] / s).normalized()
			return [v, n, a[Mesh.ARRAY_INDEX]]
		"c":
			var c := CylinderMesh.new(); c.top_radius = s.x * .5; c.bottom_radius = s.z * .5; c.height = s.y; c.radial_segments = 14; c.rings = 1; var a := c.get_mesh_arrays(); return [a[0], a[1], a[Mesh.ARRAY_INDEX]]
	return _kasten(s, Vector2.ONE, 0)

static func _kasten(s: Vector3, top: Vector2, dz: float) -> Array:
	var h := s * .5; var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var q := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * h.x * (top.x if y > 0 else 1.0), y * h.y, z * h.z * (top.y if y > 0 else 1.0) + (dz if y > 0 else 0.0))
	for f: Array in [[Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)], [Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(-1, -1, 1), Vector3(-1, -1, -1)], [Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)], [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)], [Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, -1, 1), Vector3(-1, -1, 1)], [Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, -1), Vector3(1, -1, -1)]]:
		var e := v.size(); var p := f.map(func(c: Vector3) -> Vector3: return q.call(c.x, c.y, c.z)); var nn := ((p[2] - p[0]) as Vector3).cross(p[1] - p[0]).normalized()
		for c: Vector3 in p: v.append(c); n.append(nn)
		ix.append_array(PackedInt32Array([e, e + 1, e + 2, e, e + 2, e + 3]))
	return [v, n, ix]

## Kasten mit gefasten Kanten, oben auf Wunsch breiter oder schmaler
static func _kant(s: Vector3, r: float, top: Vector2) -> Array:
	var k := [s, r, top]
	if _box.has(k): return _box[k]
	var h := s * .5; r = minf(r, minf(h.x, minf(h.y, h.z)) * .9); var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	# Je Ecke drei Punkte: e.x, e.y, e.z Vorzeichen, a = Achse, auf deren Fläche der Punkt liegt
	var pt := func(e: Vector3, a: int) -> Vector3:
		var p := Vector3.ZERO
		for j in 3: p[j] = e[j] * (h[j] if j == a else h[j] - r)
		var f := (p.y / h.y + 1.0) * .5; p.x *= lerpf(1.0, top.x, f); p.z *= lerpf(1.0, top.y, f); return p
	var fl := func(l: Array) -> void:
		var q := ((l[2] - l[0]) as Vector3).cross(l[1] - l[0]).normalized(); var m := Vector3.ZERO
		for p: Vector3 in l: m += p
		if q.dot(m) < 0: l.reverse(); q = -q
		var b := v.size()
		for p: Vector3 in l: v.append(p); n.append(q)
		ix.append_array(PackedInt32Array([b, b + 1, b + 2]))
		if l.size() == 4: ix.append_array(PackedInt32Array([b, b + 2, b + 3]))
	for a in 3:
		var u := (a + 1) % 3; var w := (a + 2) % 3
		for s1: float in [-1.0, 1.0]:
			var l: Array = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: var e := Vector3.ZERO; e[a] = s1; e[u] = c.x; e[w] = c.y; l.append(pt.call(e, a))
			fl.call(l)
			# Fasen entlang der Achse a, zwischen den Flächen u und w
			for s2: float in [-1.0, 1.0]: var e0 := Vector3.ZERO; e0[a] = -1; e0[u] = s1; e0[w] = s2; var e1 := e0; e1[a] = 1; fl.call([pt.call(e0, u), pt.call(e1, u), pt.call(e1, w), pt.call(e0, w)])
	for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]: for zz: float in [-1.0, 1.0]: var e := Vector3(x, y, zz); fl.call([pt.call(e, 0), pt.call(e, 1), pt.call(e, 2)])
	_box[k] = [v, n, ix]; return _box[k]

static func _rund(s: Vector3, r: float) -> Array:
	var k := [s, r]
	if _box.has(k): return _box[k]
	var b := BoxMesh.new(); b.size = Vector3.ONE * 2; b.subdivide_width = 3; b.subdivide_height = 3; b.subdivide_depth = 3; var a := b.get_mesh_arrays(); var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]
	r = minf(r, minf(minf(s.x, s.y), s.z) * .5); var h := s * .5; var inn := h - Vector3.ONE * r
	for i in v.size():
		# Unterteilungen an die Rundung schieben: außen Ecke, dann Beginn der Rundung
		var p := Vector3.ZERO
		for j in 3: var t: float = v[i][j]; p[j] = signf(t) * (h[j] if absf(t) > .9 else inn[j] + r * .55 if absf(t) > .4 else 0.0)
		var c := p.clamp(-inn, inn); var d := p - c
		if d.length() > .0001: n[i] = d.normalized(); v[i] = c + n[i] * r
		else: v[i] = p
	_box[k] = [v, n, a[Mesh.ARRAY_INDEX]]; return _box[k]

static func mat() -> ShaderMaterial:
	if not shader: shader = load("res://shaders/toon.gdshader")
	var m := ShaderMaterial.new(); m.shader = shader; return m

static func node(parts: Array, m: ShaderMaterial, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh(parts); n.material_override = m; n.position = at; parent.add_child(n); return n

static var _blocks: Dictionary = {}
static func block_mesh(id: int) -> ArrayMesh:
	if _blocks.has(id): return _blocks[id]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var em := 1.0 if DB.opaque[id] or DB.kind[id] in [4, 7] else 0.0
	if DB.kind[id] in [DB.K_CROSS, DB.K_BLATT]: _quad(st, Vector3(-.5, .5, 0), Vector3(.5, .5, 0), Vector3(.5, -.5, 0), Vector3(-.5, -.5, 0), Vector3(0, 0, 1), Color(0, 0, 0, DB.tex[id * 6] / 255.0))
	else:
		var f := [[Vector3(1,1,1),Vector3(1,1,-1),Vector3(1,-1,-1),Vector3(1,-1,1)],[Vector3(-1,1,-1),Vector3(-1,1,1),Vector3(-1,-1,1),Vector3(-1,-1,-1)],[Vector3(-1,1,-1),Vector3(1,1,-1),Vector3(1,1,1),Vector3(-1,1,1)],[Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,-1,-1),Vector3(-1,-1,-1)],[Vector3(-1,1,1),Vector3(1,1,1),Vector3(1,-1,1),Vector3(-1,-1,1)],[Vector3(1,1,-1),Vector3(-1,1,-1),Vector3(-1,-1,-1),Vector3(1,-1,-1)]]
		var bx: Vector3 = Vector3.ONE * .5
		if DB.blocks[id].boxes.size(): var q: Array = DB.blocks[id].boxes[0]; bx = Vector3(q[3] - q[0], q[4] - q[1], q[5] - q[2]) / 32.0
		for d in 6: _quad(st, f[d][0] * bx, f[d][1] * bx, f[d][2] * bx, f[d][3] * bx, DB.DIRS[d], Color(em, 0, 0, DB.tex[id * 6 + d] / 255.0))
	_blocks[id] = st.commit(); return _blocks[id]

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	var v := [a, b, c, a, c, d]; var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in 6: st.set_color(col); st.set_normal(n); st.set_uv(uv[i]); st.add_vertex(v[i])
static func held_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/held.gdshader"); m.set_shader_parameter("tex", DB.tex_array); return m

## Waffen und Werkzeuge: Lauf zeigt nach -z, Griff im Ursprung
static func tool_parts(k: String) -> Array:
	var S := "4a525d"; var D := "1f2329"; var L := "8f99a5"; var H := "9a6236"
	match k:
		"pistole": return [["r", Vector3(0, .05, -.1), Vector3(.05, .08, .3), S, Vector3.ZERO, .7, .015], ["b", Vector3(0, .02, -.08), Vector3(.045, .04, .24), D], ["r", Vector3(0, -.06, .02), Vector3(.05, .17, .08), D, Vector3(-14, 0, 0), false, .015]]
		"mp": return [["r", Vector3(0, .04, -.14), Vector3(.06, .11, .4), S, Vector3.ZERO, .7, .015], ["c", Vector3(0, .05, -.4), Vector3(.03, .14, .03), D, Vector3(90, 0, 0)], ["b", Vector3(0, -.12, -.16), Vector3(.04, .24, .07), D], ["r", Vector3(0, -.06, .03), Vector3(.05, .16, .07), D, Vector3(-14, 0, 0), false, .015], ["b", Vector3(0, .05, .14), Vector3(.03, .04, .18), D]]
		"schrotflinte": return [["c", Vector3(0, .06, -.42), Vector3(.045, .6, .045), S, Vector3(90, 0, 0), .7], ["c", Vector3(0, .015, -.36), Vector3(.04, .45, .04), D, Vector3(90, 0, 0)], ["r", Vector3(0, .015, -.36), Vector3(.075, .07, .2), H, Vector3.ZERO, false, .02], ["r", Vector3(0, .04, -.06), Vector3(.06, .11, .22), D, Vector3.ZERO, false, .015], ["r", Vector3(0, -.03, .2), Vector3(.055, .12, .34), H, Vector3(-12, 0, 0), false, .02]]
		"sturmgewehr": return [["r", Vector3(0, .05, -.14), Vector3(.06, .1, .42), S, Vector3.ZERO, .7, .015], ["c", Vector3(0, .055, -.52), Vector3(.03, .38, .03), D, Vector3(90, 0, 0)], ["b", Vector3(0, .13, -.14), Vector3(.03, .05, .2), D], ["b", Vector3(0, -.1, -.2), Vector3(.045, .24, .09), D, Vector3(16, 0, 0)], ["r", Vector3(0, -.06, .03), Vector3(.05, .16, .07), D, Vector3(-14, 0, 0), false, .015], ["r", Vector3(0, .02, .2), Vector3(.05, .13, .26), D, Vector3.ZERO, false, .015]]
		"scharfschuetze": return [["r", Vector3(0, .04, -.1), Vector3(.055, .09, .5), D, Vector3.ZERO, false, .015], ["c", Vector3(0, .05, -.68), Vector3(.03, .74, .03), S, Vector3(90, 0, 0)], ["c", Vector3(0, .15, -.1), Vector3(.07, .3, .06), D, Vector3(90, 0, 0)], ["c", Vector3(0, .15, -.255), Vector3(.06, .01, .06), "12c8ff", Vector3(90, 0, 0), true], ["r", Vector3(0, -.02, .28), Vector3(.05, .14, .36), H, Vector3(-8, 0, 0), false, .02]]
		"raketenwerfer": return [["c", Vector3(0, .12, -.1), Vector3(.17, 1.05, .17), "5d6b3a", Vector3(90, 0, 0)], ["c", Vector3(0, .12, -.64), Vector3(.21, .1, .17), D, Vector3(-90, 0, 0)], ["e", Vector3(0, .12, -.66), Vector3(.13, .13, .26), "e8552d"], ["r", Vector3(0, -.05, 0), Vector3(.05, .18, .08), D, Vector3.ZERO, false, .015], ["b", Vector3(.1, .2, -.2), Vector3(.05, .09, .14), D]]
		"schlaeger": return [["c", Vector3(0, 0, -.34), Vector3(.1, .62, .045), H, Vector3(-90, 0, 0)], ["c", Vector3(0, 0, 0), Vector3(.05, .2, .05), D, Vector3(90, 0, 0)]]
		"vorschlag": return [["c", Vector3(0, 0, -.25), Vector3(.05, .85, .05), H, Vector3(90, 0, 0)], ["r", Vector3(0, 0, -.66), Vector3(.17, .36, .17), S, Vector3.ZERO, .7, .03]]
		"bohrhammer": return [["r", Vector3(0, .05, -.05), Vector3(.17, .19, .4), "ffc533", Vector3.ZERO, .7, .04], ["r", Vector3(0, -.09, .08), Vector3(.06, .2, .09), D, Vector3.ZERO, false, .02], ["c", Vector3(0, .05, -.42), Vector3(.03, .42, .07), L, Vector3(-90, 0, 0)], ["b", Vector3(0, .05, .17), Vector3(.3, .05, .05), D]]
		"granate": return [["e", Vector3(0, 0, -.05), Vector3(.13, .16, .13), "4f6338"], ["b", Vector3(0, .09, -.05), Vector3(.05, .04, .05), S]]
		"spraydose": return [["c", Vector3(0, .02, -.04), Vector3(.1, .2, .1), "ff2f92", Vector3.ZERO, .7], ["c", Vector3(0, .15, -.04), Vector3(.05, .06, .08), L]]
	return []
