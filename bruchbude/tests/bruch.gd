extends Node
## Spielt einen leisen und einen lauten Bruch: `-- --test 1280x720`
var g: Game
var bad := 0
func ok(b: bool, t: String) -> void: print("OK     " if b else "FEHLER ", t); bad += 0 if b else 1
## Spielzeit statt Uhrzeit: Beim Testen läuft alles langsamer
func wait(s: float) -> void:
	while s > 0: await get_tree().process_frame; s -= minf(get_process_delta_time(), .05)
func snap(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/b_%s.png" % n)
func tipp(p: Vector2, hold := .06) -> void:
	var q := get_window().get_final_transform() * p
	for d: bool in [true, false]: var e := InputEventScreenTouch.new(); e.index = 0; e.position = q; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events(); await wait(hold)
func auf(p: Vector3) -> void: await tipp(g.cam.unproject_position(p))
func hin(p: Vector3, s := 14.0) -> bool:
	g.job = {}; g._walk_to(p); var e := g.clock + s
	while g.clock < e and g.state == "spiel":
		if g.near(p, .35): return true
		if g.way.is_empty(): g._walk_to(p)
		await get_tree().process_frame
	return false
func tu(id: String, s := 12.0) -> bool:
	for j in g.jobs():
		if j.id == id:
			g.take(j); var e := g.clock + s
			while g.clock < e and g.job.size() and g.state == "spiel": await get_tree().process_frame
			return true
	return false
func neu() -> void:
	if g: g.queue_free(); await get_tree().process_frame
	Game.again = false; g = load("res://scenes/main.tscn").instantiate(); add_child(g); await wait(.4)

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.contains("x") and a.split("x")[0].is_valid_int(): get_window().size = Vector2i(int(a.split("x")[0]), int(a.split("x")[1]))
	await wait(.1); await neu(); await wait(1.0); await snap("titel")
	await tipp(g.hud._btn["start"].get_center()); ok(g.state == "spiel", "Start per Tipp"); await wait(1.6); await snap("start")
	# Laufen per Tipp
	var p0 := g.me.position; await auf(Vector3(13, 0, 19.4)); await wait(1.2); ok(p0.distance_to(g.me.position) > 1.5, "Hingelaufen %.1f m" % p0.distance_to(g.me.position))
	# Durch die Gasse zur Hintertür
	ok(await hin(Vector3(12.5, 0, 12)), "Gasse"); ok(await hin(Vector3(20.5, 0, 4)), "Hinterhof"); await wait(.8); await snap("hinten"); ok(g.city.open > .5, "Dach klappt auf %.1f" % g.city.open)
	ok(await tu("tuer") and g.flags.has("tuer"), "Schloss geknackt")
	# Wache in der Bank ablenken und beobachten
	for x in g.guards: x.set_process(false); x.position.x += 100
	await hin(Vector3(20, 0, 7.4)); await tu("schalter"); ok(g.cam_off, "Kamera aus"); ok(not g.alarm, "Noch kein Alarm"); await snap("buero")
	for x in g.guards: x.position.x -= 100; x.set_process(true)
	var w := g.guards[0]; w.position = Vector3(21.5, 0, 13); w.look = 0; w.state = "runde"; w.way.clear(); w.wait = 60; await hin(Vector3(21.5, 0, 10.5)); await wait(.2); await snap("anschleichen")
	ok(await tu("sack") and w.dizzy > 5, "Sack über den Kopf"); await wait(.4); await snap("sack")
	w.dizzy = 90; await tu("tresor"); ok(g.flags.has("tresor"), "Tresor offen"); await wait(.9); await snap("tresor")
	for l in g.loot: if not l.has("mine") and g.bag.size() < Game.CAP: await hin(l.at, 6)
	ok(g.bag.size() == Game.CAP, "Rucksack %d" % g.bag.size()); await snap("beute")
	# Wand: sperrt den Flur
	await hin(Vector3(21.5, 0, 9)); var n0 := g.city.panels.size(); await tipp(g.hud._btn["wand"].get_center()); ok(g.armed == "wand", "Wand gewählt"); await snap("wandwahl"); await auf(Vector3(21.5, 0, 11.7)); await wait(1.4); ok(g.city.panels.size() == n0 + 1, "Wand steht"); await snap("wand")
	ok(g.city.path(Vector3(21.5, 0, 9), Vector3(21.5, 0, 14))[-1].distance_to(Vector3(21.5, 0, 14)) > 1 or not g.city.clear(Vector3(21.5, 0, 9), Vector3(21.5, 0, 14)), "Weg versperrt")
	await hin(Vector3(21.2, 0, 4)); await hin(Vector3(12.5, 0, 12)); await hin(Vector3(9, 0, 20)); await wait(2.2); ok(g.trunk > 0 and g.bag.is_empty(), "Beute im Auto %d" % g.trunk); await snap("auto")
	ok(not g.alarm, "Ganzer Bruch ohne Alarm"); await tu("auto"); ok(g.state == "flucht", "Flucht"); await wait(1.2); await snap("flucht"); await wait(3.4); ok(g.state == "ende" and g.flags.sieg, "Gewonnen"); await snap("ende")
	# ---------- Laut ----------
	await neu(); g.start(); await wait(.3); g.guards[1].position = Vector3(16, 0, 20.2)
	g.me.position = Vector3(32.4, 0, 12); g.view = g.me.position; await wait(.5); g.job = {"id": "setzen", "tool": "dyn", "stand": Vector3(30.6, 0, 9), "far": 4.0, "time": 0.0}; g._walk_to(Vector3(31, 0, 9)); await wait(1.0); await hin(Vector3(32.5, 0, 14)); await snap("zuender"); await wait(1.4); await snap("bumm")
	ok(g.alarm, "Knall löst Alarm aus"); ok(g.city.clear(Vector3(31.5, 0, 9), Vector3(28.5, 0, 9)), "Loch in der Mauer"); await wait(.6); await snap("loch")
	g.guards[0].stun(60); g.guards[1].stun(60)
	for l in g.loot: if not l.has("mine") and g.bag.size() < 4: await hin(l.at, 5)
	ok(g.bag.size() >= 4, "Beute durchs Loch"); await hin(Vector3(32, 0, 9))
	var ente := g.tools.ente as int; g._finish({"id": "setzen", "tool": "ente", "stand": Vector3(31.5, 0, 12)}); ok(g.tools.ente == ente - 1, "Ente läuft")
	g.alarm_t = maxf(g.alarm_t, 12.1); await wait(3.6); ok(g.police.size() > 0, "Polizei da"); await wait(2.0); ok(g.guards.size() >= 4, "Polizisten %d" % g.guards.size()); await snap("polizei")
	# Wand gegen Polizei
	for x in g.guards: x.position = Vector3(40, 0, 28)
	g.me.position = Vector3(31.9, 0, 5); g.last_seen = g.me.position; g._finish({"id": "setzen", "tool": "wand", "stand": Vector3(31.9, 0, 14.5)}); var e2: Dictionary = g.city.panels[-1]; ok(e2.get("mine", false) and e2.shut if e2.has("shut") else e2.get("mine", false), "Wand in der Gasse")
	await wait(.5); g.guards[-1].position = Vector3(31.9, 0, 17); g.guards[-1].dizzy = 0; g.guards[-1].state = "jagd"; g.guards[-1]._go(Vector3(31.9, 0, 5)); g.city.fill(Vector2(29.5, 6), Vector2(30, 18), 1, 1); g.city.fill(Vector2(20.5, 6), Vector2(22, 6.5), 1, 1); g.city.fill(Vector2(11, 6.5), Vector2(14, 7), 1, 1); g.guards[-1]._go(Vector3(31.9, 0, 5)); await wait(3.4); await snap("rammen"); ok(e2.hp < 6, "Polizist rammt die Wand, hält noch %.1f" % e2.hp)
	var c := g.guards[-1]; g.me.position = Vector3(38, 0, 28); c.position = Vector3(37, 0, 28); c.look = PI / 2; c.state = "jagd"; g.way.clear(); await wait(.7); await snap("fassen"); await wait(3); ok(g.state == "ende" and not g.flags.sieg, "Erwischt"); await wait(1); await snap("erwischt")
	print("Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  Fehler: ", bad); get_tree().quit()
