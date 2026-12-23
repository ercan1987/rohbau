extends Node
## Bilder aus festen Blickwinkeln: name:x,y,z:gier:neigung:tageszeit
var g: Main
func _ready() -> void:
	g = load("res://scenes/main.tscn").instantiate(); add_child(g)
	get_tree().root.size = Vector2i(1280, 720)
	var t0 := Time.get_ticks_msec()
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	print("Welt fertig in ms: ", Time.get_ticks_msec() - t0, " Abschnitte ", g.world.sections.size())
	await snap("menu")
	if "find" in OS.get_cmdline_user_args():
		for x in range(-9, 10):
			for z in range(-9, 10):
				var k := Vector2i(x, z)
				if g.world.gen.highway(k) and g.world.gen.highway(k + Vector2i(1, 0)): print("Autobahn ", k)
				if posmod(z, 3) == 0 and g.world.gen.h2(x, z, 31) < .55: print("Halt ", k, " Bunker ", g.world.gen.h2(x, z, 32) < .4)
	g.begin()
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("s="): continue
		var p := a.substr(2).split(":"); var c := p[1].split_floats(",")
		g.player.active = false; g.player.body.pos = Vector3(c[0], c[1], c[2]); g.player.yaw = deg_to_rad(float(p[2])); g.player.pitch = deg_to_rad(float(p[3])); g.sky.t = float(p[4]); g.sky.advance(0.0001)
		g.world.update_center(g.player.pos())
		while g.world.pending() > 0 or not g.world.dirty.is_empty(): g.world.work(200000); await get_tree().process_frame
		await snap(p[0])
	get_tree().quit()
func snap(n: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/s_%s.png" % n)
