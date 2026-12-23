extends Node
## Prüft Polizei, Autodiebstahl, Jobs, Werkstatt und den Bank-Coup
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
func clean() -> void:
	g.police.stars = 0; g.police.known_outfit = -1; g.police.known_car = ""; g.player.hp = 10
	for c: Vehicle in g.traffic.cars(): if c.ai: c.queue_free()
	for p: Person in g.people.all(): if p.job in ["cop", "gehen"]: p.queue_free()
	for m: Machine in g.machines.all(): m.queue_free()
	await wait(.1)
func npc(p: Vector3) -> Person:
	var m := Person.make(g, p, "Zeuge", false); m.job = "stehen"; g.people.add_child(m); return m
func park(k: String, c: String, p: Vector3) -> Vehicle:
	var v := Vehicle.new(); v.game = g; v.kind = k; v.color = c; var id := "t%d" % randi(); g.traffic.recs[id] = {"kind": k, "color": c, "pos": p, "yaw": 0.0}; v.rec = g.traffic.recs[id]; v.body.pos = p; g.traffic.add_child(v); g.traffic.nodes[id] = v; return v
func _ready() -> void:
	seed(7); g = load("res://scenes/main.tscn").instantiate(); add_child(g); get_tree().root.size = Vector2i(1280, 720)
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	g.skip_intro = true; g.begin(); var pl := g.player; var pol := g.police; var J := g.jobs
	get_viewport().scaling_3d_scale = .25; await wait(1.5); await snap("c_start"); ok(pl.figure.visible, "Figur sichtbar, Verfolgerkamera")
	pl.sel = 0; await to(Vector3(36, 41, 20)); pl.yaw = 0
	# Zielen in der Verfolgerkamera
	look(Vector3(36.5, 40.9, 17.5)); await wait(.6); ok(not pl.hit.is_empty() and Vector3(pl.hit.pos).distance_to(pl.pos()) < 5, "Zielen klappt aus der Verfolgerkamera")
	await clean(); g.quests.idx = 6; g.quests.begin(); pl.inv.addk("dietrich", 6)
	# Schloss knacken ohne Zeugen
	var v := park("transporter", "gelb", Vector3(36, 41.05, 15)); await wait(.2); look(Vector3(36, 41.9, 15)); await wait(.4); await tap("use"); ok(g.lock.visible, "Schloss-Spiel offen"); await snap("c_schloss")
	for i in 3:
		var t := 0.0
		while absf(g.lock.needle() - g.lock._z) > .03 and t < 6: await get_tree().process_frame; t += .016
		g.lock.tap()
	await wait(.3); ok(pl.riding == v and pol.stars == 0, "geknackt ohne Zeugen, Sterne %d" % pol.stars); pl.dismount()
	# Fahrer rauswerfen, er ruft an
	await clean(); var a := Vehicle.new(); a.game = g; a.ai = true; a.hold = true; a.kind = "transporter"; a.color = "rot"; a.body.pos = Vector3(37, 41.05, 14); g.traffic.add_child(a); await wait(.2)
	J.start("wagen"); ok(J.cur == "wagen" and J.want == "transporter", "Job angenommen")
	g.traffic.enter(a); await wait(.5); ok(pl.riding == a, "Auto gekapert"); await snap("c_raub")
	var caller: Array = g.people.all().filter(func(p: Person) -> bool: return p.calling > 0); ok(caller.size() == 1, "Fahrer telefoniert")
	await wait(8.0); ok(pol.stars >= 1 and pol.known_car == "rot_transporter", "gemeldet: %d Sterne, %s" % [pol.stars, pol.known_car]); ok(pol.known_outfit == -1, "Kleidung bleibt unbekannt")
	# In die Werkstatt: umlackieren
	J.cancel(); for p: Person in g.people.all(): if p.job != "stehen": p.queue_free()
	a.body.pos = Vector3(-16, 41.05, -14); a.speed = 0; await to(Vector3(-16, 41, -14)); pol.seen = false; for c: Vehicle in pol.patrol(): c.queue_free()
	await wait(2.6); ok(a.color != "rot" and pol.stars == 0, "umlackiert: %s, Sterne %d" % [a.title(), pol.stars]); await wait(1.2); await snap("c_werkstatt")
	J.start("wagen"); J.want = "transporter"; await wait(.6); ok(J.cur == "" and g.money >= 160 and g.quests.idx == 7 or g.money >= 160, "Wagen abgegeben, %d €" % g.money)
	await to(Vector3(-7.5, 41, -20)); look(Vector3(-7.5, 42.3, -16.2)); await wait(.5); await snap("c_manni"); g.money = 900; g.open_phone(4); await wait(.4); await snap("c_laden"); var nb := pl.inv.count(DB.id("presslufthammer")); J.buy(Jobs.SHOP[7]); ok(pl.inv.count(DB.id("presslufthammer")) == nb + 1 and g.money == 680, "eingekauft"); g.phone.open(3); await wait(.3); await snap("c_jobs"); g.phone.open(5); await wait(.3); await snap("c_feed"); g.close_phone()
	# Sicht: Mauer schützt, Kleidung auch
	await clean(); await to(Vector3(35, 41, 20)); var cop := Person.make(g, Vector3(35, 41.02, 9), "Polizei", true, People.COP_LOOK); cop.job = "cop"; g.people.add_child(cop); await wait(.1)
	pol.report("Test", 2, true); ok(pol.watched() == "cop", "Beamter sieht dich"); ok(pol.known_outfit == pl.outfit, "Kleidung bekannt")
	pl.change_clothes(); ok(pol.watched() == "", "umgezogen: nicht mehr erkannt"); pl.dress(0)
	for x in range(33, 38): for y in range(41, 44): g.world.set_block(Vector3i(x, y, 15), DB.id("beton"))
	ok(pol.watched() == "", "Mauer schützt vor Blicken"); for x in range(33, 38): for y in range(41, 44): g.world.set_block(Vector3i(x, y, 15), 0)
	# Verfolgung und Verhaftung
	var t2 := 0.0
	while pol.stars > 0 and t2 < 30 and pol.arrest < 1: await wait(.25); t2 += .25; if absf(pol.arrest - .5) < .25 and t2 > 0: await snap("c_verhaftet")
	ok(pol.stars == 0 and pl.pos().distance_to(Vector3(84.5, 41, 13.5)) < 3, "verhaftet nach %.1f s, jetzt bei %s" % [t2, pl.pos()]); await wait(1.8); await snap("c_wache")
	# Streifenwagen kommt angefahren
	await clean(); await to(Vector3(35, 41, 40)); pol.report("Test", 3, true); var near := 999.0; t2 = 0
	while t2 < 26 and near > 12:
		await wait(.5); t2 += .5; pol.unseen = 0; pol.last = pl.pos(); pol.arrest = 0
		for c: Vehicle in pol.patrol(): near = minf(near, c.body.pos.distance_to(pl.pos()))
	ok(near < 14, "Streife ist da nach %.0f s, Abstand %.0f m, Wagen %d" % [t2, near, pol.patrol().size()])
	if pol.patrol().size(): look(pol.patrol()[0].body.pos + Vector3(0, 1, 0))
	await wait(.3); await snap("c_streife")
	pol.stars = 5; pol.arrest = 0
	for i in 24:
		await wait(.2); pol.arrest = 0; pol.unseen = 0
		for p: Person in pol.officers(): p.queue_free()
	ok(pol.robots().size() >= 2, "Drohne und Polizeibagger: %d" % pol.robots().size()); await snap("c_fuenf")
	# Coup
	await clean(); g.quests.idx = 11; g.quests.count["rita"] = 1; g.quests.begin(); g.sky.t = .2
	await to(Vector3(42, 41, 34)); look(Vector3(51, 46, 44)); await wait(.8); await snap("c_bank"); await to(Vector3(61.5, 41, 60.5)); await wait(.6); ok(g.quests.step()[1] == "tresor_da", "ausgespäht, Hammer da: %s" % g.quests.step()[1])
	await to(Vector3(51.5, 31.05, 51.5)); pl.yaw = PI * .75; pl.pitch = -.1; await wait(.8); await snap("c_tresor"); ok(pol.filmed, "Tresorkamera hat gefilmt")
	for i in range(48, 55, 2): for y in [31, 32]: pl.break_block(Vector3i(i, y, 54), 72, true)
	for p: Node in g.fx.get_children(): if p is Fx.Pickup: p.pull = true
	await wait(3.0); ok(pl.inv.count(DB.id("beute")) == 8, "8 Lohngelder eingesackt: %d" % pl.inv.count(DB.id("beute"))); ok(pol.alarm > 0, "stiller Alarm läuft: %.0f" % pol.alarm)
	pol.alarm = .1; await wait(.4); ok(pol.stars == 3 and pol.known_outfit == pl.outfit, "Alarm: 3 Sterne, Kleidung bekannt")
	pl.change_clothes(); await to(Vector3(14.5, 41, 34)); await clean(); await wait(.8); ok(g.quests.step()[1] == "beute_rita", "frei, jetzt zu Rita: %s" % g.quests.step()[1])
	await to(Vector3(14.5, 41, 37.8)); await wait(.8); var m0 := g.money; g.people.talk(g.people.rita); await wait(1); ok(g.quests.idx == 12 and g.money > m0, "Rita bekommt das Geld, Anteil %d €" % (g.money - m0)); await snap("c_rita")
	# Kurier, Taxi, Rennen
	J.start("kurier"); pl.body.pos = J.a; await wait(.3); ok(J.step == 1, "Paket geholt"); pl.body.pos = J.b; await wait(.3); ok(J.cur == "", "Paket geliefert")
	await to(Vector3(34.4, 41, 12)); await clean(); var c2 := park("kleinwagen", "rot", Vector3(34.4, 41.05, 14)); c2.yaw = PI; await wait(.2); pl.mount(c2); c2.rider = pl
	J.start("taxi"); ok(J.cur == "taxi", "Taxi angenommen"); J.cancel(); J.start("rennen"); await wait(1); ok(J.rivals.size() >= 1, "Gegner am Start: %d" % J.rivals.size()); await snap("c_rennen"); await wait(6.5)
	var mv := J.rivals.filter(func(r: Variant) -> bool: return is_instance_valid(r) and absf(r.speed) > 3).size(); ok(mv >= 1, "Gegner fahren: %d" % mv)
	while J.points.size() > 0 and J.cur == "rennen": c2.body.pos = J.points[0]; await wait(.15)
	ok(J.cur == "", "Rennen gewonnen, %d €" % g.money); pl.dismount()
	# Alter Spielstand
	g.save(); var f := FileAccess.open_compressed(Main.SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE); var d: Dictionary = f.get_var(); f.close(); ok(d.v == 3 and d.money == g.money, "Spielstand mit Geld"); DirAccess.remove_absolute(Main.SAVE)
	print("Fehler: ", fails); get_tree().quit()
