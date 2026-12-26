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
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; RenderingServer.render_loop_enabled = false; get_viewport().get_texture().get_image().save_png("/tmp/p_%s.png" % n)
func warte(s: float) -> void: var t := 0.0; while t < s: await get_tree().process_frame; t += get_process_delta_time()
func setz(p: Vector3) -> void: g.player.versetzen(p, g.player.yaw)
func hin(p: Vector3, y := 0.0) -> void: g.player.versetzen(p, y); await laden(); await warte(.3)
func info() -> void: var r := RenderingServer; print("  Aufrufe ", r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " Leute ", g.people.all().size(), " Autos ", g.traffic.cars().size())

func sz_start() -> void: await warte(3); await shot("start"); info(); g.player.yaw = 0; await warte(2); await shot("start2")
func sz_autos() -> void:
	await hin(Vector3(9, 25.02, 9), 0); var i := 0
	for k: String in Vehicle.KINDS: var v := Vehicle.neu(g, k, Vehicle.LACK[i % 11], Vector3(-6 + (i % 5) * 4.5, 25.05, -8 - (i / 5) * 9.0), .6); v.rec = {"mine": true}; g.traffic.add_child(v); i += 1
	g.player.yaw = 0; g.player.pitch = -.2; await warte(1.5); await shot("autos"); info()
func sz_leute() -> void:
	await hin(Vector3(9.5, 25.02, 24), 0); var l := [People.VEGA, People.MANNI, People.COP_LOOK, People.SWAT_LOOK, Gangs.WER.hafen.look, Gangs.WER.neon.look, Gangs.WER.villen.look, Gangs.WER.bank.look, Gangs.WER.hafen.bosslook, Gangs.WER.neon.bosslook, Gangs.WER.villen.bosslook, Gangs.WER.bank.bosslook]; var w := ["", "", "pistole", "sturmgewehr", "schlaeger", "mp", "sturmgewehr", "schrotflinte", "schrotflinte", "mp", "sturmgewehr", "raketenwerfer"]
	for i in 12: var p := Person.make(g, Vector3(6.2 + (i % 6) * 1.15, 25.02, 19 - (i / 6) * 2.4), "Test", l[i]); p.job = "freund"; p.gun = w[i]; p.yaw = PI; g.people.add_child(p); p.set_process(false); p._zeige(false); if i % 2: p._zielt = 1; p.pose(0, .4)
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
	st(); print("  Dauer ms ", Time.get_ticks_msec() - t0, " Betriebe ", g.reich.betriebe.size(), " Viertel ", g.reich.viertel); await warte(1); await shot("ende")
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
		"plan_raum_halle": g.versteck.raum_bauen("halle"); await bauzu(); await laden(); await warte(.5)
		"crew": await hin(g.crew.ort("bau") + Vector3(1.4, 0, 0)); await warte(1.5); var m: Person = g.crew.knoten["bau"]; g.people.anreden(m) if g.people.has_method("anreden") else g.crew.reden(m); g.crew.reden(m); print("    Crew ", g.crew.da.keys()); await warte(.5)
		"plan_raum_tiefe": g.versteck.raum_bauen("tiefe"); await bauzu(); await laden(); await warte(.5)
		"lieferung": print("    Trüffel ", g.schmuggel.trueffel); g.schmuggel.liefern("neon", "bau"); g.schmuggel.fahrten[0].falle_bei = -1.0; for i in 60: if g.schmuggel.fahrten.size(): await warte(2)
		"strasse":
			var k := Vector2i(-2 + g.story.n * 2, 3); await hin(g.krieg.mitte(k)); g.reich.spruehen(Vector3i(k.x * 32 + 12, 26, k.y * 32 + 12), Vector3i(0, 0, -1)); await warte(5)
			for i in 12: g.player.hp = 100; for m: Variant in g.krieg.streit.get("leute", []): if is_instance_valid(m): m.treffer(400, g.player.pos(), g.player); await warte(.5)
			print("    Straßen ", g.krieg.meine())
		"abriss": await hin(g.krieg.mitte(Vector2i(-1, 1))); g.stadt.abreissen(Vector2i(-1, 1)); await warte(4)
		"neubau": await _bau("miet", Vector3(-20, 25.02, 42), PI)
		"coup_juwelier", "coup_bank": await _coup(v, "tunnel")
		"coup_bote": await _bote()
		"raid_ok":
			if g.versteck.raub.is_empty(): await hin(Vector3(20, 25.02, 9)); await warte(2)
			_waffe("mp"); g.player.versetzen(Vector3(18, 16.02, 17), -PI * .5); await laden()
			for i in 40:
				if g.versteck.raub.is_empty(): break
				g.player.hp = 100; await warte(2)
				for m: Variant in g.versteck.raub.get("leute", []): if is_instance_valid(m) and m.tot < 0 and m.body.pos.distance_to(g.player.pos()) < 12: m.treffer(60, g.player.pos(), g.player)
			print("    Raub vorbei, Beute ", g.versteck.beute, " gewonnen ", g.versteck.gewonnen)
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
func sammeln() -> void:
	for n: Node in g.fx.get_children(): if n.has_meta("drop"): setz(n.position + Vector3(0, .1, 0)); await warte(.4)
func _coup(z: String, w: String) -> void:
	if g.coups.phase == 0: g.coups.starten(z); print("    gestartet ", g.coups.ziel, " ", g.coups.bereit(z))
	g.player.select(1); g.player._waffe_t = 0
	for i in 3: await hin(g.coups.ort(z, Coups.ZIELE[z].punkte[i][0])); await warte(.6)
	g.coups.plane(w); print("    ", g.coups.zeile()); await laden(); await hin(g.coups.ort(z, Coups.ZIELE[z].punkte[2][0]) + Vector3(2, 0, 0)); await warte(1); var o := Vector3i(Coups.ZIELE[z].k.x * 32, 0, Coups.ZIELE[z].k.y * 32); var ts: Array = []
	for x in 32: for q in 32: for y in range(8, 60): if g.world.gb(o.x + x, y, o.z + q) == 57: ts.append(o + Vector3i(x, y, q))
	for t: Vector3i in ts: g.kampf.explosion(Vector3(t) + Vector3(.5, .5, .5), 1.6, 5, g.player); await warte(.2)
	for t: Vector3i in ts: setz(Vector3(t) + Vector3(.5, .1, .5)); await warte(.7)
	print("    ", g.coups.zeile(), " Säcke in der Tasche ", g.player.inv.count(DB.id("beutesack"))); g.police._reset(); await hin(Vector3(14.5, 16.02, 14.5)); g.versteck.abliefern(); await warte(.5); print("    Beute ", g.versteck.beute)
func _bote() -> void:
	if g.coups.phase == 0: g.coups.starten("bote")
	await hin(Vector3(9.5, 25.02, 40)); await warte(3); var b: Vehicle = g.coups.bote; print("    Bote ", b != null, " ", b.body.pos if b else "", " Abstand ", int(b.body.pos.distance_to(g.player.pos())) if b else 0); var p0: Vector3 = b.body.pos; await warte(4); print("    gefahren ", b.body.pos.distance_to(p0)); await shot("bote")
	await hin(b.body.pos + Vector3(5, 0, 0)); b.schaden(400, g.player); await warte(1); var h: Vector3 = b.body.pos - b.heading() * 3
	for i in 5: setz(h + Vector3(randf_range(-1, 1), .1, randf_range(-1, 1))); await warte(.7)
	print("    ", g.coups.zeile(), " Tasche ", g.player.inv.count(DB.id("beutesack")), " Phase ", g.coups.phase); g.police._reset(); g.player.inv.add(DB.id("beutesack"), 1); await hin(Vector3(14.5, 16.02, 14.5)); g.versteck.abliefern(); await warte(.5); print("    Beute ", g.versteck.beute)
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

