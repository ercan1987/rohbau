extends Node
## Misst Grafiklast an festen Punkten: Zeichenaufrufe und Dreiecke
func _ready() -> void:
	get_window().size = Vector2i(640, 360); var g: Spiel = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; await get_tree().process_frame; g.los()
	for e: Array in [["Start", null, 0.0], ["Berg", Vector3(-6, 0, -6), 2.4], ["Pilzinsel", Vector3(24, 0, 14), 3.4]]:
		if e[1]: g.sp.position = Vector3(e[1].x, g.w.boden(e[1].x, e[1].z), e[1].z); g.sp.dreh = e[2]
		for i in 8: await get_tree().process_frame
		print("Info %s: Aufrufe %d, Dreiecke %d, Bildaufbau %.1f ms" % [e[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())])
		g.hud.visible = false; for i in 4: await get_tree().process_frame
		print("Info   ohne Anzeige: %d / %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		for h in g.de.halme: h.visible = false
		for i in 4: await get_tree().process_frame
		print("Info   ohne Gras: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); g.de.visible = false; for i in 4: await get_tree().process_frame
		print("Info   ohne Pflanzen und Figuren am Boden: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); g.hud.visible = true; g.de.visible = true
		for h in g.de.halme: h.visible = true
	get_tree().quit()
