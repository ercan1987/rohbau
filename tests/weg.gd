extends Node
## Läuft den ganzen Weg von der Einleitung bis zum fertigen Fernsehturm ab
var g: Main
var fails := 0
func ok(c: bool, t: String) -> void:
	print(("OK    " if c else "FEHLER ") + t)
	if not c: fails += 1
func wait(s: float) -> void:
	var t := 0.0
	while t < s: await get_tree().process_frame; t += minf(get_process_delta_time(), .05)
func snap(n: String) -> void:
	get_viewport().scaling_3d_scale = 1.0; await get_tree().process_frame; await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/s_%s.png" % n); get_viewport().scaling_3d_scale = .25; await get_tree().process_frame
func look(v: Vector3) -> void:
	var d := v - (g.player.pos() + Vector3(0, Player.EYE, 0)); g.player.yaw = atan2(-d.x, -d.z); g.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
func to(p: Vector3) -> void:
	g.player.body.pos = p; g.player.body.vel = Vector3.ZERO; g.player._fall_from = p.y; g.world.update_center(p)
	while g.world.pending() > 0: g.world.work(100000); await get_tree().process_frame
func tap(a: String) -> void: Input.action_press(a); await wait(.1); Input.action_release(a); await wait(.25)
func hold(k: String) -> void: g.player.inv.slots[8] = [DB.id(k), 1]; g.player.sel = 8; await wait(.05)
func at(i: int, t: String) -> void: await wait(.8); ok(g.quests.idx == i, "%s -> Auftrag %d (%s)" % [t, g.quests.idx, g.quests.current().get("title", "fertig")]); g.player.hp = 10
func recipe(k: String) -> Dictionary: return DB.recipes.filter(func(r: Dictionary) -> bool: return r.out == k)[0]
func build_site() -> void:
	var n := g.sites.active(); var s: Vector3i = Sites.SIGNS[Sites.SIGN_OF[n]]
	for k: String in Sites.NEED[n]: g.player.inv.addk(k, g.sites.left(k))
	await to(Vector3(s.x + .5, 41.05, s.z + 2.6)); look(Vector3(s) + Vector3(.5, .9, .5)); await wait(.3); await snap("bau_" + n)
	await tap("use"); var t := 0.0
	while not g.sites.done.has(n) and t < 40: await wait(.5); t += .5
	ok(g.sites.done.has(n), "%s gebaut in %.0f s" % [n, t])