func bauzu() -> void: for i in 900: if g.plan.bau.size(): await get_tree().process_frame
func raeume(l: Array = Versteck.RAEUME.keys()) -> void: g.money = maxi(g.money, 60000); for k: String in l: g.versteck.raum_bauen(k); await bauzu(); await laden()
func sz_versteck() -> void:
	g.reich.follower = 6000; await raeume(); print("  Teile ", g.versteck.teile.keys().map(func(k: String) -> String: return "%s %d" % [k, g.versteck.teile[k].size()]), " Stärke ", g.versteck.staerke()); g.player.third = false
	for e: Array in [["v_oben", Vector3(23, 25.02, 17), PI + .7, -.1], ["v_halle", Vector3(28, 16.02, 14), PI * .5 + .2, -.12], ["v_halle2", Vector3(14, 16.02, 15), -PI * .5, -.1], ["v_schlaf", Vector3(18.5, 16.02, 22), PI - .4, -.15], ["v_waffen", Vector3(23.5, 16.02, 22), PI, -.1], ["v_tunnel", Vector3(24.5, 16.02, 28.5), PI, 0], ["v_tiefe", Vector3(28, 9.02, 18), .9, -.1], ["v_panzer", Vector3(17.5, 9.02, 22.5), PI, -.1]]: g.player.versetzen(e[1], e[2]); g.player.pitch = e[3]; await warte(.5); await shot(e[0])
	print("  Tuer ", g.world.gv(Vector3i(28, 16, 20))); g.versteck.tuer(Vector3i(28, 16, 20)); print("  offen ", g.world.gv(Vector3i(28, 17, 20))); await warte(6); print("  zu ", g.world.gv(Vector3i(28, 17, 20)))
func sz_crew() -> void:
	g.reich.follower = 6000; await raeume(["halle", "schlaf", "waffen"]); g.money = 60000
	for k: String in ["bau", "fahrer", "dieb", "wand"]: print("  ", k, " ", g.crew.anheuern(k), " Ort ", g.crew.ort(k))
	g.crew.wechsel("wand"); g.crew.wechsel("fahrer"); g.player.versetzen(Vector3(26, 16.02, 13.6), PI * .6); await warte(2.5); g.player.third = false; g.player.pitch = -.1; await shot("crew1"); print("  da ", g.crew.knoten.keys(), g.crew.knoten.values().map(func(n: Variant) -> Vector3: return n.body.pos)); g.player.third = true
	await hin(Vector3(9.5, 25.02, 9), PI); await warte(2.5); await shot("crew2"); print("  mit ", g.crew.knoten.keys()); g.open_phone("crew"); await warte(.3); await shot("handy_crew"); g.phone.tab = "coups"; g.phone.refresh(); await warte(.3); await shot("handy_coups"); g.phone.tab = "bauen"; g.phone.refresh(); await warte(.3); await shot("handy_bauen"); g.close_phone()
	for i in 6: g.crew._minute()
	print("  Laune ", g.crew.da)
	for k: String in Crew.LEUTE: var o := g.crew.ort(k); await hin(o + Vector3(0, 0, 3)); print("  Treffpunkt ", k, " ", o, " frei ", not g.world.box_hits(o, Person.HW, Person.H), " Boden ", g.world.solid(floori(o.x), 24, floori(o.z)))
func sz_raid() -> void:
	g.reich.follower = 6000; await raeume(["halle", "schlaf", "waffen"]); g.versteck.beute = 20000; g.player.versetzen(Vector3(19, 16.02, 17), -PI * .5); await warte(.5); g.give(DB.id("mp"), 1); g.versteck.ueberfall("hafen", 3); var t0 := Time.get_ticks_msec(); var z := 0.0
	while g.versteck.raub.size() and z < 200:
		await warte(4); z += 4; var r: Dictionary = g.versteck.raub
		g.player.hp = 100
		if r.size(): print("  t", int(z), " ", g.zeile(), " Feld ", g.versteck.feld and g.versteck.feld.fertig, " ", r.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0).map(func(m: Variant) -> Vector3i: return Vector3i(m.body.pos.floor())))
		if int(z) in [12, 24]: await shot("raid%d" % int(z))
	print("  Beute ", g.versteck.beute, " gewonnen ", g.versteck.gewonnen, " Schaden ", g.versteck._schaden.size())

func sz_coup() -> void:
	g.reich.follower = 6000; await raeume(["halle"]); g.give(DB.id("dynamit"), 12); g.give(DB.id("mp"), 1); g.money = 90000
	for z: String in (OS.get_environment("Z").split(",") if OS.has_environment("Z") else PackedStringArray(["juwelier", "casino", "bank", "frachter"])): for w: String in Coups.WEGE:
		if g.coups.phase: g.coups.abbrechen()
		g.versteck.beute = 0; g.world.frisch(Coups.ZIELE[z].k); g.coups.ruhe.clear(); g.player.outfit = 0; g.player.select(1); g.player._waffe_t = 0; g.police._reset(); g.player.hp = 100; g.coups.starten(z); if g.coups.ziel == "": print(z, " geht nicht: ", g.coups.bereit(z)); continue
		if g.coups.gesehen.size() < 3:
			for i in 3: var p := g.coups.ort(z, Coups.ZIELE[z].punkte[i][0]); await hin(p); await warte(.6); print("  ", z, " Punkt ", i, " frei ", not g.world.box_hits(p, Person.HW, 1.7), " Boden ", g.world.gb(floori(p.x), 24, floori(p.z)), " gesehen ", g.coups.gesehen.size()); g.player.yaw = atan2(p.x - g.coups.mitte(z).x, p.z - g.coups.mitte(z).z); await warte(.3); await shot("%s_%d" % [z, i])
		if not g.coups.geht(w): continue
		g.coups.gesehen = {0: 1, 1: 1, 2: 1}; g.coups.plane(w); await laden(); await hin(g.coups.ort(z, Coups.ZIELE[z].punkte[0][0])); await warte(1); print("  ", z, "/", w, " Phase ", g.coups.phase, " Wachen ", g.coups.wachen.size(), " Zeile ", g.coups.zeile())
		var o := Vector3i(Coups.ZIELE[z].k.x * 32, 0, Coups.ZIELE[z].k.y * 32); var ts: Array = []
		for x in 32: for q in 32: for y in range(8, 60): if g.world.gb(o.x + x, y, o.z + q) == 57: ts.append(o + Vector3i(x, y, q))
		print("   Tresore ", ts.size(), " ", ts)
		if ts.is_empty(): print('   KEINE TRESORE'); continue
		var f := Wegfeld.new(g.world, ts[0]); while not f.rechne(50000): pass
		var c := Vector3i(g.coups.ort(z, Coups.ZIELE[z].punkte[2 if w == "tunnel" and z != "frachter" else 0][0]).floor()); var be := 1 << 28; for x in range(-4, 5): for q in range(-4, 5): be = mini(be, f.wert(c + Vector3i(x, 0, q)))
		print("   ", z, "/", w, " Weg von draußen: ", be if be < 9999 else "ZU"); if ts.is_empty(): continue
		if w == "tunnel" or z == "juwelier":
			var fr := Vector3(ts[0]) + Vector3(.5, 0, .5); for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(2, 0, 0), Vector3(0, 0, -2)]: if not g.world.box_hits(fr + d + Vector3(0, .02, 0), .3, 1.75): g.player.versetzen(fr + d, atan2(d.x, d.z)); break
			g.player.pitch = -.3; g.player.third = false; await warte(.4); await shot("%s_%s" % [z, w]); g.player.third = true
		for t: Vector3i in ts.slice(0, Coups.ZIELE[z].saecke): g.kampf.explosion(Vector3(t) + Vector3(.5, .5, .5), 1.6, 5, g.player)
		await warte(.6); print("   danach ", g.coups.zeile(), " Säcke ", g.coups.saecke, " Alarm ", g.coups.alarm, " Phase ", g.coups.phase, " Tasche ", g.player.inv.count(DB.id("beutesack")))
		if g.coups.phase == 3: g.give(DB.id("beutesack"), g.coups.saecke); var b0 := g.versteck.beute; g.versteck.abliefern(); print("   Beute +", g.versteck.beute - b0, " Phase ", g.coups.phase); g.coups._frisch(z); await laden()
