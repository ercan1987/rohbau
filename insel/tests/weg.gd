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
	for e: Dictionary in g.de.dinge:
		if g.taschen[art] >= n: break
		if e.art != art or e.weg > 0 or (art == "glut" and e.p.y > 7.9): continue
		await hin(e.p + Vector3(1.8, 0, .6)); if g.sp.position.distance_to(e.p) > 5: continue
		schau(e.a + Vector3(0, .3, 0)); sau(true); await warte(.9); sau(false)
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
	var p0 := g.sp.position; var st0 := 0.0
	if g.hand(): finger(0, Vector2(90, g.hud.size.y - 100), true); var e := InputEventScreenDrag.new(); e.index = 0; e.position = Vector2(90, g.hud.size.y - 150); e.relative = Vector2(0, -50); get_viewport().push_input(e, true); await warte(.8); finger(0, Vector2(90, 0), false)
	else: g.stick = Vector2(0, 1); await warte(.8); g.stick = Vector2.ZERO
	soll("Läuft vorwärts (%.1f m)" % g.sp.position.distance_to(p0), g.sp.position.distance_to(p0) > 2)
	await hin(Vector3(5.5, 0, 10)); schau(g.sp.auge() + Vector3(0, -.9, -1)); sau(true); await warte(1.6); await bild("saugen"); sau(false); soll("Erde aufgesaugt (%d), Auftrag 1" % g.roh(), g.auftrag >= 1)
	await hin(Vector3(5.5, 0, 12)); schau(g.sp.auge() + Vector3(-.5, .1, -1)); spr(true)
	for i in 34: g.sp.dreh -= .03; g.sp.neig = .1 + sin(i * .5) * .22; await warte(.05)
	await bild("wurst"); spr(false); await warte(.8); soll("Wurst gesprüht (%d)" % g.gebaut, g.auftrag == 9)
	# Schlüssel freisaugen
	var sl := g.de.schluessel.position; soll("Schlüssel-Auftrag", g.auftrag == 9); await hin(sl + Vector3(2.2, 0, 1.2)); st0 = g.t
	schau(sl + Vector3(0, .7, 0)); sau(true); await warte(.3); await bild("schluessel")
	for i in 60:
		if g.auftrag != 9: break
		schau(sl + Vector3(sin(i * .8) * .3, .2, cos(i * .8) * .3)); await warte(.1)
	sau(false); await warte(.2); soll("Schlüssel freigesaugt (%.1f s)" % (g.t - st0), g.auftrag == 10)
	var f := g.de.mischer; await hin(f.position + Vector3(2.8, 0, 2.2)); await warte(.2); await knopf("steig"); soll("Sitzt im Mischer", g.sp.faehrt == f); st0 = g.t; var mx := 0.0; var festt := 0.0
	soll("Blasen verteilt (%d)" % g.de.blasen.size(), g.de.blasen.size() >= 6)
	while g.auftrag == 10 and g.t - st0 < 120:
		await get_tree().process_frame; mx = maxf(mx, absf(f.tempo)); var zi: Variant = g.au._naechste_blase()
		if zi == null: continue
		var d: Vector3 = zi - f.position; var wi := wrapf(atan2(d.x, d.z) - f.gier, -PI, PI)
		if f.rumms > .2 or festt > 1.5: g.stick = Vector2(.9, -1); await warte(1.1); festt = 0
		else: g.stick = Vector2(clampf(-wi * 2, -1, 1), 1 if absf(wi) < 1.4 else .45)
		festt = festt + .016 if absf(f.tempo) < .6 else 0.0
		if absf(g.t - st0 - 1.6) < .02: await bild("fahrt")
	g.stick = Vector2.ZERO; soll("Fünf Blasen platt (%.0f s, Spitze %.0f km/h, Beeren %d)" % [g.t - st0, mx * 3.6, g.taschen.saft], g.auftrag == 20 and g.taschen.saft >= 5); await knopf("steig"); await warte(.4); soll("Ausgestiegen, steht %s" % g.sp.steht, g.sp.faehrt == null)
	f.position = Vector3(1.5, g.w.boden(1.5, 9.5), 9.5); f.tempo = 0.0
	# Trampolin
	fuelle(Welt.LEHM, 100); await misch("lehm", "saft"); soll("Gummi", g.lager.get(Welt.GUMMI, 0) >= 300)
	await hin(Vector3(-9.5, 0, 9.5)); g.form_wahl(0); schau(g.sp.auge() + Vector3(-1.4, -1.45, .4)); spr(true); for i in 14: g.sp.dreh += .05; await warte(.05)
	spr(false); await warte(.4); g.sp.position += Vector3(-1.7, 1.7, .1); g.sp.v = Vector3.ZERO; var h := 0.0
	for i in 50: await warte(.05); h = maxf(h, g.sp.v.y)
	await bild("gummi"); soll("Gummi federt (Tempo %.1f), Auftrag Beton" % h, h > 6 and g.auftrag == 2); print("Info Anfang geschafft bei Spielzeit %.0f s" % g.t); if "--anfang" in OS.get_cmdline_user_args(): get_tree().quit(); return
	await grab(Vector3(-13.6, 7.0, 9.6), Welt.STEIN, 170); await grab(Vector3(1.5, 5.4, 14.6), Welt.SAND, 340); soll("Stein %d und Sand %d gefunden" % [g.lager.get(Welt.STEIN, 0), g.lager.get(Welt.SAND, 0)], g.menge_von("stein") >= 2 and g.menge_von("sand") >= 1)
	await misch("sand", "stein"); await warte(.7); soll("Beton gemischt, Auftrag 3", g.auftrag == 3 and g.lager.get(Welt.BETON, 0) >= 300)
	var r := g.au.rita.position; await hin(r + Vector3(4.6, 0, 3.6)); schau(r + Vector3(0, .2, 0)); spr(true); await warte(.75); await bild("kuppel1"); spr(false); await warte(.12); await bild("kuppel2"); await warte(2.0); await bild("kuppel3"); soll("Kuppel über Rita: %s, Beton übrig %d" % [g.haus(g.au.rita.position), g.lager.get(Welt.BETON, 0)], g.auftrag == 4)
	for i in 3: schau(g.au.rita.position + Vector3(1.6, .6 + i * .45, 1.3)); sau(true); await warte(.8); sau(false)
	await warte(1.2); await bild("tuer"); soll("Tür gesaugt: %s" % g.haus(g.au.rita.position), g.auftrag == 12)
	fuelle(Welt.GUMMI, 200); g.mat = Welt.GUMMI; g.form_wahl(4); g.sp.position = r + Vector3(1.4, .2, 1.2)
	for i in 2: g.moebel_i = [0, 2][i]; schau(r + Vector3([-1.2, 1.0][i], .05, [-.8, -1.4][i])); await warte(.15); spr(true); await warte(.15); spr(false); await warte(.15)
	await warte(.7); await bild("moebel1"); soll("Zwei Möbel für Rita (%d)" % g.de.moebel.size(), g.auftrag == 5)
	await hol("pilz", 2); soll("Leuchtpilze %d" % g.taschen.pilz, g.taschen.pilz >= 1); fuelle(Welt.STEIN, 200); await misch("pilz", "stein"); soll("Leuchtbeton", g.lager.get(Welt.LEUCHT, 0) >= 300 and g.mat == Welt.LEUCHT)
	await hin(r + Vector3(4.4, 0, 3.4)); g.form_wahl(0); schau(r + Vector3(3.4, .3, -1)); spr(true)
	for i in 30: g.sp.dreh += .022; g.sp.neig = lerpf(-.25, .45, sin(i / 29.0 * PI)); await warte(.05)
	spr(false); await warte(3.5); schau(r + Vector3(0, 1.4, 0)); await warte(.2); await bild("nacht"); soll("Licht bei Rita (%d), Nacht %.1f" % [g.menge(r, 6, Welt.LEUCHT), g.nacht], g.auftrag == 6)
	# Brücke
	fuelle(Welt.BETON, 400); g.mat = Welt.BETON; await hin(Vector3(10.9, 0, -8.6)); g.form_wahl(3); var an := g.sp.auge() + Vector3(1.8, -1.45, -1.2); schau(an); spr(true); await warte(.3); schau(Vector3(18.4, g.w.boden(18.4, -14.4) + .1, -14.4)); await warte(.5); await bild("bruecke1"); spr(false); await warte(2.5); await bild("bruecke2")
	var weg := g.au.ole.position - g.sp.position; schau(g.au.ole.position + Vector3(0, 1.4, 0)); g.stick = Vector2(0, 1); schau(Vector3(18.4, 7.8, -14.4)); await bis(func() -> bool: return g.sp.position.x > 17.6, 4.0); var ok: bool = await bis(func() -> bool: schau(g.au.ole.position + Vector3(0, 1.4, 0)); return g.auftrag == 7, 8.0); g.stick = Vector2.ZERO; soll("Trocken über die Brücke (Rest %.1f von %.1f m, schwimmt %s)" % [g.sp.position.distance_to(g.au.ole.position), weg.length(), g.sp.schwimmt], ok); await bild("ole")
	g.sp.position = g.de.antenne.position + Vector3(.8, .3, 0); await warte(1.0); soll("Antenne geholt", g.auftrag == 8); await warte(10.5); soll("Neue Nachbarn: %d Leute" % g.leute.size(), g.auftrag == 11 and g.leute.size() == 8); await warte(6); await hin(Vector3(1, 0, 6)); schau(Vector3(-4, 8, 6)); await warte(.2); await bild("nachbarn")
	for x in g.leute: print("Info %s bei %s, Weg offen %d" % [x.name_, x.position.round(), x.weg.size()])
	if g.leute.size() < 8: print("Fehler: %d (abgebrochen)" % (fehler + 1)); get_tree().quit(); return
	# Glashaus für Kiri
	var k: Kiesel = g.leute.filter(func(x: Kiesel) -> bool: return x.name_ == "Kiri")[0]; k.weg.clear(); await warte(.3); fuelle(Welt.GLAS, 900); g.mat = Welt.GLAS; await hin(k.position + Vector3(4.4, 0, 3.4)); g.form_wahl(1); schau(k.position + Vector3(0, .2, 0)); spr(true); await warte(.7); spr(false); await warte(1.5); for i in 3: schau(k.position + Vector3(1.6, .6 + i * .45, 1.3)); sau(true); await warte(.8); sau(false)
	await warte(1.2); await bild("glas"); soll("Kiri hat ihr Glashaus: %s" % g.haus(k.position), k.hat_haus and g.auftrag == 21)
	# Möbel
	g.form_wahl(4); await hin(k.position + Vector3(4.4, 0, 3.4)); g.sp.position = k.position + Vector3(1.4, .2, 1.2); fuelle(Welt.GUMMI, 200); g.mat = Welt.GUMMI
	for i in 3: g.moebel_i = [0, 3, 6][i]; schau(k.position + Vector3([-1.2, 1.0, .2][i], .05, [-.8, -1.4, -.4][i])); await warte(.15); spr(true); await warte(.15); spr(false); await warte(.15)
	schau(k.position + Vector3(-.3, .5, -.8)); await warte(.6); await bild("moebel"); soll("Möbel gestellt (%d)" % g.de.moebel.size(), g.de.moebel.size() >= 2 and g.auftrag == 21)
	# Eigenes Fahrzeug aus Gummi, dann Kiris Rennen
	fuelle(Welt.GUMMI, 300); g.mat = Welt.GUMMI; g.form_wahl(0); await hin(Vector3(-10, 0, 4)); g.sp.dreh = PI / 2; g.sp.neig = -.62; await warte(.1); spr(true); for i in 20: g.sp.dreh += .02 * (1 if i % 8 < 4 else -1); await warte(.05)
	spr(false); await warte(.6);
	g.form_wahl(8); soll("Form Fahrzeug frei", g.form == 8); await warte(.2); spr(true); await warte(.9); await bild("raeder"); spr(false); await warte(1.6); await bild("flitzer"); soll("Aus dem Klumpen wurde ein %s" % (g.eigene[-1].fahrname() if g.eigene else "nichts"), g.eigene.size() == 1)
	if g.eigene.size(): var fl := g.eigene[0]; g.sp.position = fl.position + Vector3(1.6, .3, 1.0); await warte(.3); await knopf("steig"); g.stick = Vector2(0, 1); await warte(1.6); g.stick = Vector2.ZERO; soll("Fährt: %s, %.0f km/h" % [g.sp.faehrt == fl, fl.tempo * 3.6], g.auftrag == 22); await warte(.8)
	var T := g.rennen.tore(); soll("Kiris Tore stehen (%d)" % T.size(), T.size() >= 5); await bild("tore")
	for m: Dictionary in T: var q: Vector3 = Basis(Vector3.UP, m.d) * Vector3(0, .8, 1.2); g.sp.faehrt.position = m.p - q + Vector3(0, .8, 0); await warte(.1); g.sp.faehrt.position = m.p + Vector3(q.x, .8, q.z); await warte(.25)
	await warte(.3); soll("Rennen gewonnen: %s" % g.hud._sag, g.auftrag == 13); await knopf("steig"); await warte(.3); g.form_wahl(0)
	# Vorlage: Ritas Haus kopieren und für Mina aus Keramik hinstellen
	var mina: Kiesel = g.leute.filter(func(x: Kiesel) -> bool: return x.name_ == "Mina")[0]; mina.position = Vector3(6, g.w.boden(6, -11.5), -11.5); mina.weg = []; g.form_wahl(7); soll("Vorlagen frei", g.form == 7); var rh := g.au.bauten.filter(func(x: Dictionary) -> bool: return x.f == "kuppel" and x.m == Welt.BETON)
	await hin(r + Vector3(5.2, 0, 4)); schau(r + Vector3(1.2, 2.2, .8)); await warte(.1); spr(true); await warte(1.5); await bild("vorlage1"); spr(false); await warte(.3); soll("Haus kopiert (%s)" % [g.vorlagen.map(func(v: Dictionary) -> Dictionary: return v.n)], g.vorlagen.size() == 1)
	fuelle(Welt.KERAMIK, 900); g.mat = Welt.KERAMIK; var mp := mina.position; await hin(mp + Vector3(-4.6, 0, 3.6)); schau(mp + Vector3(0, .2, 0)); await warte(.2); await bild("vorlage2"); spr(true); await warte(.15); spr(false); await warte(1.6); await bild("vorlage3"); soll("Kopie aus Keramik für Mina: %s, Keramik %d, übrig %d" % [g.haus(mina.position), g.menge(mina.position, 5.5, Welt.KERAMIK), g.lager[Welt.KERAMIK]], mina.hat_haus); g.form_wahl(0)
	# Kahn
	var b := g.de.kahn; g.sp.position = b.position + Vector3(0, 1.2, 0); await warte(.3); await knopf("steig"); soll("Sitzt im Kahn", g.sp.faehrt == b)
	var z := g.au.asch.position; var st := g.t
	while g.t - st < 60 and g.auftrag == 13:
		var d := z - b.position; var wi := wrapf(atan2(d.x, d.z) - b.gier, -PI, PI); g.stick = Vector2(clampf(-wi * 2, -1, 1), 1 if absf(wi) < 1.2 else .3); if b.rumms > .4: g.stick = Vector2(1, -1); await warte(1.0)
		await get_tree().process_frame
		if absf(g.t - st - 3) < .02: await bild("kahn")
	g.stick = Vector2.ZERO; soll("Über See zur Vulkaninsel (%.0f s, Rest %.0f m)" % [g.t - st, b.position.distance_to(z)], g.auftrag == 14); if g.sp.faehrt: await knopf("steig")
	# Vulkan
	await hin(g.de.leck + Vector3(-1.6, 0, 3.4)); schau(g.de.leck); await warte(.3); await bild("vulkan"); g.sp.position = g.de.lava[8] + Vector3(0, .3, 0); await warte(.15); soll("Lava wirft hoch", g.sp.v.y > 5); await warte(1.5)
	fuelle(Welt.BETON, 500); g.mat = Welt.BETON; g.form_wahl(0); await hin(g.de.leck + Vector3(-1.9, 0, 3.0)); g.w.auftrag("strang", (g.de.leck - Welt.O) / Welt.V, (g.de.leck - Welt.O) / Welt.V, 2.6, 0, Welt.BETON, 5, 40); await warte(1.2); soll("Beton schmilzt", g.auftrag == 14 and g.w.abstand(g.de.leck) > 0)
	fuelle(Welt.KERAMIK, 900); g.mat = Welt.KERAMIK
	for i in 6: schau(g.de.leck + Vector3(sin(i * 2.0) * .5, .1 * i - .2, cos(i * 2.0) * .5)); spr(true); await warte(.4); spr(false); await warte(.1)
	await warte(.8); soll("Leck gestopft (%d)" % g.menge(g.de.leck, 1.6, Welt.KERAMIK), g.auftrag == 15); await warte(3.0); await bild("vulkan2")
	# Turm für Bruno
	fuelle(Welt.BETON, 1700); g.mat = Welt.BETON; g.form_wahl(5); var br := g.au.bruno.position; await hin(Vector3(26.4, 0, 13.6)); schau(Vector3(25.8, g.w.boden(25.8, 18.4), 18.4)); spr(true); await warte(2.0); await bild("turm1"); spr(false); await warte(3.0); await bild("turm2"); soll("Turm steht (%.1f m), übrig %d" % [g.au._turm(br), g.lager[Welt.BETON]], g.auftrag == 16)
	var tu := Vector3.ZERO; for x in range(-10, 11): for q in range(-10, 11): var h2 := g.w.boden(br.x + x * .8, br.z + q * .8); if h2 > tu.y and g.w.stoff(Vector3(br.x + x * .8, h2 - .1, br.z + q * .8)) == Welt.BETON: tu = Vector3(br.x + x * .8, h2, br.z + q * .8)
	print("Info Turmspitze %s" % tu)
	# Wendelrampe hochlaufen
	var j: Vector3 = g._letzter_turm.m
	var tr: Vector3 = g._letzter_turm.t; g.sp.position = j + tr * 1.4 + Vector3(0, .5, 0); await warte(.3); var wk := atan2(tr.z, tr.x); st = g.t; var ho := 0.0
	schau(Vector3(j.x + tr.x * 1.45, g.sp.auge().y, j.z + tr.z * 1.45)); g.stick = Vector2(0, 1); await bis(func() -> bool: return Vector2(g.sp.position.x - j.x, g.sp.position.z - j.z).length() < 1.6, 2.5); g.stick = Vector2.ZERO; print("Info drin %s Turm %s" % [g.sp.position - j, tr])
	while g.t - st < 14:
		var q := g.sp.position - j; var wq := atan2(q.z, q.x) + .55; schau(Vector3(j.x + cos(wq) * 1.42, g.sp.auge().y, j.z + sin(wq) * 1.42)); g.stick = Vector2(0, .75); await get_tree().process_frame; ho = maxf(ho, g.sp.position.y - j.y)
		if absf(g.t - st - 2.2) < .02: await bild("wendel")
	g.stick = Vector2.ZERO; soll("Wendelrampe begehbar (%.1f m hoch)" % ho, ho > 3.5); await bild("turm3")
	# Kletterhonig und Wolkenwatte
	await hol("honig", 1); soll("Honig gefunden", g.taschen.honig >= 1); fuelle(Welt.HONIG, 400); fuelle(Welt.WOLKE, 400); var wo2 := Vector3(-11, g.w.boden(-11, 5), 5); var wk2 := (wo2 - Welt.O) / Welt.V; await hin(Vector3(-10, 0, 0)); var hy := g.w.boden(-8, 0); g.w.auftrag("wand", (Vector3(-8, hy, -2) - Welt.O) / Welt.V, (Vector3(-8, hy, 2) - Welt.O) / Welt.V, .95, 8, Welt.HONIG, 5, 45); g.w.auftrag("strang", wk2, wk2, 3.6, 0, Welt.WOLKE, 5, 40); await warte(.3); schau(Vector3(-7, g.sp.auge().y, 0)); var y1 := g.sp.position.y; g.stick = Vector2(0, 1); var y2 := y1; for i in 60: await warte(.02); y2 = maxf(y2, g.sp.position.y)
	g.stick = Vector2.ZERO; soll("Honigwand erklettert (%.1f m)" % (y2 - y1), y2 - y1 > 2); g.sp.position = wo2 + Vector3(0, 2.6, 0); g.sp.v = Vector3.ZERO; y2 = 0; for i in 60: await warte(.03); y2 = maxf(y2, g.sp.v.y)
	soll("Wolkenwatte schwebt (%.1f s)" % g.sp.schwebe, y2 > 5 and g.sp.schwebe > 0)
	# Schaf, Rückgängig, Röhre
	var sf: Dictionary = g.de.schafe[1]; await hin(sf.n.position + Vector3(2.2, 0, 1)); schau(sf.n.position + Vector3(0, .6, 0)); await warte(.1); await bild("schaf"); for i in 30: schau(sf.n.position + Vector3(0, .6, 0)); sau(true); await warte(.1); if g.taschen.watte >= 1: break
	sau(false); await warte(.1); soll("Schaf geschoren", g.taschen.watte >= 1)
	fuelle(Welt.BETON, 900); g.mat = Welt.BETON; await hin(Vector3(-2, 0, 1)); schau(Vector3(-6, 9, -4)); g.form_wahl(6); var vor := g.w.S.duplicate(); var lb: int = g.lager[Welt.BETON]; spr(true); await warte(.5); await bild("roehre1"); spr(false); await warte(2.0); var ge := vor != g.w.S; await bild("roehre2"); await knopf("zurueck"); await warte(.5); soll("Röhre gebaut und zurückgenommen (%d, %d)" % [lb, g.lager[Welt.BETON]], ge and vor == g.w.S and g.lager[Welt.BETON] == lb)
	# Wolkeninsel, Regenbogen, Fest
	g.sp.position = g.au.nuri.position + Vector3(2.5, .3, 2); g.sp.v = Vector3.ZERO; await warte(1.0); soll("Bei Nuri", g.auftrag == 17); fuelle(Welt.REGEN, 600); g.mat = Welt.REGEN; g.form_wahl(0); schau(g.au.nuri.position + Vector3(-2, .4, -2)); spr(true); for i in 26: g.sp.dreh += .05; await warte(.05)
	spr(false); await warte(1.0); soll("Regenbogen gesprüht (%d)" % g.menge(g.au.nuri.position, 7, Welt.REGEN), g.auftrag == 18); schau(Vector3(17, 28, -20)); await warte(.3); await bild("regenbogen")
	await hin(g.au.rita.position + Vector3(1, 0, 6.5)); await warte(1.0); schau(g.au.rita.position + Vector3(0, 4, 0)); await warte(9.0); await bild("fest"); await warte(15.0); soll("Fest gefeiert", g.auftrag == 19)
	for i in 3: g.form_wahl(0)
	await knopf("buch"); await warte(.2); await bild("buch"); soll("Buch offen, Erfolge %s" % g.au.stand, g.stand == "buch"); await knopf("zu"); soll("Buch zu", g.stand == "spiel")
	# Wand und Knall
	fuelle(Welt.KERAMIK, 900); g.mat = Welt.KERAMIK; await hin(Vector3(-2, 0, 11)); g.form_wahl(2); schau(g.sp.auge() + Vector3(-1.5, -1.0, -2)); spr(true); for i in 30: g.sp.dreh -= .035; await warte(.05)
	spr(false); await warte(.8); await bild("wand"); soll("Wand aus Keramik %d" % g.menge(g.sp.position, 6, Welt.KERAMIK), g.menge(g.sp.position, 6, Welt.KERAMIK) > 90)
	g.de.mischer.position = Vector3(1.5, 7, 9.5); g.de.mischer.tempo = 0; g.taschen.glut = 1; g.taschen.saft = 1; await misch("glut", "saft"); await warte(.3); soll("Knall schleudert weg", g.entdeckt.has(-1)); await warte(3)
	# Graben unter sich, dann nicht feststecken
	await hin(Vector3(7, 0, 6)); schau(g.sp.position + Vector3(.1, -1, .1)); sau(true); await warte(4); sau(false); var y := g.sp.position.y; g.form_wahl(1); soll("Loch gegraben bis %.1f" % y, y < 5.5 and g.w.abstand(g.sp.position + Vector3(0, .9, 0)) > .1)
	print("Info Teilnetz %.2f ms" % g.w.ms); print("Fehler: %d" % fehler); get_tree().quit()
