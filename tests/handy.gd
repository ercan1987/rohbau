extends Node
## Touch-Steuerung in Handygröße: `-- --test touch 844x390`
var g: Main
var bad := 0
func ok(b: bool, t: String) -> void: print("OK     " if b else "FEHLER ", t); bad += 0 if b else 1
func wait(s: float) -> void: await get_tree().create_timer(s, false).timeout
func snap(n: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/s_h_%s.png" % n)
func px(p: Vector2) -> Vector2: return get_window().get_final_transform() * p
func finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = px(p); e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()
func zieh(i: int, a: Vector2, b: Vector2, n := 6) -> void:
	for k in n:
		var e := InputEventScreenDrag.new(); e.index = i; e.position = px(a.lerp(b, (k + 1.0) / n)); e.relative = (px(b) - px(a)) / n; Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame
func knopf(a: String) -> Vector2:
	for b: Dictionary in g.touch.btns: if b.act == a: return b.p
	print("Knopf fehlt: ", a); return Vector2.ZERO
func tipp(p: Vector2, s := .1) -> void: finger(5, p, true); await wait(s); finger(5, p, false); await wait(.15)
func text_knopf(n: Node, t: String) -> Button:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and c.text.begins_with(t): return c
		var r := text_knopf(c, t)
		if r: return r
	return null
func auf(t: String) -> bool:
	var b := text_knopf(g.ui, t)
	if not b: ok(false, "Knopf „%s“ da" % t); return false
	await tipp(b.get_global_rect().get_center()); return true

func _ready() -> void:
	var wh := Vector2i(844, 390)
	for a in OS.get_cmdline_user_args(): if a.contains("x") and a.split("x")[0].is_valid_int(): wh = Vector2i(int(a.split("x")[0]), int(a.split("x")[1]))
	get_window().size = wh
	g = load("res://scenes/main.tscn").instantiate(); add_child(g)
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	await wait(.3); print("Fläche ", get_viewport().get_visible_rect().size, " Sichtweite ", g.world.radius, " 3D ", get_viewport().scaling_3d_scale); await snap("menue")
	await auf("Schicht beginnen"); ok(g.active and g.intro == 1, "Start per Tipp")
	await wait(.6); await snap("karte")
	for i in 3: await wait(.5); await tipp(Vector2(400, 200))
	ok(g.intro == 0, "Einleitung durchgetippt"); await wait(6); await snap("start")
	# Laufen
	var s := get_viewport().get_visible_rect().size; var a := Vector2(110, s.y - 100); var p0 := g.player.pos()
	finger(0, a, true); await zieh(0, a, a + Vector2(0, -50)); await wait(.7); var d1 := p0.distance_to(g.player.pos()); ok(d1 > 1, "Stick läuft %.1f m" % d1)
	# Gleichzeitig umsehen
	var y0 := g.player.yaw; var b := Vector2(s.x * .6, s.y * .45); finger(1, b, true); await zieh(1, b, b + Vector2(-90, 0)); finger(1, b, false); ok(absf(g.player.yaw - y0) > .3, "Umsehen %.2f" % (g.player.yaw - y0))
	await zieh(0, a + Vector2(0, -50), a + Vector2(0, -95)); ok(g.touch.run, "Rennen"); await snap("lauf"); finger(0, a, false); await wait(.4); ok(g.touch.vec == Vector2.ZERO, "Stick losgelassen")
	# Kiste öffnen mit Zielhilfe
	g.player.body.pos = Vector3(20.4, 41.02, 16.4); g.player.yaw = PI; g.player.pitch = 0; await wait(.6); ok(g.hud.ctx.contains("Werkzeugkiste"), "Zielhilfe: " + g.hud.ctx); await snap("kiste")
	await tipp(knopf("use")); await wait(.5); ok(g.quests.count.get("kiste", 0) > 0, "Kiste per grünem Knopf")
	await wait(2.5)
	# Schnellleiste
	await tipp(g.hud.slot_rect(3).get_center()); ok(g.player.sel == 3, "Leiste angetippt")
	# Springen
	g.player.body.pos = Vector3(17, 41.02, 9); await wait(.4); finger(2, knopf("jump"), true); await wait(.12); ok(g.player.body.vel.y > 1 or not g.player.body.on_floor, "Sprung"); finger(2, knopf("jump"), false); await wait(.8)
	# Abbauen: Knopf halten, Finger dreht dabei
	g.player.pitch = -1.2; await wait(.2); var h: Vector3i = g.player.hit.get("pos", Vector3i.ZERO); var kn := knopf("dig"); finger(2, kn, true); await wait(2.4); ok(g.world.gv(h) == 0, "Abgebaut " + str(h)); var pi0 := g.player.pitch; await zieh(2, kn, kn + Vector2(0, -60)); ok(g.player.pitch > pi0 + .1, "Kamera dreht beim Abbauen"); finger(2, kn, false)
	# Handy
	await tipp(knopf("handy")); ok(g.phone.visible, "Handy auf"); await snap("bauen")
	await auf("Material"); await snap("material"); var inv := g.player.inv.slots; var von := range(9).filter(func(i: int) -> bool: return inv[i][0] > 0)[0] as int; var was: int = inv[von][0]
	await tipp(g.phone.grid.get_global_rect().position + g.phone._r(von).get_center()); await tipp(g.phone.grid.get_global_rect().position + g.phone._r(20).get_center()); ok(inv[20][0] == was, "Material verschoben")
	await tipp(g.phone.grid.get_global_rect().position + g.phone._r(20).get_center()); await tipp(g.phone.grid.get_global_rect().position + g.phone._r(von).get_center())
	await auf("Jobs"); await snap("jobs"); var sc := g.phone.scroll; var m := sc.get_global_rect().get_center(); finger(3, m, true); await zieh(3, m, m + Vector2(0, -150), 10); finger(3, m + Vector2(0, -150), false); await wait(.3); ok(sc.scroll_vertical > 40 and g.jobs.cur == "", "Liste gewischt %d" % sc.scroll_vertical)
	await auf("Schließen"); ok(not g.phone.visible, "Handy zu")
	# Auto
	g.player.body.pos = Vector3(20, 41.02, 7.4); g.player.yaw = PI * 1.25; g.player.pitch = 0; await wait(.5); await snap("auto"); ok(g.hud.ctx.contains("fahren"), "Auto erkannt: " + g.hud.ctx)
	await tipp(knopf("use")); await wait(.4); ok(g.player.riding is Vehicle, "Eingestiegen"); p0 = g.player.pos()
	finger(0, a, true); await zieh(0, a, a + Vector2(10, -55)); await wait(1.4); await snap("fahrt"); ok(p0.distance_to(g.player.pos()) > 3, "Gefahren %.1f m" % p0.distance_to(g.player.pos())); finger(0, a, false)
	g.police.report("Test", 3); g.money = 1234; Bus.say.emit("Rita", Quests.LIST[6].say, People.RITA_LOOK); Bus.toast.emit("Der Fahrer ruft die Polizei! 50 € überzeugen ihn vielleicht", "kamera"); g.jobs.cur = "kurier"; g.jobs.line = "Bring das Paket zu Olga"; await wait(1.2); await snap("voll"); g.police.clear(); g.jobs.cur = ""
	await tipp(knopf("jump"), .8); await tipp(knopf("leave")); await wait(.3); ok(g.player.riding == null, "Ausgestiegen")
	# Schloss
	var v := Vehicle.new(); v.game = g; v.kind = "transporter"; v.color = "gelb"; v.body.pos = g.player.pos() + Vector3(2.5, .1, 0); g.traffic.recs["t"] = {"kind": "transporter", "color": "gelb", "pos": v.body.pos, "yaw": 0.0}; v.rec = g.traffic.recs["t"]; g.traffic.add_child(v); g.traffic.nodes["t"] = v; g.player.inv.add(DB.id("dietrich"), 9)
	await wait(.2); g.lock.start(v); await wait(.4); await snap("schloss")
	for i in 400:
		if not g.lock.visible: break
		if absf(g.lock.needle() - g.lock._z) < g.lock._w * .3 and g.lock._wait <= 0: finger(4, Vector2(300, 150), true); finger(4, Vector2(300, 150), false)
		await get_tree().process_frame
	ok(g.player.riding == v, "Schloss per Tipp geknackt")
	await wait(.3); await tipp(knopf("pause")); ok(g.paused, "Pause"); await snap("pause"); await auf("Weiterbauen"); ok(not g.paused, "Weiter")
	g.player.body.pos = Vector3(3.5, 41.05, 3.5); g.player.yaw = -PI * .25; g.player.pitch = -.05; await wait(1.5); await snap("strasse")
	print("Bereich ", g.safe, " Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("Fehler: ", bad); get_tree().quit()