func sz_altstand() -> void:
	# Stand aus Version 1: 12 Schritte erledigt, danach kommen die neuen Schritte dazwischen
	for i in [0, 3, 7, 12, 17, 24]: g.story.laden({"q": i, "qn": 0}); print("  alt ", i, " -> ", g.story.idx, " ", g.story.jetzt().get("t", "ENDE"))
	g.story.laden({"q": 4, "qn": 0}); await raeume(["halle"]); g.crew.anheuern("bau"); g.versteck.beute = 777; g.versteck.verdacht = 33; g.coups.gelaufen = {"bank": 2}; g.save_test = true; g.save(); var a := [g.story.idx, g.versteck.teile.beutetresor.size(), g.crew.da.size()]
	var s: Dictionary = g._read(); g.versteck.beute = 0; g.crew.da = {}; g.coups.gelaufen = {}; g.story.idx = 0; g.saved = s; g._apply_save(); print("  gespeichert ", a, " geladen ", [g.story.idx, g.versteck.teile.beutetresor.size(), g.crew.da.size()], " ", g.versteck.beute, " ", g.versteck.verdacht, " ", g.coups.gelaufen)
func sz_boot() -> void:
	await hin(Vector3(198.5, 25.02, 47.5), -PI * .5); await warte(1); await shot("steg"); var b: Vehicle = g.traffic.nodes.get("boot"); print("  Boot ", b != null, " ", b.body.pos if b else ""); b.rec["mine"] = true; g.traffic.enter(b); g.money = 5000; await warte(.5); print("  sitzt ", g.player.riding == b, " ", b.body.pos)
	b.yaw = -PI / 2; g.player.yaw = b.yaw; Input.action_press("fwd"); await warte(1.2); Input.action_press("right"); await warte(1.1); Input.action_release("right"); print("  Tempo ", b.speed, " ", b.body.pos, " Wand ", b.body.hit_wall); await shot("boot"); await warte(2); await shot("boot2"); print("  Tempo ", b.speed, " ", b.body.pos, " hp ", b.hp); Input.action_release("fwd"); await warte(1)
	await raeume(["halle", "tiefe"]); g.schmuggel.see_los(); print("  Boje ", g.schmuggel.fang); b.body.pos = g.schmuggel.fang.pos + Vector3(0, 0, 12); g.player.body.pos = b.body.pos; b.speed = 0; await laden(); await warte(1); await shot("boje"); b.body.pos = g.schmuggel.fang.pos + Vector3(0, 0, 4); await warte(1.5); print("  an Bord ", g.schmuggel.fang, " Kutter ", g.traffic.cars().filter(func(c: Vehicle) -> bool: return c.has_meta("jagd")).map(func(c: Vehicle) -> Vector3: return c.body.pos)); await warte(3); await shot("kutter"); print("  Leben ", g.player.hp, " Kutter ", g.traffic.cars().filter(func(c: Vehicle) -> bool: return c.has_meta("jagd")).map(func(c: Vehicle) -> Vector3: return c.body.pos))
	b.body.pos = Vector3(206, 22.7, 52); b.speed = 0; await laden(); await warte(1); print("  Käse ", g.schmuggel.kaese, " ", g.schmuggel.fang); g.player.dismount(); await warte(.5); print("  steht ", g.player.pos())
func sz_handel() -> void:
	g.reich.follower = 6000; g.player.hp = 100; await raeume(["halle", "schlaf", "waffen", "tunnel", "tiefe"]); g.money = 30000; g.crew.anheuern("bau"); g.crew.anheuern("fahrer"); var h := g.schmuggel; h.trueffel = 30; print("  Platz ", h.platz())
	g.world.set_block(Vector3i(180, 17, 37), 0); await hin(Vector3(180.5, 17.02, 37.5)); g.world.set_block(Vector3i(181, 17, 36), DB.id("tunneltor")); var t0 := Time.get_ticks_msec(); await hin(Vector3(9.5, 25.02, 9))
	for i in 900: if h.tor.y < 0: await get_tree().process_frame
	print("  Tunnel ", h.tor, " in Bildern, ms ", Time.get_ticks_msec() - t0); var k0 := h.kaese; await warte(22); print("  Käse ", k0, " -> ", h.kaese, " Trüffel ", h.trueffel)
	h.liefern("neon", "fahrer"); h.fahrten[0].falle_bei = -1.0; for i in 16:
		await warte(2)
		if h.fahrten.is_empty(): break
		if i % 3 == 0: var f: Dictionary = h.fahrten[0]; print("   weit ", int(f.weit), "/", f.lang, " Wagen ", f.node != null, " Rest ", f.way.size(), " ", Vector3i(f.pos)); if f.node: g.player.versetzen(f.node.body.pos + Vector3(-5, 0, 6), 0); await shot("laster")
	for i in 60: if h.fahrten.size(): await warte(2)
	print("  geliefert ", h.gesamt, " Geld ", g.money, " Fahrer ", g.crew.da.fahrer.job)
	h.liefern("villen", "fahrer"); h.fahrten[0].falle_bei = 60.0; await warte(9); var f2: Dictionary = h.fahrten[0]; print("  Überfall ", f2.halt, " ", f2.pos); await hin(f2.pos + Vector3(4, 0, 14)); await warte(1.5); print("   Gegner ", f2.leute.size()); await shot("hinterhalt"); for m: Variant in f2.leute: m.treffer(300, g.player.pos(), g.player)
	await warte(1); print("   danach halt ", f2.halt, " Zeile ", h.zeile())
	h.liefern("kiez", ""); await hin(Vector3(20, 25.02, 9)); await warte(1); var c: Vehicle = g.traffic.nodes.get("lieferwagen"); print("  Lieferwagen ", c != null); g.traffic.enter(c); await warte(.5); await shot("selbst"); var z: Vector3 = h.fahrten[-1].zielort; c.body.pos = z; g.player.body.pos = z; await laden(); await warte(1.5); print("  selbst: ", h.gesamt, " Geld ", g.money)
	h.bestellen(); g.open_phone("handel"); await warte(.3); await shot("handy_handel"); g.close_phone(); for i in 60: if h.fahrten.any(func(q: Dictionary) -> bool: return q.rein): await warte(2)
	print("  Bestellung: Käse ", h.kaese)
func sz_krieg() -> void:
	g.story.idx = g.story.schritt("strasse"); g.reich.erobern("kiez"); g.reich.erobern("hafen"); g.reich.follower = 5000; g.money = 60000; _waffe("mp"); var w := g.krieg; print("  Straßen ", w.zahl("ich"), " ", w.zahl("neon"), " ", w.zahl("villen"), " ", w.zahl("bank"))
	var k := Vector2i(-2, 3); await hin(w.mitte(k)); g.reich.spruehen(Vector3i(k.x * 32 + 12, 26, k.y * 32 + 12), Vector3i(0, 0, -1)); print("  Streit ", w.streit.get("von", "-")); await warte(5); print("  Gegner ", w.streit.leute.size(), " ", w.zeile()); await shot("strasse")
	for i in 6: g.player.hp = 100; for m: Variant in w.streit.get("leute", []): if is_instance_valid(m): m.treffer(400, g.player.pos(), g.player); await warte(.5)
	await warte(1); print("  Besitzer ", w.besitzer(k), " Schwäche ", w.schwaeche("neon"), " Ertrag ", w.ertrag(), " Bezug ", w.bezug)
	w.schenken("neon"); w.schenken("neon"); w.schenken("neon"); w.verbuenden("neon"); print("  Bund ", w.bund); await hin(g.gangs.mitte("neon") + Vector3(0, 0, -7)); await warte(2); print("  verbündet: wütend ", g.people.all().filter(func(m: Person) -> bool: return m.job == "gang" and m.wut > 0).size()); g.open_phone("reich"); g.phone.scroll.scroll_vertical = 200; await warte(.2); g.phone.scroll.scroll_vertical = 260; await shot("handy_reich"); g.phone.tab = "karte"; g.phone.refresh(); await warte(.2); await shot("handy_karte"); g.close_phone(); w.kuendigen("neon")
	await hin(w.mitte(Vector2i(-3, -1))); w._turm_neu(); for i in 12: if w.tuerme.is_empty(): w._turm_neu()
	print("  Türme ", w.tuerme); if w.tuerme.size():
		var t: Vector3 = w.tuerme.values()[0].pos; var fr := Vector3.ZERO; for i in 24: var q := t + Vector3(1.5, .05, 1.5) + Vector3(cos(i * .26), 0, sin(i * .26)) * 11; if not g.world.box_hits(q, .4, 1.8) and g.world.solid(floori(q.x), 24, floori(q.z)) and g.world.sees(q + Vector3(0, 1.6, 0), t + Vector3(1.5, 4, 1.5)): fr = q
		await hin(fr, atan2(fr.x - t.x - 1.5, fr.z - t.z - 1.5)); g.player.pitch = .2; await warte(3); await shot("turm"); print("  Turmwachen ", w._wachen.values()[0].map(func(m: Variant) -> Vector3: return m.body.pos) if w._wachen.size() else "keine"); for l: Array in w._wachen.values(): for m: Variant in l: m.treffer(400, g.player.pos(), g.player)
	await warte(2); print("  nach Turm: Straßen ", w.meine()); w._angriff(); print("  Angriff ", w.streit.get("k", "-"), " ", w.zeile()); w.streit.zeit = .5; await warte(1.5); print("  verloren ", w.streit, " ", w.grund)
