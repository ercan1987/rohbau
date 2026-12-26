extends Node
## Spielt einzelne Szenen an: godot res://tests/probe.tscn -- --test szene …   Bilder landen in /tmp/p_*.png
var g: Main
func _ready() -> void:
	get_tree().root.size = Vector2i(1280, 720) if not "touch" in OS.get_cmdline_user_args() else Vector2i(1180, 546); g = load("res://scenes/main.tscn").instantiate(); g.skip_intro = true; add_child(g)
	for i in 400: await get_tree().process_frame; if g.ready_to_play: break
	print("Titel nach Bildern, offen ", g.world.pending()); await shot("titel"); g.begin(); g.world.budget_us = 60000; await laden()
	for a: String in OS.get_cmdline_user_args(): if has_method("sz_" + a): print("== ", a); await call("sz_" + a)
	get_tree().quit()
func laden() -> void:
	g.world.update_center(g.player.pos()); for i in 900: g.world.work(60000); await get_tree().process_frame; if g.world.pending() == 0: break
func shot(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/p_%s.png" % n)
func warte(s: float) -> void: var t := 0.0; while t < s: await get_tree().process_frame; t += get_process_delta_time()
func hin(p: Vector3, y := 0.0) -> void: g.player.versetzen(p, y); await laden(); await warte(.3)
func info() -> void: var r := RenderingServer; print("  Aufrufe ", r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " Leute ", g.people.all().size(), " Autos ", g.traffic.cars().size())

func sz_start() -> void: await warte(3); await shot("start"); info(); g.player.yaw = 0; await warte(2); await shot("start2")
func sz_autos() -> void:
	await hin(Vector3(9, 25.02, 9), 0); var i := 0
	for k: String in Vehicle.KINDS: var v := Vehicle.neu(g, k, Vehicle.LACK[i % 11], Vector3(-6 + (i % 5) * 4.5, 25.05, -8 - (i / 5) * 9.0), .6); v.rec = {"mine": true}; g.traffic.add_child(v); i += 1
	g.player.yaw = 0; g.player.pitch = -.2; await warte(1.5); await shot("autos"); info()
func sz_leute() -> void:
	await hin(Vector3(9.5, 25.02, 24), 0); var l := [People.VEGA, People.MANNI, People.COP_LOOK, People.SWAT_LOOK, Gangs.WER.hafen.look, Gangs.WER.neon.look, Gangs.WER.villen.look, Gangs.WER.bank.look, Gangs.WER.hafen.bosslook, Gangs.WER.neon.bosslook, Gangs.WER.villen.bosslook, Gangs.WER.bank.bosslook]; var w := ["", "", "pistole", "sturmgewehr", "schlaeger", "mp", "sturmgewehr", "schrotflinte", "schrotflinte", "mp", "sturmgewehr", "raketenwerfer"]
	for i in 12: var p := Person.make(g, Vector3(6.2 + (i % 6) * 1.15, 25.02, 19 - (i / 6) * 2.4), "Test", l[i]); p.job = "freund"; p.gun = w[i]; p.yaw = PI; g.people.add_child(p); p.set_process(false); p._zeige(false); if i % 2: p._zielt = 1; p.pose(0)
	g.player.yaw = 0; g.player.pitch = -.12; g.player.third = false; await warte(.5); await shot("leute"); g.player.third = true
func drueck(a: String, s: float) -> void: Input.action_press(a); await warte(s); Input.action_release(a)
func st() -> void: print("  Schritt ", g.story.idx, " ", g.story.jetzt().get("t", "-"), " Geld ", g.money, " Follower ", g.reich.follower, " Sterne ", g.police.stars, " Leben ", int(g.player.hp))
func sz_anfang() -> void:
	await warte(2); var v: Vehicle = g.traffic.nodes["heiss"]; g.traffic.enter(v); await warte(.3); st(); Input.action_press("fwd"); await warte(2.2); print("  Tempo ", v.speed, " Ort ", v.body.pos); await shot("fahrt"); Input.action_press("right"); Input.action_press("jump"); await warte(.7); await shot("drift"); print("  Rutschen ", v._drift); Input.action_release("jump"); Input.action_release("right"); await warte(1.5); Input.action_release("fwd"); print("  Ort ", v.body.pos, " hp ", v.hp); st()
	v.speed = 0; v.body.vel = Vector3.ZERO; v.body.pos = Vector3(16.5, 25.05, 53); g.world.center = Vector2i(9999, 0); await laden(); await warte(2.5); st(); await shot("werkstatt"); g.player.dismount(); await warte(3)
func sz_laden() -> void:
	g.story.idx = 2; g.story.beginne(); g.money = maxi(g.money, 1500); await hin(Vector3(19.5, 25.02, 14), PI - .35); g.player.pitch = -.35; await warte(2.5); g.plan.waehle("imbiss"); await warte(.3); print("  Plan ok ", g.plan.ok, " ", g.plan.warum, " Ort ", g.plan.ort); await shot("plan"); g.plan.setzen(); await warte(.5); await shot("bau"); await warte(3); print("  Betriebe ", g.reich.betriebe); await shot("imbiss"); st()
func sz_knall() -> void:
	g.story.idx = 3; g.story.beginne(); await warte(2.4); var a := g.story.mark; print("  Automat ", a); await hin(Vector3(a.x, 25.02, a.z - 5), PI); g.player.pitch = -.05; await warte(1); var z := Vector3i(a.floor()); print("  Block ", g.world.gv(Vector3i(floori(a.x), 25, floori(a.z)))); g.world.set_block(Vector3i(floori(a.x), 25, floori(a.z) - 1), DB.id("dynamit")); await shot("dynamit"); g.kampf.zuende(Vector3i(floori(a.x), 25, floori(a.z) - 1), .6); g.player.versetzen(Vector3(a.x, 25.02, a.z - 9.5), PI); await warte(.66); await shot("knall1"); await warte(.12); await shot("knall2"); await warte(.5); await shot("knall3"); await warte(2.5); await shot("loch"); st(); info()
func sz_polizei() -> void:
	g.player.hp = 100; g.police.report("Test", 3); await hin(Vector3(9.5, 25.02, 60), 0); await warte(9); print("  Autos ", g.police.patrol().map(func(c: Vehicle) -> String: return "%s %d m" % [c.kind, int(c.body.pos.distance_to(g.player.pos()))]), " Beamte ", g.police.officers().size(), " gesehen ", g.police.seen); st(); await shot("polizei"); info(); await warte(6); await shot("polizei2"); st(); g.police._reset(); g.player.hp = 100
func sz_hafen() -> void:
	g.police._reset(); g.give(DB.id("sturmgewehr"), 1); g.give(DB.id("munition"), 300); g.player.hp = 100; g.player.panzer = 100; for i in 9: if g.player.inv.slots[i][0] == DB.id("sturmgewehr"): g.player.select(i)
	g.player._geladen(); var m := g.gangs.mitte("hafen"); await hin(m + Vector3(.5, 0, -16.5), PI); await warte(1.5); print("  Gegner ", g.people.all().filter(func(p: Person) -> bool: return p.job == "gang").size(), " Sterne ", g.police.stars); await shot("hafen1"); info(); g.gangs.alarm("hafen", m, 60)
	var ti := 0.0; while ti < 5: _schiess(); await get_tree().process_frame; ti += get_process_delta_time()
	Input.action_press("dig"); await shot("hafen2"); Input.action_release("dig"); st(); print("  tot ", g.gangs.tote.size())
func _schiess() -> void:
	var b: Person = null
	for p: Person in g.people.all(): if p.feindlich() and g.world.sees(g.player.eye(), p.body.pos + Vector3(0, 1.2, 0)) and (b == null or p.body.pos.distance_to(g.player.pos()) < b.body.pos.distance_to(g.player.pos())): b = p
	if not b: Input.action_release("dig"); return
	var d := (b.body.pos + Vector3(0, 1.1, 0) - g.player.eye() as Vector3).normalized(); g.player.yaw = atan2(-d.x, -d.z); g.player.pitch = asin(d.y); Input.action_press("dig")
func sz_handy() -> void:
	g.money = 60000; g.reich.follower = 2500; for t: Array in Phone.TABS: g.open_phone(t[0]); await warte(.25); await shot("h_" + t[0])
	g.close_phone()
func sz_nacht() -> void:
	g.sky.t = .8; g.sky.advance(.01); await hin(Vector3(-20, 25.02, 105), .3); await warte(3); await shot("nacht1"); var m := g.gangs.mitte("neon"); await hin(m + Vector3(0, 0, -14), PI); await warte(1); await shot("nacht2"); info()
func sz_heli() -> void:
	await hin(Karte.FLUGPLATZ + Vector3(6, 0, 0), PI / 2); await warte(1.5); await shot("heli1"); var v: Vehicle = g.traffic.nodes["heli"]; g.traffic.enter(v); Input.action_press("jump"); await warte(5); Input.action_release("jump"); await drueck("fwd", 4); await shot("heli2"); print("  Höhe ", v.body.pos, " hp ", v.hp); g.player.dismount(); g.police._reset()
## Läuft die ganze Geschichte ab, ohne zu zeichnen: Jeder Schritt wird über echte Spielaktionen gelöst, Wege per Versetzen
func sz_geschichte() -> void:
	RenderingServer.render_loop_enabled = false; g.player.hp = 100; g.story.idx = 0; var letzte := -1; var t0 := Time.get_ticks_msec()
	var mal := 0
	for runde in 400:
		mal = mal + 1 if g.story.idx == letzte else 0
		if mal > 14: print("    !!! hängt bei ", letzte, " ", g.player.pos(), " ", g.player.held_key(), g.player.mag, " Mun ", g.player.inv.count(DB.id("munition")), " Fächer ", g.player.inv.slots.filter(func(q: Array) -> bool: return q[0] > 0).size(), " tote ", g.gangs.tote.size(), " Leute ", g.people.all().size(), " angriff ", g.gangs.angriff); g.story.fertig(); mal = 0
		g.player.hp = 100; g.player.panzer = 100; if g.story.idx >= Story.L.size(): break
		if g.story.idx != letzte: letzte = g.story.idx; print(letzte, " ", g.story.jetzt().t, "  | ", g.money, " $, ", g.reich.follower, " Follower, ", int(g.reich.ertrag() + g.reich.miete()), "/min"); await warte(3.2)
		await _loese(str(g.story.jetzt().e)); await warte(.6)
	st(); print("  Dauer ms ", Time.get_ticks_msec() - t0, " Betriebe ", g.reich.betriebe.size(), " Viertel ", g.reich.viertel); RenderingServer.render_loop_enabled = true; await warte(1); await shot("ende")
func sz_villa() -> void:
	g.story.idx = 17; await hin(g.gangs.mitte("villen") + Vector3(0, 0, -12)); await warte(2); _waffe("sturmgewehr"); await warte(1); print("  ", g.people.all().map(func(p: Person) -> String: return "%s %s wut %.0f %s" % [p.job, p.gang, p.wut, p.body.pos]))
	await shot("villa1"); g.gangs.alarm("villen", g.player.pos(), 60); await _kampf(4); await shot("villa2"); print("  ", g.people.all().filter(func(p: Person) -> bool: return p.gang == "villen").map(func(p: Person) -> String: return "wut %.0f hp %.0f %s" % [p.wut, p.hp, p.body.pos])); await hin(g.gangs.ort("villen", Gangs.WER.villen.bossort)); await shot("villa3"); await _kampf(3); await shot("villa4"); print("  ", g.gangs.frei)
func _bau(k: String, at: Vector3, yaw: float) -> void:
	if g.money < Plan.LISTE[k].preis: print("    Geld fehlt für ", k, ": ", g.money); g.money = Plan.LISTE[k].preis
	if g.reich.follower < Plan.LISTE[k].ruhm: print("    Ruhm fehlt für ", k, ": ", g.reich.follower); g.reich.follower = Plan.LISTE[k].ruhm
	await hin(at, yaw); g.player.pitch = -.4; g.plan.waehle(k); await warte(.2)
	if not g.plan.ok: print("    Plan geht nicht: ", g.plan.warum, " ", g.plan.ort)
	g.plan.setzen(); for i in 300: await get_tree().process_frame; if g.plan.bau.is_empty(): break
func _waffe(k: String) -> void:
	var id := DB.id(k); if g.player.inv.count(id) == 0: g.give(id, 1)
	for i in 36: if g.player.inv.slots[i][0] == id: var s: Array = g.player.inv.slots[i]; g.player.inv.slots[i] = g.player.inv.slots[8]; g.player.inv.slots[8] = s; break
	g.player.select(8)
	var am: Variant = DB.items[id].get("gun"); if am is Dictionary and g.player.inv.count(DB.id(am.ammo)) < 60: g.give(DB.id(am.ammo), 60)
func _kampf(s: float) -> void: var t := 0.0; while t < s: _schiess(); g.player.hp = 100; await get_tree().process_frame; t += get_process_delta_time()
func _loese(e: String) -> void:
	var v := e.get_slice("_", 1)
	match e:
		"faehrt_sportwagen": await hin(Karte.HEIM); await warte(1); g.traffic.enter(g.traffic.nodes["heiss"])
		"lackiert": var c := g.player.riding; c.body.pos = Vector3(16.5, 25.05, 53); c.speed = 0; c.body.vel = Vector3.ZERO; await laden(); g.police.last = Vector3(0, 0, 0); await warte(1.5); if g.player.riding: g.player.dismount()
		"betrieb": await _bau("imbiss", Vector3(20, 25.02, 15), PI - .3)
		"automat":
			var a := g.story.mark; await hin(Vector3(a.x, 25.02, a.z - 9), PI); var z := Vector3i(floori(a.x), 25, floori(a.z) - 1); g.world.set_block(z, DB.id("dynamit")); g.kampf.zuende(z, .5); await warte(1.5)
		"entkommen": await hin(Vector3(-100, 25.02, 9.5)); g.player.dress((g.player.outfit + 1) % 2); g.police._reset(); g.police.stars = 1; g.police.unseen = 99; await warte(1)
		"aus_hafen": _waffe("pistole"); await hin(Vector3(20, 25.02, 15), PI); await _kampf(6)
		"job_wagen_fertig":
			if g.jobs.cur == "": g.jobs.start("wagen")
			var c := Vehicle.neu(g, g.jobs.want, "8d99a6", Vector3(16.5, 25.05, 53), 0); g.traffic.add_child(c); g.traffic.besitz(c); await hin(Vector3(9.5, 25.02, 40)); g.police._reset(); g.traffic.einsteigen(c); await warte(2)
		"betrieb_tresen": await _bau("bar", Vector3(20, 25.02, 13), PI - .3)
		"betrieb_dj": g.reich.nachbar = true; await _bau("club", Vector3(51, 25.02, 11), PI)
		"boss_hafen", "boss_neon", "boss_villen", "boss_bank":
			_waffe("sturmgewehr"); var b: Vector3 = Gangs.WER[v].bossort
			for p: Vector3 in Gangs.WER[v].posten + [b]:
				if g.gangs.frei.has(v): break
				var at := g.gangs.ort(v, p + (Vector3(0, 25.02, 0) if p.y < 60 and p != b and not (v == "bank" and p.y > 50) else Vector3(0, 25.02 if p.y == 56 else 0, 0)))
				await hin(at + Vector3(0, .1, 0)); await _kampf(2.2)
			print("    ", v, " Posten gefallen ", g.gangs.tote.size(), " Boss ", g.gangs.frei)
		"viertel_hafen", "viertel_neon", "viertel_villen", "viertel_bank": var m := g.gangs.mast(v); await hin(Vector3(m) + Vector3(1.5, .1, .5)); print("    am Mast, Boden ", g.world.solid(m.x + 1, m.y - 1, m.z), " Block ", DB.blocks[g.world.gv(m)].key if g.world.gv(m) else "leer"); g.gangs.am_mast(m); await warte(1)
		"sprung":
			var c := Vehicle.neu(g, "sportwagen", "f4b41a", Vector3(-20, 25.05, 165), PI / 2); await hin(Vector3(-20, 25.02, 172)); g.traffic.add_child(c); g.traffic.besitz(c); g.traffic.einsteigen(c); c.yaw = -PI / 2; g.player.yaw = -PI / 2; Input.action_press("fwd"); var hoch := 0.0
			for i in 400: await get_tree().process_frame; hoch = maxf(hoch, c.body.pos.y); if g.story.jetzt().e != "sprung": break
			Input.action_release("fwd"); print("    Sprunghöhe ", hoch - 25, " Tempo ", c.speed); g.player.dismount()
		"tag": g.reich.spruehen(Vector3i(12 + g.story.n * 32, 26, -20), Vector3i(0, 0, -1))
		"tresor":
			await hin(Karte.TRESOR); print("    Tresorraum: ", DB.blocks[g.world.gv(Vector3i(floori(Karte.TRESOR.x), 11, floori(Karte.TRESOR.z)))].key, " nächster Tresor ", g.world.nearest(DB.id("tresor"), Karte.TRESOR)); var z := Vector3i(g.world.nearest(DB.id("tresor"), Karte.TRESOR).floor()); g.world.set_block(z + Vector3i(0, 0, -1), DB.id("dynamit")); g.kampf.zuende(z + Vector3i(0, 0, -1), .3); g.player.versetzen(Vector3(9.5, 25.02, -140), 0); await warte(1.2)
		"faehrt_heli": await hin(Karte.FLUGPLATZ + Vector3(3, 0, 0)); await warte(1); g.traffic.enter(g.traffic.nodes["heli"]); await warte(.5); g.player.dismount()
		"etage": await _bau("etage", Vector3(-112, 25.02 + g.story.n * 4, 76 + 32 + 0), PI)
		"plan_krone": await _bau("krone", g.player.pos(), PI)
		_: await warte(1)
func sz_villa2() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 17; g.story.beginne(); await warte(3)
	for i in 3:
		await _loese("boss_villen"); print("  idx ", g.story.idx, " Waffe ", g.player.held_key(), " mag ", g.player.mag, " Mun ", g.player.inv.count(DB.id("munition")), " tote ", g.gangs.tote.keys(), " frei ", g.gangs.frei)
	RenderingServer.render_loop_enabled = true

func sz_bauten() -> void:
	RenderingServer.render_loop_enabled = false
	g.reich.nachbar = true; g.reich.follower = 30000; g.money = 900000; await _bau("imbiss", Vector3(20, 25.02, 15), PI - .3); await _bau("bar", Vector3(20, 25.02, 13), PI - .3); await _bau("club", Vector3(51, 25.02, 11), PI); await _bau("druckerei", Vector3(-80, 25.02, 74), PI); await _bau("casino", Vector3(-48, 25.02, 74), PI)
	for i in 6: await _bau("etage", Vector3(-112, 25.02 + i * 4, 108), PI)
	await _bau("krone", g.player.pos(), PI)
	for b: Vector3i in g.reich.betriebe: print("  ", b, g.reich.betriebe[b])
	print("  Türme ", g.plan.tuerme); g.active = true; g.player.riding = null
	for e: Array in [["b1", Vector3(20, 34, 4), Vector3(18, 25, 24)], ["b2", Vector3(52, 31, 4), Vector3(52, 27, 20)], ["b3", Vector3(-40, 33, 66), Vector3(-50, 26, 84)], ["b4", Vector3(-90, 50, 80), Vector3(-108, 42, 116)], ["b5", Vector3(52, 26.8, 13.5), Vector3(52, 26, 24)]]:
		await hin(e[1]); g.player.set_process(false); g.player.cam.global_position = e[1]; g.player.cam.look_at(e[2]); g.player.figure.visible = false; RenderingServer.render_loop_enabled = true; for i in 3: await get_tree().process_frame
		await shot(e[0]); RenderingServer.render_loop_enabled = false; g.player.set_process(true)

func sz_speichern() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 2; g.story.beginne(); g.money = 5000; g.reich.follower = 600; await _bau("imbiss", Vector3(20, 25.02, 15), PI - .3); await _bau("bar", Vector3(20, 25.02, 13), PI - .3); print("  ", g.reich.betriebe); await warte(3)
	g.traffic.kaufen("flitzer"); await warte(1); g.reich.erobern("hafen"); g.save_test = true; g.save(); var s1 := [g.money, g.story.idx, g.reich.follower, g.reich.betriebe.size(), g.world.edits.size(), g.traffic.fuhrpark().size()]; g.queue_free(); await warte(.2)
	g = load("res://scenes/main.tscn").instantiate(); g.save_test = true; add_child(g); for i in 600: await get_tree().process_frame; if g.ready_to_play: break
	print("  gelesen ", g.saved.size(), " Einträge"); g.begin(); await laden(); await warte(1); print("  vorher ", s1, " nachher ", [g.money, g.story.idx, g.reich.follower, g.reich.betriebe.size(), g.world.edits.size(), g.traffic.fuhrpark().size()], " Block Kasse ", DB.blocks[g.world.gv(g.reich.betriebe.keys()[0])].key, " Größe KB ", FileAccess.get_file_as_bytes(Main.SAVE).size() / 1024.0)
	RenderingServer.render_loop_enabled = true; await warte(.3); await shot("geladen"); DirAccess.remove_absolute(Main.SAVE)

func sz_touch() -> void:
	await warte(3); await shot("t1"); _waffe("sturmgewehr"); g.player._geladen(); await warte(.5); await shot("t2"); g.traffic.enter(g.traffic.nodes["heiss"]); g.police.report("Test", 2); await warte(1.5); await shot("t3"); g.player.dismount(); g.police._reset(); g.money = 5000
	g.plan.waehle("imbiss"); await warte(.4); await shot("t4"); g.plan.abbrechen()
	for k: String in ["karte", "bauen", "markt", "tasche"]: g.open_phone(k); await warte(.3); await shot("t_" + k)
	g.close_phone(); g.pause(); await warte(.3); await shot("t_pause"); g.resume()
func _mess(s: float) -> float:
	var t := 0.0; var us := 0; var n := 0
	g.quality._script = 0
	while t < s: await get_tree().process_frame; t += get_process_delta_time(); n += 1
	return g.quality._script / 1000.0 / n
func sz_verkehr() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 30
	for o: Vector3 in [Vector3(9.5, 25.02, 9.5), Vector3(-86, 25.02, -86), Vector3(-22, 25.02, 105), Vector3(140, 25.02, -22)]:
		await hin(o); await warte(20); var sp := 0.0; var steht := 0; var ki := g.traffic.cars().filter(func(c: Vehicle) -> bool: return c.ai)
		for c: Vehicle in ki: sp += absf(c.speed); steht += 1 if absf(c.speed) < .3 else 0
		var ms := await _mess(5); print("  ", o, " fahren ", ki.size(), " Tempo ", snappedf(sp / maxi(1, ki.size()), .1), " stehen ", steht, " geparkt ", g.traffic.cars().size() - ki.size(), " Leute ", g.people.all().size(), " Skript ms ", snappedf(ms, .01), " y min ", 0, " Leute fest ", g.people.all().filter(func(p: Person) -> bool: return p.job == "gehen" and p.stuck > .3).size())
	RenderingServer.render_loop_enabled = true; await hin(Vector3(-86, 25.02, -86), .8); await warte(1); await shot("verkehr"); info()
func sz_jagd() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 30; await hin(Vector3(5, 25.02, 5)); var c := Vehicle.neu(g, "sportwagen", "d8332a", Vehicle.lane(Vector2i(0, 0), 0, 0) + Vector3(8, 0, 0), -PI / 2); g.traffic.add_child(c); g.traffic.besitz(c); g.traffic.einsteigen(c); g.police.report("Test", 3); c.dir = 0; c.corner = Vector2i(1, 0); c.speed = 10
	# Der Wagen fährt wie der Verkehr, nur schneller, die Polizei soll dranbleiben
	var nah := 0.0; var n := 0; var t := 0.0; c.set_process(false); c.race = true; var weg: Array[Vector3] = []; var k := Vector2i(1, 0); var d := 0
	for i in 40:
		weg.append(Vehicle.lane(k, d, d)); var o := [0, 1, 2, 3].filter(func(e: int) -> bool: return e != (d ^ 1) and Karte.fahrbar(k + Vehicle.DV[e]))
		if randf() < .5 or not d in o: d = o.pick_random()
		k += Vehicle.DV[d]
	c.way = weg; g.player.process_mode = Node.PROCESS_MODE_DISABLED
	while t < 45 and is_instance_valid(c) and c.way.size() > 1:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; c._drive_ai(dt); if not is_instance_valid(c) or c.is_queued_for_deletion(): print("  Auto weg"); break
		c._view(dt); g.player.body.pos = c.body.pos; g.player.position = c.body.pos; g.world.update_center(c.body.pos)
		var p := g.police.patrol(); if p.size(): nah += p.map(func(q: Vehicle) -> float: return q.body.pos.distance_to(c.body.pos)).min(); n += 1
	print("  Zeit ", snappedf(t, .1), " mittlerer Abstand der nächsten Streife ", nah / maxi(1, n), " Sterne ", g.police.stars, " Schaden ", c.hp if is_instance_valid(c) else -1.0, " Streifen ", g.police.patrol().size())
	g.player.process_mode = Node.PROCESS_MODE_INHERIT; RenderingServer.render_loop_enabled = true
func sz_jobs() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 30; await hin(Vector3(9.5, 25.02, 20)); g.money = 0
	g.jobs.start("kurier"); print("  kurier ", g.jobs.a, g.jobs.b, g.jobs.pay); await hin(g.jobs.a); await warte(1); print("  ", g.jobs.line, " Hinterhalt ", g.jobs._ziele.size()); await hin(g.jobs.b); await warte(1); print("  Geld ", g.money, " cur '", g.jobs.cur, "'")
	g.jobs.start("jagd"); await hin(g.jobs.a + Vector3(6, 0, 6)); await warte(1.5); print("  jagd ", g.jobs.line); _waffe("sturmgewehr"); for i in 10: if g.jobs.cur != "": await _kampf(3)
	print("  Geld ", g.money, " cur '", g.jobs.cur, "' ", g.jobs.line); g.jobs.cancel(); g.police._reset(); await hin(Vector3(9.5, 25.02, 20)); var c := Vehicle.neu(g, "sportwagen", "d8332a", Vehicle.lane(Vector2i(0, 1), 2, 2) + Vector3(0, 0, 10), PI); g.traffic.add_child(c); g.traffic.besitz(c); g.traffic.einsteigen(c)
	g.jobs.start("rennen"); print("  rennen ", g.jobs.points.size(), " Gegner ", g.jobs.rivals.size()); await warte(25); print("  ", g.jobs.line, " ", g.jobs.rivals.map(func(r: Variant) -> String: return "%d übrig, Tempo %.0f" % [r.way.size(), r.speed] if is_instance_valid(r) else "weg")); g.jobs.cancel()
	g.reich.follower = 200; g.player.dismount(); g.money = 3000; g.leibwaechter(); g.leibwaechter(); await warte(2); g.gangs.neu("neon", g.player.pos() + Vector3(9, 0, 0)).wut = 60; await warte(8); print("  Leibwächter ", g.people.all().filter(func(p: Person) -> bool: return p.job == "freund").size(), " Gegner übrig ", g.people.all().filter(func(p: Person) -> bool: return p.job == "gang" and p.tot < 0).size()); RenderingServer.render_loop_enabled = true

func sz_last() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 30
	for o: Vector3 in [Vector3(-22, 25.02, 105), Vector3(9.5, 25.02, 9.5)]:
		await hin(o); await warte(12); print(" ", o, " alles ", snappedf(await _mess(3), .01)); var alle := {"people": g.people, "traffic": g.traffic, "gangs": g.gangs, "police": g.police, "reich": g.reich, "fx": g.fx, "world": g.world, "minimap": g.minimap, "hud": g.hud, "marks": g.marks, "player": g.player, "blobs": g.blobs, "touch": g.touch, "kampf": g.kampf, "main": g}
		for k: String in alle:
			var n: Node = alle[k]; n.set_process(false)
			if k in ["people", "traffic"]: for c in n.get_children(): c.set_process(false)
			print("   ohne ", k, " ", snappedf(await _mess(1.5), .01)); n.set_process(true)
			if k in ["people", "traffic"]: for c in n.get_children(): c.set_process(true)
		for m: Person in g.people.all(): if m.stuck > .3: print("   fest ", m.body.pos, " Ziel ", m.goal, " ", m.job, " Block davor ", DB.blocks[g.world.gv(Vector3i((m.body.pos + Vector3(-sin(m.yaw), 0.3, -cos(m.yaw)) * .6).floor()))].key if g.world.gv(Vector3i((m.body.pos + Vector3(-sin(m.yaw), 0.3, -cos(m.yaw)) * .6).floor())) else "Luft")
	RenderingServer.render_loop_enabled = true
