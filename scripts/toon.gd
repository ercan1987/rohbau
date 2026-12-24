class_name Toon
extends RefCounted
## Baut Figuren und Werkzeuge aus Quadern und Zylindern mit Farbe je Ecke.
## Teil: ["b"|"c", Mitte, Größe, Farbe, Drehung(Grad), leuchtet]
static var shader: Shader

static var swap: Dictionary = {}      # Farbe -> Ersatz, für Polizeimaschinen
static var _made: Dictionary = {}
static func mesh(parts: Array) -> ArrayMesh:
	var key := hash([parts, swap])
	if _made.has(key): return _made[key]
	if _made.size() > 500: _made.clear()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in parts:
		var m: PrimitiveMesh
		var s: Vector3 = p[2]
		if p[0] == "b": m = BoxMesh.new(); m.size = s
		else:
			var c := CylinderMesh.new(); c.top_radius = s.x * .5; c.bottom_radius = s.z * .5; c.height = s.y; c.radial_segments = 14; c.rings = 1; m = c
		var a := m.get_mesh_arrays()
		var rot := Basis.from_euler((p[4] if p.size() > 4 else Vector3.ZERO) * PI / 180.0)
		var col := Color(swap.get(p[3], p[3])); col.a = 0.0 if p.size() > 5 and p[5] else 1.0
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(col); st.set_normal(rot * a[Mesh.ARRAY_NORMAL][i]); st.add_vertex(rot * a[Mesh.ARRAY_VERTEX][i] + p[1])
	st.index(); _made[key] = st.commit()
	return _made[key]

static func mat() -> ShaderMaterial:
	if not shader: shader = load("res://shaders/toon.gdshader")
	var m := ShaderMaterial.new(); m.shader = shader
	return m

static func node(parts: Array, m: ShaderMaterial, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh(parts); n.material_override = m; n.position = at
	parent.add_child(n)
	return n

static var _blocks: Dictionary = {}
static func block_mesh(id: int) -> ArrayMesh:
	if _blocks.has(id): return _blocks[id]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cross: bool = DB.kind[id] == DB.K_CROSS or DB.blocks[id].key in ["richtkranz"]
	var em := 1.0 if DB.opaque[id] else 0.0
	if cross:
		_quad(st, Vector3(-.5, .5, 0), Vector3(.5, .5, 0), Vector3(.5, -.5, 0), Vector3(-.5, -.5, 0), Vector3(0, 0, 1), Color(0, 0, 0, DB.tex[id * 6] / 255.0))
	else:
		var lo := Vector3(-.5, -.5, -.5); var hi := Vector3(.5, .5, .5)
		if DB.kind[id] == DB.K_KABEL: lo.y = -.15; hi.y = .15; lo.z = -.15; hi.z = .15
		elif id == 35: lo.y = 0; lo.z = -.08; hi.z = .08
		var x0 := lo.x; var y0 := lo.y; var z0 := lo.z; var x1 := hi.x; var y1 := hi.y; var z1 := hi.z
		var f := [[Vector3(x1,y1,z1),Vector3(x1,y1,z0),Vector3(x1,y0,z0),Vector3(x1,y0,z1)],[Vector3(x0,y1,z0),Vector3(x0,y1,z1),Vector3(x0,y0,z1),Vector3(x0,y0,z0)],[Vector3(x0,y1,z0),Vector3(x1,y1,z0),Vector3(x1,y1,z1),Vector3(x0,y1,z1)],[Vector3(x0,y0,z1),Vector3(x1,y0,z1),Vector3(x1,y0,z0),Vector3(x0,y0,z0)],[Vector3(x0,y1,z1),Vector3(x1,y1,z1),Vector3(x1,y0,z1),Vector3(x0,y0,z1)],[Vector3(x1,y1,z0),Vector3(x0,y1,z0),Vector3(x0,y0,z0),Vector3(x1,y0,z0)]]
		for d in 6: _quad(st, f[d][0], f[d][1], f[d][2], f[d][3], DB.DIRS[d], Color(em, 0, 0, DB.tex[id * 6 + d] / 255.0))
	_blocks[id] = st.commit()
	return _blocks[id]

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	var v := [a, b, c, a, c, d]; var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in 6: st.set_color(col); st.set_normal(n); st.set_uv(uv[i]); st.add_vertex(v[i])

static func held_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/held.gdshader"); m.set_shader_parameter("tex", DB.tex_array)
	return m

static func tool_parts(key: String) -> Array:
	match key:
		"hammer": return [["c", Vector3(0, -.1, 0), Vector3(.05, .62, .06), "d39a55"], ["b", Vector3(0, .22, 0), Vector3(.13, .13, .36), "3b424c"], ["b", Vector3(0, .22, .19), Vector3(.16, .16, .05), "8c99a5"]]
		"schrauber": return [["b", Vector3(0, .1, -.02), Vector3(.13, .14, .34), "1f6f8c"], ["c", Vector3(0, .1, -.24), Vector3(.05, .1, .1), "3b424c", Vector3(90, 0, 0)], ["c", Vector3(0, .1, -.34), Vector3(.02, .14, .02), "c9d3d8", Vector3(90, 0, 0)], ["b", Vector3(0, -.1, .08), Vector3(.1, .3, .12), "2a87a8"], ["b", Vector3(0, -.27, .06), Vector3(.13, .09, .2), "2f343c"], ["b", Vector3(0, .0, .0), Vector3(.04, .06, .04), "ef7f2d"]]
		"presslufthammer": return [["b", Vector3(0, .16, 0), Vector3(.2, .42, .2), "f2b01e"], ["b", Vector3(0, .38, 0), Vector3(.52, .07, .07), "2f343c"], ["b", Vector3(0, -.09, 0), Vector3(.13, .1, .13), "2f343c"], ["c", Vector3(0, -.32, 0), Vector3(.07, .42, .03), "8c99a5"], ["b", Vector3(0, .16, .101), Vector3(.12, .2, .02), "8a5d05"]]
		"scanner": return [["b", Vector3(0, 0, 0), Vector3(.24, .4, .05), "2f343c"], ["b", Vector3(0, .05, .027), Vector3(.19, .23, .01), "7fd8f0", Vector3.ZERO, true], ["b", Vector3(0, -.13, .03), Vector3(.05, .05, .02), "ef7f2d"]]
	return []