func sz_bosse() -> void:
	g.reich.follower = 9000; _waffe("sturmgewehr"); g.player.panzer = 100
	for v: String in (OS.get_environment("B").split(",") if OS.has_environment("B") else PackedStringArray(["hafen", "neon", "villen", "bank"])):
		var at := g.gangs.ort(v, Gangs.WER[v].bossort); await hin(at + Vector3(0, .1, -5) if v != "bank" else at + Vector3(-4, .1, 0)); await warte(1.5); var b: Person = null
		for m: Person in g.people.all(): if m.boss: b = m
		if b == null: print("  ", v, " kein Boss"); continue
		b.wut = 99; await warte(.3); var n := 0
		while is_instance_valid(b) and b.tot < 0 and n < 60:
			g.player.hp = 100; if v == "villen" and n == 4: print("   Generatoren ", g.krieg._gen.keys()); await shot("feld"); for z: Vector3i in g.krieg._gen.keys(): g.kampf.explosion(Vector3(z) + Vector3(.5, .5, .5), 1.8, 40, g.player)
			b.treffer(18, g.player.pos(), g.player); n += 1; await warte(.15); if v == "hafen": print("     hp ", int(g.player.hp), " pz ", int(g.player.panzer), " ", Vector3i(g.player.pos()), " boss ", b.tot if is_instance_valid(b) else "weg")
		print("  ", v, " Treffer ", n, " frei ", g.gangs.frei.has(v), " Zeile ", g.zeile(), " Gegner ", g.people.all().filter(func(m: Person) -> bool: return m.job == "gang" and m.tot < 0).size())
		if v == "neon":
			var s: Dictionary = g.krieg._boss.neon
			for i in 8: await warte(1); if s.get("flucht") is Vehicle and is_instance_valid(s.flucht): print("    Wagen ", s.flucht.body.pos, " ", int(s.flucht.speed)); if i == 2: await hin(s.flucht.body.pos + Vector3(3, 0, 5)); await shot("lametta")
			if is_instance_valid(s.flucht): s.flucht.schaden(140, g.player)
			await warte(2); print("    da ", s.has("da"), " warte ", s.get("warte")); if s.has("warte"): await hin(s.warte + Vector3(3, 0, 3)); await warte(1.5)
			if s.has("da"): s.da.treffer(999, g.player.pos(), g.player); await warte(.3)
			print("    frei ", g.gangs.frei)
func sz_viertel() -> void:
	g.story.idx = g.story.schritt("strasse"); g.reich.erobern("kiez"); g.reich.follower = 9000; g.money = 400000; g.reich.nachbar = true; var k := Vector2i(-1, 1); print("  darf ", g.stadt.darf(k), " ", Karte.ch(k)); await hin(g.krieg.mitte(k)); g.player.yaw = -PI * .75; await shot("ab1"); var t0 := Time.get_ticks_msec(); g.stadt.abreissen(k); await warte(2.6); await shot("ab2"); await warte(3); await laden(); await shot("ab3"); print("  leer ", g.world.leer, " Block ", g.world.gb(k.x * 32 + 20, 25, k.y * 32 + 20), " Boden ", g.world.gb(k.x * 32 + 20, 24, k.y * 32 + 20), " ", g.stadt.darf(k))
	var o := Vector3i(k.x * 32, 24, k.y * 32); var i := 0
	for p: String in ["miet", "park", "villa", "hotel", "turm", "mauer"]:
		for v: Vector3i in g.world.placed.keys(): if Vector2i(v.x >> 5, v.z >> 5) == k and v.y >= 24: g.world.set_block(v, 0, false)
		g.world.raeumen(k); g.reich.betriebe.clear(); g.plan.wahl = p; g.plan.dreh = 2; g.plan.ort = o + Vector3i(14, 0, 14); g.plan.ok = true; g.plan.setzen(); await bauzu(); await laden(); g.player.third = false; g.player.versetzen(Vector3(o) + Vector3(9.0, 1.02 + 1, 6.0), -PI * .75 + .15); g.player.body.pos.y = 25.02; g.player.pitch = .12; await warte(.7); await shot("b_" + p); print("  ", p, " ", g.reich.betriebe.values(), " bau ", g.stadt.bau.size())
	g.stadt.merken(); print("  eigen ", g.stadt.eigen.map(func(e: Dictionary) -> Array: return [e.name, e.g, e.preis, e.n])); g.plan.waehle("0"); await warte(.3); print("  Plan eigen ok ", g.plan.ok, " ", g.plan.warum); g.plan.abbrechen()
	for j in 40: g.stadt._t = 0; await get_tree().process_frame
	print("  Laune ", g.stadt.laune.kiez, " ", g.stadt.satz("kiez")); g.player.third = true; g.open_phone("reich"); await warte(.2); await shot("handy_reich2"); g.close_phone()
func sz_leben() -> void:
	var l := g.leben; g.story.idx = 9; g.reich.follower = 3000; g.money = 90000; await hin(Vector3(9.5, 25.02, 40), 0)
	for w: String in ["wolken", "gewitter", "nebel"]: l.wetter = w; l._w_t = 999; l.grau = Leben.WETTER[w].grau; l.regen = Leben.WETTER[w].regen; l.nebel = Leben.WETTER[w].nebel; l.nass = 1; await warte(1); await shot("w_" + w)
	l.wetter = "klar"; l.grau = 0; l.regen = 0; l.nebel = 0; await warte(.5)
	l._kiste_los(); print("  Kiste ", l.kiste.get("pos")); l.kiste.y = 40.0; await hin(l.kiste.pos + Vector3(4.5, 0, 14)); g.player.yaw = .2; g.player.pitch = .25; await warte(1); await shot("kiste"); l.kiste.y = 26.0; await warte(1.5); print("  unten ", l.kiste.has("unten"), " Gegner ", l.kiste.leute.size()); for m: Variant in l.kiste.leute: m.queue_free()
	setz(l.kiste.pos); await warte(.6); print("  danach ", l.kiste, " ", g.fx.get_children().size()); g.player.hp = 100
	await hin(Vector3(9.5, 25.02, 40), 0)
	for e: String in ["dieb", "schiesserei", "konzert", "fluchtauto"]:
		l.ereignis = {}
		for i in 6: if l.ereignis.is_empty(): l._zufall(e)
		print("  ", e, " ", l.ereignis.keys()); await warte(3); g.player.hp = 100; if e == "konzert" and l.ereignis.has("pos"): await hin(l.ereignis.pos); await warte(6); await shot("konzert")
	l.ereignis = {}; var y := g.world.top_y(20, 20); await hin(Vector3(20.5, y + 1.05, 24.5)); await warte(1); print("  Taube ", l._tn.keys(), " Dach ", y); g.player.yaw = 0; g.player.pitch = -.3; await shot("taube"); setz(l._tn[0].position + Vector3(0, .1, 0)); await warte(.5); print("  gefangen ", l.tauben)
	for k: String in Leben.GESCH:
		await hin(l.ort(k) + Vector3(1.5, 0, 0)); await warte(1); var n: Variant = l._nn.get(k)
		if n == null: print("  ", k, " fehlt"); continue
		l.reden(n)
		for i in 30:
			var s := l.schritt(k); if s.is_empty(): break
			if s.has("geh"): await hin(s.geh); print("    Ort frei ", not g.world.box_hits(s.geh, .3, 1.7)); await warte(.7)
			elif s.has("bring"): g.give(DB.id(s.bring), s.n); await hin(l.ort(k) + Vector3(1.5, 0, 0)); await warte(1); l.reden(l._nn[k])
			elif s.has("e"): Bus.quest_event.emit(s.e, 1); await get_tree().process_frame
			elif s.has("jagd"):
				await warte(.5)
				for m: Variant in l.stand[k][2]: if is_instance_valid(m): m.treffer(999, g.player.pos(), g.player)
				await warte(.8)
			else: await warte(.3)
		print("  ", k, " fertig ", l.fertig(k), " ", l.stand[k])
	g.traffic.kaufen("sportwagen", true); await warte(.6); var v: Vehicle = null; for c: Vehicle in g.traffic.cars(): if c.rec.get("gekauft", false): v = c
	g.crew.da["fahrer"] = {"laune": 60.0, "xp": 0, "job": "wache", "weh": 0.0}; g.traffic.enter(v); await warte(.3); for k: String in ["motor", "motor", "motor", "reifen", "panzer", "nitro", "neon", "neon"]: l.tunen(k)
	print("  Tuning ", v.rec.tuning, " hp ", v.hp); v.body.pos = Vector3(-20, 25.1, 165); v.yaw = PI / 2; g.player.yaw = PI / 2; g.player.body.pos = v.body.pos; await laden(); Input.action_press("fwd"); await warte(3); var t1 := v.speed; Input.action_press("run"); await warte(1.5); print("  Tempo ", t1, " mit Nitro ", v.speed, " Rest ", v.nitro); g.sky.t = .8; await shot("nitro"); Input.action_release("fwd"); Input.action_release("run"); g.open_phone("autos"); await warte(.3); await shot("handy_tuning"); g.phone.tab = "coups"; g.phone.refresh(); await warte(.2); g.phone.scroll.scroll_vertical = 9999; await warte(.2); await shot("handy_gesch"); g.close_phone()
