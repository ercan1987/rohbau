class_name Wetter
extends Node3D
## Regenschauer: lassen Pflanzen schneller wachsen, machen Straßen rutschig, und wer ein Dach hat, freut sich
var g: Spiel
var regen := 0.0
var soll := 0.0
var t := 100.0                    # Sekunden bis zum nächsten Wechsel
var bogen := 0.0
var dach := 0.0
var _netz := MeshInstance3D.new()
var _m := ShaderMaterial.new()
var _d := 0.0
func bau(spiel: Spiel) -> void:
	g = spiel; var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 420:
		var f := Color(r.randf(), r.randf(), r.randf(), r.randf()); var k := v.size()
		for e: Vector3 in [Vector3(-.012, 0, 0), Vector3(.012, 0, 0), Vector3(.012, .55, 0), Vector3(-.012, .55, 0)]: v.append(e); c.append(f)
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _m.shader = load("res://shaders/regen.gdshader"); _netz.mesh = m; _netz.material_override = _m; _netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _netz.custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400)); _netz.visible = false; add_child(_netz)
func schauer(an: bool) -> void:
	soll = 1.0 if an else 0.0; t = randf_range(45, 65) if an else randf_range(170, 280)
	if an:
		g.hud.sage("Es regnet! Jetzt wächst alles schneller")
		for x in g.leute: if x.position.distance_to(g.sp.position) < 25: x.sag((["Mein Dach hält dicht!", "Gemütlich hier drin!"] if x.hat_haus and unter(x.position) else ["Huch, nass!", "Schnell ins Trockene!", "Endlich duschen!"]).pick_random())
	elif g.nacht_soll == 0: bogen = 55; g.hud.sage("Schau mal, ein Regenbogen!")
func unter(p: Vector3) -> bool: return g.w.strahl(p + Vector3(0, 1.7, 0), Vector3.UP, 14.0) != null
func schritt(dt: float) -> void:
	if g.au.vorbei(5) and g.au.fest < 0 and g.besuch == "": t -= dt; if t < 0: schauer(soll == 0)
	regen = move_toward(regen, soll, dt * .25); bogen = maxf(0, bogen - dt); g.de.bogen.visible = g.bogen_fest or bogen > 0; g.de.regen = regen; Sfx.loop("regen", regen > .05 and g.stand != "titel", -17 - dach * 9)
	for f: Fahrzeug in g.wagen(): f.regen = regen
	_netz.visible = regen > .02 and g.stand != "titel"; if not _netz.visible: return
	_d -= dt; if _d < 0: _d = .25; dach = 1.0 if unter(g.sp.position) else 0.0
	_m.set_shader_parameter("menge", regen); _m.set_shader_parameter("nacht", g.nacht); _m.set_shader_parameter("dach", dach)