func _ready() -> void:
	seed(5); g = load("res://scenes/main.tscn").instantiate(); add_child(g); get_tree().root.size = Vector2i(1280, 720)
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	g.world.radius = 4; g.skip_intro = "teil2" in OS.get_cmdline_user_args()
	get_viewport().scaling_3d_scale = .25
	g.begin(); g.player.third = false; var pl := g.player; var inv := pl.inv
	if g.skip_intro: await teil2(); return
	for i in 3: await wait(1.2); await snap("i%d" % (i + 1)); g.next_card()
	await wait(1.5); await snap("start"); ok(g.quests.mark != Vector3.INF, "Wegweiser zeigt %s" % g.quests.mark)
	await to(Vector3(18.5, 41, 16.5)); look(Vector3(20.5, 41.5, 18.5)); await wait(.2); await tap("use"); await to(Vector3(19.5, 41, 17.6)); await wait(1.6)
	await at(1, "Kiste"); ok(inv.count(DB.id("schluessel_rot")) == 1, "Schlüssel gefunden")
	await to(Vector3(22.5, 41, 12.6)); look(Vector3(22.5, 41.8, 10.2)); await wait(1.2); await snap("auto"); await tap("use"); ok(pl.riding is Vehicle, "eingestiegen")
	# Mit Autopilot zu Rita
	var way := [Vector3(35, 0, 10), Vector3(34.6, 0, 35), Vector3(16.5, 0, 36.6)]; var t := 0.0; var shot := false
	while way.size() and t < 60 and pl.riding:
		var d: Vector3 = way[0] - pl.riding.body.pos; d.y = 0
		if d.length() < 2.6: way.pop_front(); continue
		var df := angle_difference(pl.riding.yaw, atan2(-d.x, -d.z))
		Input.action_release("left"); Input.action_release("right"); Input.action_release("fwd"); Input.action_release("back")
		if df > .06: Input.action_press("left")
		elif df < -.06: Input.action_press("right")
		if absf(pl.riding.speed) < (7.0 if absf(df) < .3 else 3.0): Input.action_press("fwd")
		await wait(.05); t += .05
		if t > 3 and not shot: shot = true; await snap("fahrt")
	for a in ["left", "right", "fwd", "back"]: Input.action_release(a)
	ok(way.is_empty(), "zu Rita gefahren in %.0f s, bei %s" % [t, pl.pos()])
	Input.action_press("jump"); await wait(1.2); Input.action_release("jump"); await tap("leave"); ok(pl.riding == null, "ausgestiegen")
	await to(Vector3(14.5, 41, 37.8)); look(Vector3(14.5, 42.3, 40.3)); await wait(.6); await snap("rita"); await tap("use"); await at(2, "Rita"); await wait(2.5); await snap("rita2")
	inv.addk("stamm", 5); Bus.quest_event.emit("ab_stamm", 5); await at(3, "Holz")
	g.open_phone(1); await wait(.3); await snap("handy"); g.phone.open(0); await wait(.3); await snap("ziel"); g.close_phone()
	inv.craft(recipe("bretter")); inv.craft(recipe("werkbank")); await hold("werkbank"); await to(Vector3(18.5, 41, 11.5)); look(Vector3(19.5, 40.95, 9.2)); await wait(.2); await tap("use"); await at(4, "Werkbank")
	inv.craft(recipe("hammer")); await at(5, "Hammer")
	await hold("generator"); look(Vector3(17.5, 40.95, 9.2)); await wait(.2); await tap("use")
	var gp: Vector3i = g.power.parts.keys()[0]; await hold("benzin"); look(Vector3(gp) + Vector3(.5, .5, .5)); await wait(.2); await tap("use"); ok(g.quests.step()[1] == "licht", "getankt")
	g.world.set_block(gp + Vector3i(-1, 0, 0), DB.id("strahler")); await wait(.6); await at(6, "Licht")
	for e in ["job_wagen_start", "job_wagen", "job_sauber", "job_wagen_fertig"]: Bus.quest_event.emit(e, 1)
	await at(7, "Schnelles Geld")
	inv.addk("bretter", 6); await wait(.5); await snap("haus0"); await build_site(); await snap("haus1"); await at(8, "Haus")
	ok(inv.count(DB.id("schluessel_blau")) == 1, "blauer Schlüssel als Lohn")
	print("Fehler: ", fails); get_tree().quit()