func sz_allesspeichern() -> void:
	g.save_test = true; g.reich.follower = 5000; await raeume(["halle", "tiefe"]); g.schmuggel.kaese = 7; g.schmuggel.trueffel = 9; g.krieg.nimm(Vector2i(-2, 3)); g.krieg.bezug.villen = 44.0; g.krieg.bund["neon"] = true; g.reich.erobern("kiez"); g.stadt.bau.append({"k": "park", "pos": Vector3i(1, 2, 3)}); g.world.raeumen(Vector2i(-1, 1)); g.leben.tauben[3] = true; g.leben.stand["egon"] = [0, 2]; g.leben.wetter = "regen"; g.crew.anheuern("bau"); g.stadt.eigen.append({"name": "X", "g": Vector3i(2, 2, 2), "t": {Vector3i.ZERO: 16}, "preis": 100, "n": 1}); g.save(); var kb := FileAccess.get_file_as_bytes(Main.SAVE).size() / 1024.0; g.queue_free(); await warte(.2)
	g = load("res://scenes/main.tscn").instantiate(); g.save_test = true; add_child(g); for i in 600: await get_tree().process_frame; if g.ready_to_play: break
	g.begin(); await laden(); await warte(1); print("  Käse ", g.schmuggel.kaese, "/", g.schmuggel.trueffel, " Räume ", g.versteck.fertig.keys(), " Tresor ", g.versteck.teile.beutetresor.size(), " Straße ", g.krieg.grund, " Bezug ", g.krieg.bezug, " Bund ", g.krieg.bund, " Park ", g.stadt.bau.size(), " leer ", g.world.leer, " Tauben ", g.leben.tauben, " Geschichten ", g.leben.stand, " Wetter ", g.leben.wetter, " Crew ", g.crew.da.keys(), " Eigen ", g.stadt.eigen.size(), " KB ", kb); await hin(g.krieg.mitte(Vector2i(-1, 1))); print("  Grundstück leer: ", g.world.gb(-32 + 20, 26, 32 + 20) == 0); DirAccess.remove_absolute(Main.SAVE)
func sz_handyseiten() -> void:
	g.reich.follower = 6000; await raeume(["halle", "schlaf", "tiefe"]); g.money = 50000; for k: String in ["bau", "fahrer"]: g.crew.anheuern(k)
	g.story.idx = 20; for t: String in ["bauen", "crew", "coups", "handel", "reich", "autos", "tasche", "karte"]: g.open_phone(t); await warte(.3); await shot("h_" + t); g.close_phone()
	g.coups.starten("juwelier"); g.coups.gesehen = {0: 1, 1: 1, 2: 1}; g.open_phone("coups"); await warte(.3); await shot("h_plan"); g.close_phone(); await warte(.5); await shot("h_spiel"); info()
## Figuren aus der Nähe, in allen Haltungen
func sz_figur() -> void:
	g.story.idx = 9; g.player.third = true; g.player.pitch = -.12
	for e: Array in [["zaun", Vector3(9.6, 25.02, 24), 0.0], ["wand", Vector3(-22, 25.02, 9.6), PI * .5], ["wand2", Vector3(-22, 25.02, 9.65), -PI * .5], ["ecke", Vector3(-22, 25.02, 9.65), 0.0], ["gasse", Vector3(5, 25.02, 40), 2.4]]: await hin(e[1], e[2]); await warte(.8); await shot("f_" + e[0]); print("  ", e[0], " Abstand ", g.player._foot_d, " Schulter ", g.player._schulter, " sichtbar ", g.player.figure.visible)
	await hin(Vector3(5, 25.02, 40), 0); for c: Vehicle in g.traffic.cars(): c.queue_free()
	Input.action_press("fwd"); await warte(.7); await shot("f_geh"); Input.action_press("run"); await warte(.6); await shot("f_renn"); Input.action_press("jump"); await warte(.22); await shot("f_sprung"); Input.action_release("jump"); Input.action_release("run"); Input.action_release("fwd"); await hin(Vector3(5, 25.02, 40), 0); await warte(.4); g.player._swing = .8; await get_tree().process_frame; await shot("f_schlag")
	for w: String in ["pistole", "sturmgewehr"]: _waffe(w); g.player._waffe_t = 2; await warte(.6); g.player._waffe_t = 2; await shot("f_" + w)
	Input.action_press("right"); g.player._waffe_t = 3; await warte(.6); await shot("f_seit"); Input.action_release("right"); g.give(DB.id("ziegel"), 5); for i in 9: if g.player.inv.slots[i][0] == DB.id("ziegel"): g.player.select(i)
	await warte(2.6); await shot("f_block"); g.player.third = false; await warte(.4); await shot("f_ich"); g.player.select(7); await warte(.3); await shot("f_ich2"); g.player.third = true
	var v := Vehicle.neu(g, "motorrad", "d8332a", Vector3(5, 25.05, 32), .6); v.rec = {"mine": true}; g.traffic.add_child(v); await warte(.3); g.traffic.enter(v); await warte(.8); await shot("f_moto")
	# Wie stark springen die Beinwinkel von Bild zu Bild beim Beschleunigen?
	g.player.dismount(); await hin(Vector3(5, 25.02, 60), 0); var mx := 0.0; var alt := 0.0; Input.action_press("fwd")
	for i in 90: await get_tree().process_frame; var w: float = g.player.figure.fig.v[0]; mx = maxf(mx, absf(w - alt)); alt = w; if i == 30: Input.action_press("run"); if i == 60: Input.action_release("run")
	Input.action_release("fwd"); print("  größter Beinsprung je Bild ", mx)
var kam: Camera3D
func blick(p: Vector3, z: Vector3, f := 40.0) -> void:
	if not kam: kam = Camera3D.new(); add_child(kam)
	kam.fov = f; kam.position = p; kam.look_at(z); kam.make_current()
