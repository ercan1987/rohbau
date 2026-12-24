extends Node
## Spielt mit echten Eingaben: Finger (--touch) oder Maus
var g: Spiel
var fehler := 0
func soll(n: String, ok: bool) -> void:
	print(("OK " if ok else "FEHLER ") + n)
	if not ok: fehler += 1
func warte(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func finger(p: Vector2, an: bool) -> void: var e := InputEventScreenTouch.new(); e.position = p; e.pressed = an; get_viewport().push_input(e, true)
func maus(p: Vector2, an: bool, k := MOUSE_BUTTON_LEFT) -> void: var e := InputEventMouseButton.new(); e.position = p; e.pressed = an; e.button_index = k; get_viewport().push_input(e, true)
func tipp(p: Vector2) -> void:
	if g.hand(): finger(p, true); await warte(.05); finger(p, false)
	else: maus(p, true); await warte(.05); maus(p, false)
	await warte(.1)
func zieh(von: Vector2, d: Vector2) -> void:
	if g.hand(): finger(von, true)
	for i in 20:
		await get_tree().physics_frame
		if g.hand(): var e := InputEventScreenDrag.new(); e.position = von + d * (i + 1) / 20.0; e.relative = d / 20.0; get_viewport().push_input(e, true)
		else: var e := InputEventMouseMotion.new(); e.position = von + d * (i + 1) / 20.0; e.relative = d / 20.0; get_viewport().push_input(e, true)
	if g.hand(): finger(von + d, false)
func knopf(n: String) -> void: await tipp(g.hud._kn[n].get_center())
func _ready() -> void:
	Engine.max_physics_steps_per_frame = 60
	for x in OS.get_cmdline_user_args(): if x.split("x").size() == 2 and x.split("x")[0].is_valid_int(): get_window().size = Vector2i(int(x.split("x")[0]), int(x.split("x")[1]))
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await warte(.5)
	await tipp(g.hud.size / 2); soll("Titel startet", g.stand == "wahl"); await warte(1)
	await knopf("k0"); soll("Karte hängt am Haken", g.stand == "haken" and g.last.id == "ubahn"); await warte(2)
	var c := g.hud.size * Vector2(.5, .45)
	if g.hand():
		var z := g.zeig; await zieh(c, Vector2(-60, 30)); soll("Finger bewegt die Last (%.1f/%.1f)" % [g.zeig.x - z.x, g.zeig.y - z.y], g.zeig.x < z.x - .8 and g.zeig.y < z.y - .3)
		await knopf("rechts"); soll("Drehknopf dreht", absf(g.soll + PI / 12) < .01); await knopf("links"); g.zeig = Vector2(0, 1.3); await warte(3); await knopf("los")
	else:
		await zieh(c, Vector2(40, 10)); var q := g.auf_ebene(c + Vector2(40, 10)); soll("Last folgt der Maus", g.zeig.distance_to(q) < .8)
		maus(c, true, MOUSE_BUTTON_WHEEL_UP); soll("Mausrad dreht", absf(g.soll - PI / 12) < .01); maus(c, true, MOUSE_BUTTON_WHEEL_DOWN)
		g.zeig = Vector2(0, 1.3); await warte(3); await tipp(c)
	soll("Losgelassen", g.last == null and g.stand == "wahl"); await warte(2.5); soll("Bewohner eingezogen", g.teile[0].wer != null)
	await knopf("beton"); soll("Beton gewählt", g.werkzeug == "beton"); await warte(.2); var f: Dictionary = g.fugen_frei()[0]; await tipp(g.cam.unproject_position(Vector3(f.p.x, f.p.y, 1.9))); soll("Beton sitzt", g.fugen.size() == 1 and g.geld == 160)
	await knopf("seil"); await tipp(g.cam.unproject_position(Vector3(2, 1.3, 1.4))); soll("Seil gespannt", g.taue.size() == 1 and g.geld == 40)
	await tipp(g.cam.unproject_position(Vector3(0, 1.3, 1.4))); soll("Teil wieder gegriffen, Seil und Beton ab", g.stand == "haken" and g.taue.is_empty() and g.fugen.is_empty())
	g.zeig = Vector2(0, 1.2); await warte(1); g.los(); await warte(.5)
	for i in 2: await knopf("k1"); g.zeig = Vector2(0, 9 + i * 3); await warte(3); g.los(); await warte(2.5)
	soll("Feierabend steht bereit", g.hud._kn.has("feierabend")); await knopf("feierabend"); soll("Abend läuft", g.stand == "abend")
	for i in 40: await warte(1); if g.stand == "bilanz": break
	await warte(1.5); await knopf("weiter"); soll("Tag 2", g.tag == 2 and g.stand == "wahl")
	var d := g.dreh_soll
	if g.hand(): await zieh(c, Vector2(80, 0))
	else: var e := InputEventMouseMotion.new(); e.button_mask = MOUSE_BUTTON_MASK_RIGHT; e.position = c; e.relative = Vector2(80, 0); get_viewport().push_input(e, true)
	soll("Ansicht dreht", absf(g.dreh_soll - d) > .1)
	print("Fehler: %d" % fehler); get_tree().quit()
