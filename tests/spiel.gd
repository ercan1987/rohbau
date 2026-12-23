extends Node
## Spielt die wichtigsten Abläufe durch und prüft die Ergebnisse
var g: Main
var fails := 0
func ok(c: bool, t: String) -> void:
	print(("OK    " if c else "FEHLER ") + t)
	if not c: fails += 1
func wait(s: float) -> void:
	var t := 0.0
	while t < s: await get_tree().process_frame; t += minf(get_process_delta_time(), .05)
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/s_%s.png" % n)
	await get_tree().process_frame
func look_at_cell(v: Vector3) -> void:
	var d := v - (g.player.pos() + Vector3(0, Player.EYE, 0)); g.player.yaw = atan2(-d.x, -d.z); g.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
func hold(k: String) -> void:
	g.player.inv.slots[8] = [DB.id(k), maxi(1, g.player.inv.slots[8][1] if g.player.inv.slots[8][0] == DB.id(k) else 1)]; g.player.sel = 8
func cat_to(p: Vector3) -> void:
	g.player.body.pos = p; g.player.body.vel = Vector3.ZERO; g.player._fall_from = p.y
	g.world.update_center(p)
	while g.world.pending() > 0: g.world.work(100000); await get_tree().process_frame
func _ready() -> void:
	seed(5)
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); get_tree().root.size = Vector2i(1280, 720)
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	g.skip_intro = true; g.begin(); g.player.third = false; var pl := g.player; var inv := pl.inv
	await wait(.5)
	ok(pl.body.on_floor and absf(pl.pos().y - 41) < .05, "steht auf dem Boden y=%.2f" % pl.pos().y)
	# in den Container laufen
	Input.action_press("fwd"); await wait(1.2); Input.action_release("fwd"); await wait(.2)
	ok(pl.pos().z > 15.5, "Laufen in den Container z=%.2f" % pl.pos().z)
	pl.body.pos = Vector3(18.5, 41, 16.5); look_at_cell(Vector3(20.5, 41.5, 18.5)); await wait(.1); await snap("kiste")
	Input.action_press("use"); await wait(.1); Input.action_release("use"); await wait(1.6)
	pl.body.pos = Vector3(19.5, 41, 17.5); await wait(1.5)
	ok(inv.count(DB.id("generator")) == 1 and inv.count(DB.id("bretter")) == 6, "Werkzeugkiste geplündert"); ok(g.quests.idx == 1, "Auftrag 1 erledigt")
	# Baum fällen
	pl.body.pos = Vector3(9.5, 41, 11.2); look_at_cell(Vector3(9.5, 42.5, 13.5)); await wait(.2)
	Input.action_press("dig"); await wait(2.2); Input.action_release("dig"); await wait(1.5)
	ok(inv.count(DB.id("stamm")) >= 1, "Holz gesammelt: %d" % inv.count(DB.id("stamm")))
	inv.addk("stamm", 6); inv.addk("altmetall", 30); inv.addk("schrauben", 20)
	var R := {}
	for r: Dictionary in DB.recipes: R[r.out] = r
	ok(inv.can_craft(R.werkbank, false), "Werkbank baubar"); inv.craft(R.werkbank); inv.craft(R.hammer)
	ok(not inv.can_craft(R.betonsack, false), "Beton braucht Werkbank")
	# Setzen
	pl.body.pos = Vector3(18.5, 41, 11.5); pl.sel = 0
	hold("werkbank")
	look_at_cell(Vector3(18.5, 40.95, 9.5)); await wait(.2)
	Input.action_press("use"); await wait(.08); Input.action_release("use"); await wait(.2)
	ok(g.world.gb(18, 41, 9) == 55, "Werkbank gesetzt"); ok(g.near_bench(), "Werkbank in der Nähe")
	await snap("bank")
	g.open_phone(1); await wait(.3); await snap("handy"); g.phone.open(0); await wait(.2); await snap("handy2"); g.close_phone()
	# Strom
	g.world.set_block(Vector3i(20, 41, 11), DB.id("generator")); 
	for x in range(21, 24): g.world.set_block(Vector3i(x, 41, 11), DB.id("kabel"))
	g.world.set_block(Vector3i(22, 41, 10), DB.id("schalter")); g.world.set_block(Vector3i(22, 41, 9), DB.id("strahler")); g.world.set_block(Vector3i(24, 41, 11), DB.id("strahler")); g.world.set_block(Vector3i(23, 42, 11), DB.id("tor"))
	await wait(.6); ok(g.world.gb(24, 41, 11) == 48, "ohne Benzin dunkel")
	g.power.add_fuel(Vector3i(20, 41, 11), 180); await wait(.6)
	ok(g.world.gb(24, 41, 11) == 49, "Strahler leuchtet"); ok(g.world.gb(23, 42, 11) == 53, "Tor offen"); ok(g.world.gb(22, 41, 9) == 48, "Schalter trennt")
	g.power.toggle(Vector3i(22, 41, 10)); await wait(.6); ok(g.world.gb(22, 41, 9) == 49, "Schalter verbindet")
	ok(g.world.light_at(Vector3(24.5, 42.5, 11.5)).y > .8, "Lampenlicht berechnet")
	# Beton
	var cells := g.concrete.plan(Vector3i(16, 43, 26), 100); ok(cells.size() == 18, "Schalung fasst 18: %d" % cells.size())
	ok(g.concrete.plan(Vector3i(24, 41, 20), 8).is_empty(), "offenes Feld läuft aus")
	g.concrete.start(cells); await wait(.8); await cat_to(Vector3(18, 45, 22.5)); pl.yaw = PI; pl.pitch = -.7; await wait(.1); await snap("beton"); await wait(1.4)
	ok(g.world.gb(15, 41, 26) == 13, "Frischbeton drin")
	for v: Vector3i in g.concrete.wet: g.concrete.wet[v] = .1
	await wait(.5); ok(g.world.gb(15, 43, 26) == 12, "Beton trocken")
	# Zerlegen
	inv.addk("schrauber"); g.world.set_block(Vector3i(18, 41, 21), 41); pl.body.pos = Vector3(18.5, 41, 22.8)
	hold("schrauber")
	look_at_cell(Vector3(18.5, 41.5, 21.5)); await wait(.2); await snap("wasch"); Input.action_press("dig"); await wait(1.2); Input.action_release("dig"); await wait(1.2)
	ok(inv.known.has("waschmaschine") and inv.count(DB.id("motor")) >= 1, "Waschmaschine zerlegt, Motor %d" % inv.count(DB.id("motor")))
	# Modul
	inv.addk("scanner"); inv.addk("schalung", 90); inv.addk("beton", 40)
	pl.ghost.use({"pos": Vector3i(14, 41, 25), "normal": Vector3i(0, 1, 0)}); pl.ghost.use({"pos": Vector3i(21, 43, 27), "normal": Vector3i(0, 1, 0)})
	ok(pl.ghost.data.size() == 72, "Modul erfasst: %d" % pl.ghost.data.size())
	pl.ghost.rotate_module()
	hold("scanner")
	await cat_to(Vector3(10.5, 41, 3.5)); pl.yaw = 0.7; pl.pitch = -.4; await wait(.3); await snap("modul")
	pl.ghost.use(pl.hit); await wait(3); await snap("modul2"); ok(g.world.placed.size() > 80, "Modul gesetzt, gebaut: %d" % g.world.placed.size())
	# Nacht
	g.sky.t = .80; g.sky.advance(.001); await cat_to(Vector3(4, 41, 24)); pl.yaw = PI; pl.pitch = -.05
	var low := 10
	var ms: Array[Machine] = []
	for e: Array in [["walze", Vector3(2.5, 41.1, 31)], ["bagger", Vector3(5, 41.1, 30)], ["drohne", Vector3(4, 43, 28)]]: ms.append(g.machines.spawn(e[0], e[1])); 
	for m in ms: m.yaw = 0.0
	await wait(.15); await snap("nacht3")
	for k in 4:
		await wait(1); print("  Helme ", pl.hp); low = mini(low, pl.hp)
	ok(low < 10, "Maschinen verletzen: %d Helme" % low)
	pl.hp = 10; await cat_to(Vector3(4, 41, 0)); ms[0].body.pos = Vector3(4, 41.1, 3); ms[0].yaw = 0.0; ms[0].hp = 14
	if is_instance_valid(ms[0]):
		ms[0].hack(); pl.riding = ms[0]; ms[0].rider = pl; var a: Vector3 = ms[0].body.pos
		Input.action_press("fwd"); await wait(1.5); Input.action_release("fwd"); await wait(.05); await snap("fahrt"); ok(ms[0].body.pos.distance_to(a) > 2, "Walze gefahren: %.1f m" % ms[0].body.pos.distance_to(a)); pl.dismount()
	var n0 := g.machines.all().size(); ms[1].damage(99, Vector3.ZERO); await wait(.2); ok(g.machines.all().size() == n0 - 1, "Maschine zerstört")
	g.sky.t = .985; g.sky.advance(.001); await wait(.3); await snap("morgen")
	g.save(); ok(FileAccess.file_exists(Main.SAVE), "gespeichert"); var before := g.world.edits.size(); var items := inv.count(DB.id("schrauben"))
	var f := FileAccess.open_compressed(Main.SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE); var d: Dictionary = f.get_var(); f.close()
	remove_child(g); g.queue_free(); await wait(.2)
	g = load("res://scenes/main.tscn").instantiate(); g.saved = d; g.set_meta("s", d)
	add_child(g); g.saved = d; g.world.setup(d.seed); g._apply_save()
	ok(g.world.edits.size() == before and g.player.inv.count(DB.id("schrauben")) == items and g.machines.all().size() >= 1, "Spielstand geladen"); DirAccess.remove_absolute(Main.SAVE)
	print("Fehler: ", fails); get_tree().quit()