func sz_studio() -> void:
	await hin(Vector3(5, 25.02, 176), 0); g.hud.visible = false; g.player.third = true; g.sky.t = .3; g.sky.apply(); for c: Vehicle in g.traffic.cars(): c.queue_free()
	for m: Person in g.people.all(): m.queue_free()
	g.people.set_process(false); g.traffic.set_process(false); var o := Vector3(-24, 25.02, 165); g.player.versetzen(o + Vector3(0, 0, 14), 0); await laden()
	var l: Array = [g.player.style(), People.VEGA, People.MANNI, Crew.LEUTE.wand.look, Crew.LEUTE.hack.look, Crew.LEUTE.bumm.look, Crew.LEUTE.schuss.look, Gangs.WER.neon.bosslook, Gangs.WER.bank.bosslook, People.COP_LOOK, Gangs.WER.hafen.look, {}, {}, {}, {}, {}]; var ps: Array = []
	for i in l.size(): var p := Person.make(g, o + Vector3((i % 8) * .98 - 3.4, 0, -(i / 8) * 1.6), "x", l[i]); p.job = "stehen"; p.yaw = PI; g.people.add_child(p); p.set_process(false); ps.append(p); p.rotation.y = PI; for k in 30: p.pose(0, .033); p.position = p.body.pos
	blick(o + Vector3(0, 1.5, 5.4), o + Vector3(0, .85, 0), 60); await shot("s_reihe"); blick(o + Vector3(-1.9, 1.5, 2.6), o + Vector3(-1.9, 1.0, 0), 44); await shot("s_nah"); blick(o + Vector3(-3.4, 1.1, -5.6), o + Vector3(-1.0, .85, -1), 48); await shot("s_hinten")
	for p: Person in ps: p.queue_free()
	var h: Array = [["steh", {}, "", 0.0], ["geh", {}, "", 1.7], ["renn", {}, "", 6.2], ["spring", {"boden": false, "vy": 4.0}, "", 3.0], ["pistole", {"zielt": true}, "pistole", 0.0], ["gewehr", {"zielt": true}, "sturmgewehr", 0.0], ["traegt", {}, "sturmgewehr", 1.7], ["schlag", {"s": .6}, "schlaeger", 0.0], ["ruf", {"ruf": true}, "", 0.0], ["tanz", {"tanz": true}, "", 0.0], ["haende", {"haende": true}, "", 0.0], ["redet", {"redet": true}, "", 0.0], ["seit", {"zielt": true, "winkel": 1.2}, "mp", 3.0], ["faellt", {"faellt": true}, "", 0.0], ["sitzt", {"sitzt": true}, "", 0.0], ["nass", {"nass": true}, "", 1.5]]
	ps = []
	for i in h.size():
		var p := Person.make(g, o + Vector3((i % 8) * 1.15 - 4, 0, -(i / 8) * 2.4), "x", l[(i * 3) % 11]); p.job = "stehen"; p.gun = h[i][2]; g.people.add_child(p); p.set_process(false); ps.append(p); p.position = p.body.pos; p.rotation.y = PI * .75
		if h[i][1].has("s"): p.fig.schlag = h[i][1].s
		for k in 44: p.pose(h[i][3], .033, h[i][1])
	blick(o + Vector3(0, 2.3, 6.2), o + Vector3(0, .8, -.8), 62); await shot("s_posen"); for p: Person in ps: p.rotation.y = PI * .5
	await shot("s_posen2"); for p: Person in ps: p.queue_free()
	var bi: Array = []; var p := Person.make(g, o, "x", g.player.style()); p.job = "stehen"; g.people.add_child(p); p.set_process(false); p.position = p.body.pos; p.rotation.y = PI * .5; blick(o + Vector3(0, 1.0, 3.2), o + Vector3(0, .9, 0), 46)
	for i in 6:
		for k in 3: p.pose(6.2, .033)
		await shot("s_lauf%d" % i)
	blick(o + Vector3(1.6, 1.5, -2.6), o + Vector3(0, .95, 0), 40); p.rotation.y = PI; for k in 30: p.pose(0, .033)
	await shot("s_ruecken"); p.queue_free(); var v := Vehicle.neu(g, "motorrad", "d8332a", o, PI * .6); v.ai = true; g.traffic.add_child(v); v.set_process(false); v._view(.1); blick(o + Vector3(0, 1.3, 3.4), o + Vector3(0, .85, 0), 44); await shot("s_moto")
	v.queue_free(); for i in 8: var q := Person.make(g, o + Vector3(i * .98 - 3.4, 0, 0), "x"); q.job = "stehen"; g.people.add_child(q); q.set_process(false); q.position = q.body.pos; q.rotation.y = PI; q.pose(0, .4)
	blick(o + Vector3(0, 1.5, 5.4), o + Vector3(0, .85, 0), 60); await shot("s_leute"); g.hud.visible = true
	g.player.cam.make_current()

func sz_echt() -> void:
	g.story.idx = 9; g.player.third = true; g.player.pitch = -.12; await hin(Vector3(5, 25.02, 40), 0); RenderingServer.render_loop_enabled = true; Input.action_press("fwd")
	for i in 9:
		for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/p_e%d.png" % i); print("  ab ", (g.player.figure.position - g.player.body.pos as Vector3).length())
	Input.action_release("fwd")
## Welche Skripte kosten wie viel? Ruft jedes _process selbst auf und stoppt die Zeit
var _pz: Dictionary = {}
func _sammle(n: Node, o: Array) -> void:
	for c: Node in n.get_children(): _sammle(c, o)
	if n.get_script() and n != self and (n.is_processing() or n.has_meta("pz")): o.append(n)
func profil(sek: float, name: String) -> void:
	_pz.clear(); var ges := PackedFloat32Array(); var spitzen: Dictionary = {}; var n := int(sek * 30)
	for i in n:
		var l: Array = []; _sammle(g, l); l.sort_custom(func(a: Node, b: Node) -> bool: return a.process_priority < b.process_priority)
		var t0 := Time.get_ticks_usec(); var mx := 0; var wer := ""
		for q: Variant in l:
			if not is_instance_valid(q) or q.is_queued_for_deletion(): continue
			if not q.has_meta("pz"): q.set_meta("pz", true); q.set_process(false)
			var t := Time.get_ticks_usec(); q._process(1.0 / 30); var d := Time.get_ticks_usec() - t; var k: String = q.get_script().resource_path.get_file()
			if k == "": k = "inner"
			var e: Array = _pz.get_or_add(k, [0, 0, 0]); e[0] += d; e[1] = maxi(e[1], d); e[2] += 1
			if d > mx: mx = d; wer = k
		var g2 := (Time.get_ticks_usec() - t0) / 1000.0; ges.append(g2)
		if g2 > 9: spitzen[wer] = spitzen.get(wer, 0) + 1
		await get_tree().process_frame
	ges.sort(); print("== ", name, "  Mittel ", snappedf(Array(ges).reduce(func(a: float, b: float) -> float: return a + b, 0.0) / n, .01), "  p50 ", snappedf(ges[n / 2], .01), " p95 ", snappedf(ges[int(n * .95)], .01), " max ", snappedf(ges[-1], .01), " Spitzen ", spitzen)
	var ks := _pz.keys(); ks.sort_custom(func(a: String, b: String) -> bool: return _pz[a][0] > _pz[b][0])
	for k: String in ks.slice(0, 9): print("     %-14s %.2f ms/Bild  max %.1f  Aufrufe %.1f" % [k, _pz[k][0] / 1000.0 / n, _pz[k][1] / 1000.0, float(_pz[k][2]) / n])
	for q: Node in g.find_children("*", "", true, false): if q.has_meta("pz"): q.remove_meta("pz"); q.set_process(true)
func sz_profil() -> void:
	g.story.idx = 20; g.reich.follower = 6000; for v: String in ["kiez", "hafen", "neon"]: g.reich.erobern(v)
	await hin(Vector3(9.5, 25.02, 9.5), 0); await warte(4); await profil(8, "zu Fuss im Kiez"); await hin(Vector3(-86, 25.02, 118), 0); await warte(3); await profil(8, "Neonviertel")
	await hin(Vector3(20, 25.02, 4), 0); var v := Vehicle.neu(g, "sportwagen", "d8332a", Vector3(20, 25.05, 5), -PI / 2); v.rec = {"mine": true, "kind": "sportwagen"}; g.traffic.add_child(v); await warte(.2); g.traffic.enter(v); Input.action_press("fwd"); await profil(9, "Autofahrt"); Input.action_release("fwd"); g.player.dismount()
	await hin(Vector3(9.5, 25.02, 9.5), 0); g.versteck.raum_bauen("halle"); await bauzu(); await laden(); g.versteck.beute = 9000; g.versteck.ueberfall("hafen", 1); await warte(3); await profil(8, "Überfall")

