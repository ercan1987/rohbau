extends Node
## Zählt Zeichenaufrufe nach Gruppen: `-- --test touch`
var g: Main
func calls() -> int:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); g.skip_intro = true
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	g.begin(); for i in 200: await get_tree().process_frame
	for p: Array in [[Vector3(17, 41.02, 9), PI], [Vector3(3.5, 41.05, 3.5), -PI * .25], [Vector3(35.5, 41.05, 35.5), PI * .25]]:
		g.player.body.pos = p[0]; g.player.yaw = p[1]; g.world.update_center(p[0])
		while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
		var a: int = await calls(); var o := "gesamt %d" % a
		for n: Array in [["Menschen", g.people], ["Autos", g.traffic], ["Oberfläche", g.view_rect], ["Marken", g.marks], ["Himmel", g.sky.dome], ["Figur", g.player.figure]]:
			n[1].visible = false; var b: int = await calls(); o += "  %s %d" % [n[0], a - b]; n[1].visible = true
		for s in 3:
			var hid := []
			for k: Vector3i in g.world.sections: if k.y == s and g.world.sections[k].mesh: hid.append(g.world.sections[k])
			g.world._cull_t = 99
			var vis := hid.filter(func(x: Node3D) -> bool: return x.visible)
			for x: Node3D in vis: x.visible = false
			var b: int = await calls(); o += "  Ebene%d %d" % [s, a - b]
			for x: Node3D in vis: x.visible = true
		print(o)
	get_tree().quit()