func teil2() -> void:
	var pl := g.player; var inv := pl.inv
	for p: Vector3i in Sites.cells("haus"): g.world.set_block(p, Sites.cells("haus")[p], false)
	g.sites.done["haus"] = true; g.quests.idx = 8; g.quests.count = {"rita": 1, "einsteigen": 1}; g.quests.begin(); inv.addk("schluessel_blau")
	await hold("schrauber"); g.world.set_block(Vector3i(13, 41, 36), 41); g.world.set_block(Vector3i(15, 41, 36), 41); await to(Vector3(14.5, 41, 34)); look(Vector3(13.5, 41.5, 36.5)); await wait(.2)
	Input.action_press("dig"); await wait(1.0); look(Vector3(15.5, 41.5, 36.5)); await wait(1.0); Input.action_release("dig"); await at(9, "Zerlegen")
	for e in [["ab_kies", 6], ["ab_sand", 4], ["ab_lehm", 2], ["bau_betonsack", 4]]: Bus.quest_event.emit(e[0], e[1])
	await hold("betonsack"); await to(Vector3(18.5, 44, 27.5)); look(Vector3(18.5, 41.0, 26.6)); await wait(.3); await tap("use"); await at(10, "Beton")
	await build_site(); await at(11, "Umspannwerk"); await wait(3.5); g.sky.t = .74; g.sky.advance(.001); await to(Vector3(35, 41, 24)); pl.yaw = 0; pl.pitch = 0; await wait(.3); await snap("laternen"); ok(g.world.gb(40, 44, 12) == 68, "Laternen leuchten")
	g.sky.t = .1; g.sky.advance(.001); await wait(.3)
	g.police.alarm_done = true; for e in [["bank_da", 1], ["hat_press", 1], ["tresor_da", 1], ["ab_beute", 8], ["coup_frei", 1], ["beute_rita", 1]]: Bus.quest_event.emit(e[0], e[1])
	await at(12, "Coup")
	Bus.quest_event.emit("zerlegt_automat", 1); Bus.quest_event.emit("bau_hackmodul", 2); await to(Vector3(29.5, 41, 25)); await wait(1); await hold("hackmodul")
	ok(g.quests.mark != Vector3.INF, "Maschine gefunden bei %s" % g.quests.mark); var m: Machine = g.machines.all()[0]; await to(m.body.pos + Vector3(0, 0, 2.6)); look(m.body.pos + Vector3(0, .8, 0)); await wait(.3); await snap("hack"); await tap("use"); await at(13, "Hacken")
	g.world.radius = 6; await to(Vector3(36, 41, 6)); look(Vector3(51, 72, -13)); await wait(.4); await snap("turm0")
	await build_site(); await at(14, "Schaft"); await build_site(); await at(15, "Kanzel"); await build_site(); await wait(3); ok(g.quests.finished(), "Ziel erreicht")
	await to(Vector3(34, 41, 12)); look(Vector3(51, 68, -13)); await wait(.6); await snap("ende"); await wait(5)
	print("Leute ", g.people.all().size(), " Autos ", g.traffic.cars().size(), " fahrend ", g.traffic.cars().filter(func(c: Vehicle) -> bool: return c.ai).size())
	# Belebte Straße, danach Speichern
	g.world.radius = 6; g.sky.t = .2; await to(Vector3(38, 41, 34)); pl.yaw = PI * .75; pl.pitch = -.03; await wait(9); await snap("leben1"); pl.yaw = -PI * .3; await wait(6); await snap("leben2")
	var pt := 0.0; var pp := 0.0
	for i in 40: await get_tree().process_frame; pt += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) / 40; pp += Performance.get_monitor(Performance.TIME_PROCESS) / 40
	print("Rechenzeit Physik %.2f ms, Bild %.2f ms, Zeichenaufrufe %d" % [pt * 1000, pp * 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var pe: Person = g.people.all().filter(func(q: Person) -> bool: return q != g.people.rita and q != g.people.manni)[0]; pe.favour = People.FAVOURS[1]; g.people.talk(pe); ok(not pe.favour.is_empty(), "Bitte gestellt")
	pl.inv.addk("ravioli"); g.people.talk(pe); ok(pe.favour.is_empty() and pl.inv.count(DB.id("ravioli")) == 0, "Gefallen getan"); await wait(1.5)
	var moved := g.traffic.cars().filter(func(c: Vehicle) -> bool: return c.ai and absf(c.speed) > 1).size(); print("in Bewegung: ", moved)
	g.save(); var f := FileAccess.open_compressed(Main.SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE); var d: Dictionary = f.get_var(); f.close(); ok(d.sites.size() == 5 and d.cars.has("home"), "Spielstand vollständig"); DirAccess.remove_absolute(Main.SAVE)
	print("Fehler: ", fails); get_tree().quit()