func sz_netze() -> void:
	var t0 := Time.get_ticks_usec(); var mx := 0; var l: Array = []; var ks: Array = []
	for i in 60: var p := Person.make(g, Vector3.ZERO, "x"); var t := Time.get_ticks_usec(); var m := Toon.mesh(Figur.teile(p.look, "")); var d := Time.get_ticks_usec() - t; mx = maxi(mx, d if i > 25 else 0); l.append(d); ks.append(m.surface_get_array_index_len(0) / 3); if i == 0: print("  Ecken ", m.surface_get_array_len(0), " fern ", Toon.mesh(Figur.teile(p.look, ""), false).surface_get_array_index_len(0) / 3); p.free()
	print("  60 Leute ", (Time.get_ticks_usec() - t0) / 1000.0, " ms, erste ", l.slice(0, 5), " letzte ", l.slice(50), " Spitze ab 25: ", mx, " Dreiecke ", ks[0], "-", ks.max())
	l.clear(); for k: String in ["flitzer", "sportwagen", "taxi", "limousine", "polizei"]: for c: String in ["d8332a", "2a73c4", "f4f4f0"]: var t := Time.get_ticks_usec(); var v := Vehicle.neu(g, k, c, Vector3.ZERO, 0); g.traffic.add_child(v); l.append(Time.get_ticks_usec() - t); v.queue_free()
	print("  Autos je 3 Farben ", l)

## Kommt das Nachladen bei schneller Fahrt mit, wenn das Gerät fünfmal langsamer rechnet?
func sz_nachladen() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 20
	for bremse: float in [1.0, .2, .1]:
		await hin(Vector3(20, 25.02, 4), 0); await laden()
		var x := 20.0; var nah := 99.0; var mitte := 0.0; var n := 0; var pend := 0
		while x < 180:
			x += 22.0 / 30.0; g.player.body.pos.x = x; g.player.body.vel = Vector3.ZERO
			g.world.set_process(false); g.world.work(int(g.world.budget_us * bremse)); await get_tree().process_frame
			if not g.world._want.is_empty():
				var k: Vector3i = g.world._want[-1]; var d := sqrt(float((k.x - g.world.center.x) ** 2 + (k.z - g.world.center.y) ** 2)); nah = minf(nah, d); mitte += d; n += 1; pend = maxi(pend, g.world.pending())
		g.world.set_process(true); print("  Rechner ", bremse, " nächste Lücke ", snappedf(nah * 16, 1), " m, Mittel ", snappedf(mitte / maxi(1, n) * 16, 1), " m, Rückstand max ", pend, " Sicht ", g.world.radius * 16)
	RenderingServer.render_loop_enabled = true

## Fein und einfach nebeneinander, dazu parkende Autos: reagieren sie noch?
func sz_ferne() -> void:
	g.story.idx = 20; await hin(Vector3(9.5, 25.02, 9.5), .3); await warte(1); g.player.cam.fov = 14; await warte(1); await shot("ferne1"); g.player.cam.fov = 75
	for c: Vehicle in g.traffic.cars(): if not c.ai and c != g.player.riding: print("  geparkt ", c.kind, " y ", snappedf(c.body.pos.y, .01), " Tempo ", c.speed); break
	var v := Vehicle.neu(g, "taxi", "f2c01e", Vector3(9.5, 25.05, 5), 0); g.traffic.add_child(v); await warte(2); var y0: float = v.body.pos.y
	for x in range(6, 14): for z in range(1, 10): for y in range(20, 25): g.world.set_block(Vector3i(x, y, z), 0, false)
	await warte(2); print("  Boden weg: ", snappedf(y0, .01), " -> ", snappedf(v.body.pos.y, .01), " (muss fallen)")
	var w := Vehicle.neu(g, "taxi", "f2c01e", Vector3(20.5, 25.05, 5), 0); g.traffic.add_child(w); await warte(2); w.schaden(9999, null); await warte(4); print("  zerstört: ", not is_instance_valid(w) or w.hp <= 0)

## Spielt den Anfang wie ein Mensch: drehen, laufen, drücken, fahren, alle paar Sekunden ein Bild
var _fi := 0
func _film(n: String) -> void: await shot("k%02d_%s" % [_fi, n]); _fi += 1
func _dreh(z: Vector3, dt: float) -> float:
	var d := z - g.player.pos(); var w := angle_difference(g.player.yaw, atan2(-d.x, -d.z)); g.player.yaw += clampf(w, -2.6 * dt, 2.6 * dt); return absf(w)
func _geh(z: Vector3, nah: float, zeit: float, name := "") -> bool:
	var t := 0.0; var bild := 0.0; var fest := 0.0
	while t < zeit:
		var dt := get_process_delta_time(); t += dt; bild += dt; var w := _dreh(z, dt); var d := z - g.player.pos(); d.y = 0
		if d.length() < nah and w < .2: break
		if w < .8: Input.action_press("fwd")
		else: Input.action_release("fwd")
		fest = fest + dt if g.player.body.hit_wall else 0.0
		if fest > .25: Input.action_press("jump")
		else: Input.action_release("jump")
		if name != "" and bild > 2.5: bild = 0; await _film(name)
		await get_tree().process_frame
	Input.action_release("fwd"); Input.action_release("jump"); return t < zeit
func _fahr(weg: Array, zeit: float, name: String) -> bool:
	var t := 0.0; var bild := 0.0; var v := g.player.riding
	while t < zeit and weg.size() and g.player.riding:
		var dt := get_process_delta_time(); t += dt; bild += dt; var d: Vector3 = weg[0] - v.body.pos; d.y = 0
		if d.length() < (2.6 if weg.size() > 1 else 1.6): weg.pop_front(); continue
		var w := angle_difference(v.yaw, atan2(-d.x, -d.z)); var ziel := 14.0 if d.length() > 16 and absf(w) < .2 else 6.0 if d.length() > 4 else 3.0
		for a: Array in [["fwd", v.speed < ziel], ["back", v.speed > ziel + 3], ["left", w > .06], ["right", w < -.06]]:
			if a[1]: Input.action_press(a[0])
			else: Input.action_release(a[0])
		if bild > 1.6: bild = 0; await _film(name)
		await get_tree().process_frame
	for a: String in ["fwd", "back", "left", "right"]: Input.action_release(a)
	return weg.is_empty()
func taste(k: Key) -> void:
	for an: bool in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = an; Input.parse_input_event(e); for i in 3: await get_tree().process_frame
func sz_film() -> void:
	st(); await warte(1.5); await _film("start"); await warte(3); await _film("start"); var v: Vehicle = g.traffic.nodes["heiss"]
	print("  Karre ", v.body.pos, " ich ", g.player.pos()); print("  hingegangen ", await _geh(v.body.pos, 2.6, 15, "gehen")); await _film("davor"); await taste(KEY_F); await warte(1.2); print("  drin ", g.player.riding != null); await _film("drin"); st()
	print("  gefahren ", await _fahr([Vector3(6, 25, 20), Vector3(3.5, 25, 30), Vector3(4.5, 25, 36), Vector3(10, 25, 37.5), Vector3(16.5, 25, 40), Vector3(16.5, 25, 47)], 40, "fahrt"), " ", g.player.pos()); st()
	for i in 4: await warte(1.5); await _film("werkstatt")
	st(); await taste(KEY_F); await warte(1); await _film("raus"); print("  Ort ", g.player.pos()); await _geh(Vector3(16.5, 25, 37), 1.5, 15); await _geh(Vector3(8, 25, 30), 1.5, 15, "heimweg"); await _geh(Vector3(8, 25, 14), 2, 15, "heimweg"); g.player.yaw = -PI / 2; await warte(3); await _film("daheim"); st()
	g.open_phone("bauen"); await warte(.5); await _film("bauen"); g.close_phone(); g.plan.waehle("imbiss"); g.player.pitch = -.3; await warte(.6); await _film("plan")

