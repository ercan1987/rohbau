extends Node3D
## Bilder der Stadt ohne Spiel: s=name:x,y,z:gier:neigung:tageszeit
var w := World.new(); var sky := SkyCycle.new(); var cam := Camera3D.new()
func _ready() -> void:
	add_child(w); add_child(sky); add_child(cam); cam.fov = 74; cam.far = 1200; cam.near = .1; get_tree().root.size = Vector2i(1280, 720); w.setup(); w.radius = 6; w.set_process(false)
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("s="): continue
		var p := a.substr(2).split(":"); var c := p[1].split_floats(","); cam.position = Vector3(c[0], c[1], c[2]); cam.rotation = Vector3(deg_to_rad(float(p[3])), deg_to_rad(float(p[2])), 0); sky.t = float(p[4]); sky.advance(.0001); sky.dome.position = cam.position
		RenderingServer.global_shader_parameter_set("g_far", 520.0); w.update_center(cam.position); var t := Time.get_ticks_msec(); var n := w.pending()
		while w.pending() > 0 or not w.dirty.is_empty(): w.work(200000)
		t = Time.get_ticks_msec() - t; w._fernbits()
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/s_%s.png" % p[0]); var ri := RenderingServer
		print(p[0], " Laden ms ", t, " für ", n, "  Aufrufe ", ri.get_rendering_info(ri.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", ri.get_rendering_info(ri.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
