extends Node
## Misst, was ein Bild an Rechenzeit kostet
func mess(n: String, f: Callable, k := 60) -> void:
	var t := Time.get_ticks_usec()
	for i in k: f.call()
	print("Info %-10s %.2f ms" % [n, (Time.get_ticks_usec() - t) / 1000.0 / k])
func _ready() -> void:
	get_window().size = Vector2i(1280, 720); var g: Spiel = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; await get_tree().process_frame; g.los()
	for i in 20: await get_tree().process_frame
	g.set_process(false); var d := 1 / 60.0
	mess("pistole", func() -> void: g._pistole(d)); mess("spieler", func() -> void: g.sp.schritt(d)); mess("deko", func() -> void: g.de.schritt(d, g.sp.position, 0)); mess("leute", func() -> void: for x in g.leute: x.schritt(d, g.w, g.sp.position))
	mess("licht", func() -> void: g._licht(d)); mess("tiefe", func() -> void: g._tiefe(40)); mess("funken", func() -> void: g._funken(d)); mess("texte", func() -> void: g.au.text()); mess("pruefe", func() -> void: g.au.pruefe())
	mess("tasten", func() -> void: Input.is_physical_key_pressed(KEY_W)); g.set_process(true)
	var t := Time.get_ticks_usec(); for i in 120: await get_tree().process_frame
	print("Info ganzes Bild %.2f ms" % ((Time.get_ticks_usec() - t) / 120000.0)); g.hud.visible = false; t = Time.get_ticks_usec(); for i in 120: await get_tree().process_frame
	print("Info ohne Anzeige %.2f ms" % ((Time.get_ticks_usec() - t) / 120000.0)); get_tree().quit()