## Zweite Hälfte des Anfangs: Imbiss, Automat, Flucht, Kraken
func sz_film2() -> void:
	g.story.idx = 2; g.story.beginne(); g.money = 1500; await hin(Vector3(9.5, 25.02, 20), -PI / 2); await warte(3); g.open_phone("bauen"); await warte(.5); await _film("bauen"); g.close_phone(); g.plan.waehle("imbiss"); g.player.pitch = -.25; await _geh(Vector3(14, 25, 20), 1.5, 6); g.player.pitch = -.25; await warte(.5); await _film("plan"); print("  Plan ok ", g.plan.ok, " ", g.plan.warum)
	if not g.plan.ok: await _geh(Vector3(19.5, 25, 14), 1.2, 8); g.player.yaw = PI - .35; await warte(.5); await _film("plan2"); print("  Plan ok ", g.plan.ok, " ", g.plan.warum)
	await taste(KEY_F); await warte(1.5); await _film("baut"); await warte(4); await _film("laden"); st(); await warte(5); st(); await _film("automat")
	var a := g.story.mark; print("  Automat ", a, " ich ", g.player.pos()); await hin(Vector3(a.x, 25.02, a.z - 9), PI); await _geh(Vector3(a.x, 25, a.z), 2.4, 8, "hin"); g.player.pitch = -.35
	for i in 9: if g.player.inv.slots[i][0] == DB.id("dynamit"): g.player.select(i)
	await warte(.4); await _film("dynamit"); await taste(KEY_F); await warte(.6); await _film("gelegt"); print("  Hinweis ", g.hud._hint()); g.player.select(0); await warte(.3); print("  Hinweis ", g.hud._hint()); await taste(KEY_F); await warte(.4); await _film("lunte"); g.player.yaw += PI; await drueck("fwd", 2.0); g.player.yaw += PI; await warte(.5); await _film("wumm"); await warte(1.0); await _film("wumm"); st()
	await _geh(Vector3(a.x, 25, a.z - 1), 1.2, 8); await warte(1); await _film("geld"); st(); await warte(4); await _film("flucht"); st()
	g.open_phone("tasche"); await warte(.4); await _film("tasche"); g.close_phone()

func sz_haenger() -> void:
	g.reich.follower = 6000; await raeume(["halle", "schlaf", "waffen"]); g.versteck.beute = 20000; g.player.versetzen(Vector3(19, 16.02, 17), -PI * .5); await warte(.5); g.versteck.ueberfall("hafen", 3); var z := 0.0; var letzt := {}; var gez := 0
	while g.versteck.raub.size() and z < 80 and gez < 12:
		await warte(1); z += 1; g.player.hp = 100
		for m: Variant in (g.versteck.raub.leute if g.versteck.raub.size() else []):
			if not is_instance_valid(m) or m.tot >= 0: continue
			if m.body.pos.y < 20 and m.body.pos.distance_to(letzt.get(m, Vector3.ZERO)) < .3 and m.body.pos.distance_to(g.versteck.mitte()) > 4:
				gez += 1; var n: Vector3i = g.versteck.feld.naechste(m.body.pos); print("  t", int(z), " pos ", m.body.pos, " naechste ", n, " Block ", g.world.gv(n), g.world.gv(n + Vector3i.UP), " vel ", m.body.vel, " Boden ", m.body.on_floor, " Wand ", m.body.hit_wall, " fest ", snappedf(m.fest_t, .1), " im Block ", g.world.box_hits(m.body.pos, Person.HW, Person.H), " job ", m.job, " zielt ", m._zielt, " wut ", m.wut, " aua ", m.get("_taumel"))
			letzt[m] = m.body.pos

## Zwei Überfälle nacheinander, wie im Spiel: dazwischen wird repariert
func sz_raidzwei() -> void:
	g.reich.follower = 6000; await raeume(["halle", "schlaf", "waffen"]); g.player.versetzen(Vector3(19, 16.02, 17), -PI * .5); await warte(.5); RenderingServer.render_loop_enabled = false
	for r in 4:
		g.versteck.beute = 20000; g.versteck.ueberfall("hafen", 3); var z := 0.0; var da := -1.0; var alle := -1.0; var n := 0
		while g.versteck.raub.size() and z < 100:
			await warte(1); z += 1; g.player.hp = 100; if g.versteck.raub.is_empty(): break
			var l: Array = g.versteck.raub.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0); n = maxi(n, l.size()); var am := l.filter(func(m: Person) -> bool: return m.body.pos.distance_to(g.versteck.mitte()) < 3.5).size()
			if am and da < 0: da = z
			if r == 0 and da < 0 and int(z) in [30, 31, 60]:
				var f: Wegfeld = g.versteck.feld; for m: Person in l: var c := Vector3i((m.body.pos + Vector3(0, .1, 0)).floor()); var q := f.naechste(m.body.pos); print("   t", z, " ", m.body.pos, " w ", f.wert(c), " -> ", q, " w ", f.wert(q), " k ", f._mit(q), " Block ", g.world.gv(q), "/", g.world.gv(q + Vector3i.UP), " hacken ", snappedf(m.hacken, .1), " vel ", m.body.vel)
			if am and am == l.size() and alle < 0: alle = z
		print("  Überfall ", r + 1, " Leute ", n, " erster am Tresor nach ", da, " s, alle nach ", alle, " s, Ende ", z, " s, gewonnen ", g.versteck.gewonnen)
		await warte(6)
	RenderingServer.render_loop_enabled = true

func _weg_pruefen(name: String) -> void:
	var f := Wegfeld.new(g.world, g.versteck.tresor()); while not f.rechne(50000): pass
	print(name, " Ziel ", g.versteck.tresor(), " oben ", f.wert(Vector3i(28, 25, 21)), " ", f.wert(Vector3i(9, 25, 27))); var l: Array = []
	for q: Vector3i in [Vector3i(14, 16, 13), Vector3i(27, 16, 18), Vector3i(28, 16, 19), Vector3i(28, 16, 20), Vector3i(28, 16, 21), Vector3i(28, 16, 23), Vector3i(28, 16, 24), Vector3i(28, 18, 24), Vector3i(28, 20, 24), Vector3i(28, 23, 24), Vector3i(28, 24, 24), Vector3i(28, 25, 24), Vector3i(28, 25, 23), Vector3i(28, 25, 22), Vector3i(28, 25, 21)]: l.append("%s w%d b%d/%d L%s" % [q, f.wert(q) if f.wert(q) < Wegfeld.VOLL else -1, g.world.gv(q), g.world.gv(q + Vector3i.UP), g.world.gv(q + Vector3i(0, 0, 1))])
	print("   ", "\n    ".join(l))
func sz_wegtest() -> void:
	await raeume(["halle", "schlaf", "waffen"]); g.player.versetzen(Vector3(19, 16.02, 17), -PI * .5); await warte(1); _weg_pruefen("frisch")
	g.reich.follower = 6000; g.versteck.beute = 20000; g.versteck.ueberfall("hafen", 3); await warte(80); print(" raub ", g.versteck.raub.size()); _weg_pruefen("danach")
func sz_schutz() -> void:
	RenderingServer.render_loop_enabled = false; g.story.idx = 2; g.story.beginne(); g.money = 3000; await hin(Vector3(19.5, 25.02, 14), PI - .35); await warte(1); g.plan.waehle("imbiss"); await warte(.3); g.plan.setzen(); await warte(4); g.story.idx = 5; g.story.n = 0; g.story.beginne(); await warte(3.5)
	for i in 8:
		print(" -- ", i, " n ", g.story.n, " ich ", g.player.pos()); for m: Person in g.people.all(): if m.has_meta("story") and m.tot < 0: print("   ", m.gun, " ", m.body.pos, " hp ", m.hp, " vel ", m.body.vel, " wut ", snappedf(m.wut, 1), " feindlich ", m.feindlich(), " sieht ", g.world.sees(g.player.eye(), m.body.pos + Vector3(0, 1.2, 0)), " stuck ", snappedf(m.stuck, .1), " im Block ", g.world.box_hits(m.body.pos, Person.HW, Person.H))
		_waffe("pistole"); await hin(Vector3(20, 25.02, 15), PI); await _kampf(6)
		if g.story.idx > 5: print(" geschafft ", i); break
