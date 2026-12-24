extends Node3D
func snap(n: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/b_%s.png" % n)
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); var c := City.new(); add_child(c); print("Stadt ", Time.get_ticks_msec() - t0, " ms, Ecken ", c.k.v.size())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("1f5a50"); var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, -48, 0); s.light_color = Color("fff0d2"); s.light_energy = 1.0; s.shadow_normal_bias = 2.0; s.shadow_bias = .06; s.shadow_enabled = true; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = 80; s.shadow_blur = 1.6; add_child(s)
	var cam := Camera3D.new(); cam.fov = 24; cam.near = 1; cam.far = 160; add_child(cam)
	var looks := [{"coat": "e9a21f", "mask": "2a2f3f", "hat": "muetze", "hatc": "1c8c86", "scarf": "1c8c86", "glove": "2a2f3f", "nose": 1.2}, {"coat": "6b4a7a", "belt": "2a2a35", "hat": "kappe", "hatc": "5b3a63", "bart": "6b4030", "fat": 1.18}, {"coat": "3f77c4", "belt": "f4e6cb", "hat": "helm", "hatc": "f4e6cb", "bart": "2a2a2a"}, {"coat": "dc4a3a", "hat": "hut", "hatc": "f4e6cb", "skin": "a8694a", "nosec": "9a5038"}, {"coat": "9fd8bd", "hat": "dutt", "hair": "b8503c"}]
	for i in looks.size(): var f := Figure.make(looks[i]); f.position = Vector3(18.5 + i * 1.5, 0, 20); f.rotation.y = .4; f.face = .4; add_child(f)
	for p: Array in [["weit", Vector3(22, 0, 13), 62.0], ["bank", Vector3(22, 0, 15.5), 36.0], ["nah", Vector3(21.5, .7, 20), 12.0]]:
		var b := Basis(Vector3.UP, .35) * Basis(Vector3.RIGHT, -.87); cam.basis = b; cam.position = p[1] + b.z * p[2]; await snap(p[0])
	var bi := Basis(Vector3.UP, .4) * Basis(Vector3.RIGHT, -.25); cam.basis = bi; cam.position = Vector3(18.5, .95, 20) + bi.z * 5.6; await snap("icon")
	c.want_open = true; await get_tree().create_timer(1.6).timeout
	var b := Basis(Vector3.UP, .35) * Basis(Vector3.RIGHT, -.87); cam.position = Vector3(22, 0, 13) + b.z * 38; await snap("offen")
	print("Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); get_tree().quit()
