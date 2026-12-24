extends Node
## Spielt alle Aufträge mit echten Eingaben durch: Maus und Tasten oder Finger (--touch). --bilder macht Fotos
var g: Spiel
var fehler := 0
var bilder := false
func soll(n: String, ok: bool) -> void:
	print(("OK " if ok else "FEHLER ") + n + "   [%.1f s, Spielzeit %.1f, offen %d, jobs %d]" % [Time.get_ticks_msec() / 1000.0, g.t, g.w._schmutz.size(), g.jobs.size()])
	if not ok: fehler += 1
func bild(n: String) -> void: if bilder: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/in_%s.png" % n)
func warte(s: float) -> void:
	var z := g.t + s
	while g.t < z: await get_tree().process_frame
func bis(f: Callable, s: float) -> bool:
	var z := g.t + s
	while g.t < z:
		if f.call(): return true
		await get_tree().process_frame
	return f.call()
func schau(p: Vector3) -> void: var d := (p - g.sp.auge()).normalized(); g.sp.dreh = atan2(-d.x, -d.z); g.sp.neig = asin(d.y); g.sp.rotation.y = g.sp.dreh; g.sp.cam.rotation.x = g.sp.neig
func finger(i: int, p: Vector2, an: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = an; get_viewport().push_input(e, true)
func maus(b: int, an: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = an; e.position = g.hud.size / 2; get_viewport().push_input(e, true)
func knopf(n: String) -> void:
	await warte(.05); if not g.hud._kn.has(n): soll("Knopf %s da" % n, false); return
	var p: Vector2 = g.hud._kn[n].get_center()
	if g.hand(): finger(5, p, true); finger(5, p, false)
	elif g.stand == "spiel" and n != "misch": g.hud.tippe(p)
	else: g.hud.tippe(p)
	await warte(.05)
func spr(an: bool) -> void:
	if g.hand(): finger(1, g.hud._kn["spr"].get_center(), an)
	else: maus(MOUSE_BUTTON_LEFT, an)
func sau(an: bool) -> void:
	if g.hand(): finger(2, g.hud._kn["sau"].get_center(), an)
	else: maus(MOUSE_BUTTON_RIGHT, an)
func hin(p: Vector3) -> void: g.sp.position = Vector3(p.x, g.w.boden(p.x, p.z) + .1, p.z); g.sp.v = Vector3.ZERO; await warte(.4)
func grab(p: Vector3, m: int, n: int) -> void:
	await hin(p + Vector3(1.6, 0, 1.6)); schau(p); sau(true)
	for i in 200:
		await warte(.1); if g.lager.get(m, 0) >= n: break
		schau(p + Vector3(sin(i * .7), -i * .03, cos(i * .9)) * 1.3 if i > 6 else p)
	sau(false); await warte(.1)
func hol(art: String, n: int) -> void:
	for e: Dictionary in g.de.zutaten:
		if g.taschen[art] >= n: break
		if e.art != art or e.weg > 0: continue
		await hin(e.p + Vector3(1.8, 0, .6)); schau(e.n.position + Vector3(0, .3, 0)); sau(true); await warte(.9); sau(false)
func misch(a: String, b: String) -> void:
	await hin(g.de.mischer.position + Vector3(2.8, 0, 2.2)); schau(g.de.mischer.position + Vector3(0, 2, 0)); await knopf("misch"); soll("Mischer offen", g.stand == "misch"); await knopf("z" + a); if a == "sand": await bild("mischer")
	await knopf("z" + b); await bis(func() -> bool: return g.misch_t < 0 and g.ergebnis != 0, 5); await warte(.4); if a == "sand": await bild("mischer2")
	if g.stand == "misch": await knopf("zu")
	await warte(.1)
func fuelle(m: int, n: int) -> void: g.lager[m] = maxi(g.lager.get(m, 0), n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); bilder = "--bilder" in a; get_window().size = Vector2i(1280, 720)
	for x in a: if x.split("x").size() == 2 and x.split("x")[0].is_valid_int(): get_window().size = Vector2i(int(x.split("x")[0]), int(x.split("x")[1]))
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame
	await knopf("start"); soll("Spiel läuft", g.stand == "spiel"); await warte(.6); soll("Spieler steht am Boden", g.sp.steht)
	# Laufen
	var p0 := g.sp.position
	if g.hand(): finger(0, Vector2(90, g.hud.size.y - 100), true); var e := InputEventScreenDrag.new(); e.index = 0; e.position = Vector2(90, g.hud.size.y - 150); e.relative = Vector2(0, -50); get_viewport().push_input(e, true); await warte(.8); finger(0, Vector2(90, 0), false)
	else: g.stick = Vector2(0, 1); await warte(.8); g.stick = Vector2.ZERO
	soll("Läuft vorwärts (%.1f m)" % g.sp.position.distance_to(p0), g.sp.position.distance_to(p0) > 2)
	await hin(Vector3(5.5, 0, 10)); schau(g.sp.auge() + Vector3(0, -.9, -1)); sau(true); await warte(1.6); await bild("saugen"); sau(false); soll("Erde aufgesaugt (%d), Auftrag 1" % g.roh(), g.auftrag >= 1)
	await hin(Vector3(5.5, 0, 12)); schau(g.sp.auge() + Vector3(-.5, .1, -1)); spr(true)
	for i in 34: g.sp.dreh -= .03; g.sp.neig = .1 + sin(i * .5) * .22; await warte(.05)
	await bild("wurst"); spr(false); await warte(.8); soll("Wurst gesprüht (%d), Auftrag 2" % g.gebaut, g.auftrag >= 2)
	await grab(Vector3(-13.6, 7.0, 9.6), Welt.STEIN, 170); await grab(Vector3(1.5, 5.4, 14.6), Welt.SAND, 340); soll("Stein %d und Sand %d gefunden" % [g.lager.get(Welt.STEIN, 0), g.lager.get(Welt.SAND, 0)], g.menge_von("stein") >= 2 and g.menge_von("sand") >= 1)
	await misch("sand", "stein"); await warte(.7); soll("Beton gemischt, Auftrag 3", g.auftrag == 3 and g.lager.get(Welt.BETON, 0) >= 300)
	var r := g.rita.position; await hin(r + Vector3(4.6, 0, 3.6)); schau(r + Vector3(0, .2, 0)); spr(true); await warte(.75); await bild("kuppel1"); spr(false); await warte(.12); await bild("kuppel2"); await warte(2.0); await bild("kuppel3"); soll("Kuppel über Rita: %s, Beton übrig %d" % [g.haus(g.rita.position), g.lager.get(Welt.BETON, 0)], g.auftrag == 4)
	for i in 3: schau(g.rita.position + Vector3(1.6, .6 + i * .45, 1.3)); sau(true); await warte(.8); sau(false)
	await warte(1.2); await bild("tuer"); soll("Tür gesaugt: %s" % g.haus(g.rita.position), g.auftrag == 5)
	await hol("pilz", 2); soll("Leuchtpilze %d" % g.taschen.pilz, g.taschen.pilz >= 1); fuelle(Welt.STEIN, 200); await misch("pilz", "stein"); soll("Leuchtbeton", g.lager.get(Welt.LEUCHT, 0) >= 300 and g.mat == Welt.LEUCHT)
	await hin(r + Vector3(4.4, 0, 3.4)); g.form_wahl(0); schau(r + Vector3(3.4, .3, -1)); spr(true)
	for i in 30: g.sp.dreh += .022; g.sp.neig = lerpf(-.25, .45, sin(i / 29.0 * PI)); await warte(.05)
	spr(false); await warte(3.5); schau(r + Vector3(0, 1.4, 0)); await warte(.2); await bild("nacht"); soll("Licht bei Rita (%d), Nacht %.1f" % [g.menge(r, 6, Welt.LEUCHT), g.nacht], g.auftrag == 6)
	# Brücke
	fuelle(Welt.BETON, 400); g.mat = Welt.BETON; await hin(Vector3(10.9, 0, -8.6)); g.form_wahl(3); var an := g.sp.auge() + Vector3(1.8, -1.45, -1.2); schau(an); spr(true); await warte(.3); schau(Vector3(18.4, g.w.boden(18.4, -14.4) + .1, -14.4)); await warte(.5); await bild("bruecke1"); spr(false); await warte(2.5); await bild("bruecke2")
	var weg := g.ole.position - g.sp.position; schau(g.ole.position + Vector3(0, 1.4, 0)); g.stick = Vector2(0, 1); schau(Vector3(18.4, 7.8, -14.4)); await bis(func() -> bool: return g.sp.position.x > 17.6, 4.0); var ok: bool = await bis(func() -> bool: schau(g.ole.position + Vector3(0, 1.4, 0)); return g.auftrag == 7, 8.0); g.stick = Vector2.ZERO; soll("Trocken über die Brücke (Rest %.1f von %.1f m, schwimmt %s)" % [g.sp.position.distance_to(g.ole.position), weg.length(), g.sp.schwimmt], ok); await bild("ole")
	# Gummi
	fuelle(Welt.LEHM, 200); await hol("saft", 1); await misch("lehm", "saft"); soll("Gummi", g.lager.get(Welt.GUMMI, 0) >= 300)
	await hin(Vector3(-9.5, 0, 9.5)); g.form_wahl(0); schau(g.sp.auge() + Vector3(-1.4, -1.45, .4)); spr(true); for i in 14: g.sp.dreh += .05; await warte(.05)
	spr(false); await warte(.4); g.sp.position += Vector3(-1.7, 3.2, .1); g.sp.v = Vector3.ZERO; var h := 0.0; var y0 := g.sp.position.y
	for i in 40: await warte(.05); h = maxf(h, g.sp.v.y)
	soll("Gummi federt (Tempo nach oben %.1f)" % h, h > 6); await bild("gummi")
	g.sp.position = g.de.antenne.position + Vector3(.8, .3, 0); await warte(1.0); soll("Antenne geholt", g.auftrag == 8); await warte(10.5); soll("Neue Nachbarn: %d Leute" % g.leute.size(), g.auftrag == 9 and g.leute.size() == 5); await warte(6); await hin(Vector3(1, 0, 6)); schau(Vector3(-4, 8, 6)); await warte(.2); await bild("nachbarn")
	for x in g.leute: print("Info %s bei %s, Weg offen %d" % [x.name_, x.position.round(), x.weg.size()])
	if g.leute.size() < 5: print("Fehler: %d (abgebrochen)" % (fehler + 1)); get_tree().quit(); return
	# Glashaus für Kiri
	var k: Kiesel = g.leute[2]; k.weg.clear(); await warte(.3); fuelle(Welt.GLAS, 900); g.mat = Welt.GLAS; await hin(k.position + Vector3(4.4, 0, 3.4)); g.form_wahl(1); schau(k.position + Vector3(0, .2, 0)); spr(true); await warte(.7); spr(false); await warte(1.5); for i in 3: schau(k.position + Vector3(1.6, .6 + i * .45, 1.3)); sau(true); await warte(.8); sau(false)
	await warte(1.2); await bild("glas"); soll("Kiri hat ihr Glashaus: %s" % g.haus(k.position), k.hat_haus)
	# Wand und Knall
	fuelle(Welt.KERAMIK, 900); g.mat = Welt.KERAMIK; await hin(Vector3(-2, 0, 11)); g.form_wahl(2); schau(g.sp.auge() + Vector3(-1.5, -1.0, -2)); spr(true); for i in 30: g.sp.dreh -= .035; await warte(.05)
	spr(false); await warte(.8); await bild("wand"); soll("Wand aus Keramik %d" % g.menge(g.sp.position, 6, Welt.KERAMIK), g.menge(g.sp.position, 6, Welt.KERAMIK) > 90)
	g.taschen.glut = 1; g.taschen.saft = 1; await misch("glut", "saft"); await warte(.3); soll("Knall schleudert weg", g.entdeckt.has(-1)); await warte(3)
	# Graben unter sich, dann nicht feststecken
	await hin(Vector3(8, 0, 4)); schau(g.sp.position + Vector3(.1, -1, .1)); sau(true); await warte(4); sau(false); var y := g.sp.position.y; g.form_wahl(1); soll("Loch gegraben bis %.1f" % y, y < 5.5 and g.w.abstand(g.sp.position + Vector3(0, .9, 0)) > .1)
	print("Info Teilnetz %.2f ms" % g.w.ms); print("Fehler: %d" % fehler); get_tree().quit()
