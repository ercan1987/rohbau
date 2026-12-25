extends Node
## Baut aus jedem Stoff ein Fahrzeug und fährt es: Tempo, Sprung, Wasser, Hang. Dann ein Rennen und ein Regenschauer.  tests/lauf.sh flitzer schnell
var g: Spiel
var fehler := 0
func warte(s: float) -> void: var z := g.t + s; while g.t < z: await get_tree().process_frame
func soll(n: String, ok: bool) -> void: print(("OK " if ok else "FEHLER ") + n); if not ok: fehler += 1
func bild(n: String) -> void: if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/in_%s.png" % n)
func schau(p: Vector3) -> void: var d := (p - g.sp.auge()).normalized(); g.sp.dreh = atan2(-d.x, -d.z); g.sp.neig = asin(d.y)
func klumpen(p: Vector3, m: int) -> void:
	for e: Array in [[Vector3(-.5, .3, 0), Vector3(.5, .3, 0)], [Vector3(-.9, .1, 0), Vector3(.9, .1, 0)], [Vector3(0, .9, 0), Vector3(.1, .9, 0)]]:
		var A: Vector3 = (p + e[0] - Welt.O) / Welt.V; var B: Vector3 = (p + e[1] - Welt.O) / Welt.V; g.w.auftrag("strang", A, B, .5 / Welt.V, 0, m, int(minf(A.y, B.y) - 5), int(maxf(A.y, B.y) + 5))
	while not g.w.fertig(): await get_tree().process_frame
func _ready() -> void:
	var kurz := DisplayServer.get_name() != "headless"; if kurz: get_window().size = Vector2i(960, 540)
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); for i in 4: await get_tree().process_frame
	g.los(); g.au.nachbarn(); g.auftrag = 13; g.formen_frei = 9; for x in g.leute: x.hat_haus = true
	if "--foto" in OS.get_cmdline_user_args():      # Parkplatz: vier Fahrzeuge von vorn
		var i := 0; g.sp.position = Vector3(-11, 0, 9)
		for e: Array in [[Welt.GUMMI, 1.0], [Welt.TURBO, 1.5], [Welt.GLAS, 1.1]]:
			var p := Vector3(-10.5 + i * 3.6, 0, 6.5 + i % 2 * .8); p.y = g.w.boden(p.x, p.z); for t: Array in [[Vector3(0, .5, -e[1]), Vector3(0, .5, e[1]), .55], [Vector3(-.5, .4, 0), Vector3(.5, .4, 0), .6], [Vector3(0, 1.2, -.3 * e[1]), Vector3(0, 1.2, .2), .5]]: var A: Vector3 = (p + t[0] - Welt.O) / Welt.V; var B: Vector3 = (p + t[1] - Welt.O) / Welt.V; g.w.auftrag("strang", A, B, t[2] / Welt.V, 0, e[0], int(A.y - 6), int(A.y + 6))
			while not g.w.fertig(): await get_tree().process_frame
			var v: Variant = g.w.kopiere(p + Vector3(0, .6, 0), 2.4, null, 6); g.w.entferne(v); var f := g.flitzer_neu(v, p + Vector3(0, .2, 0), .25 - i * .2); f.vy = 0; i += 1
		for d: Dictionary in g.de.dinge: if d.art == "baum" and Vector2(d.p.x + 7, d.p.z - 9).length() < 6: d.weg = 99; d.k = 0; g.de.setze(d)
		g.sp.position = Vector3(-7, g.w.boden(-7, 12.4) + .1, 12.4); schau(Vector3(-7, 7.2, 7)); g.auftrag = 21; await warte(1.5); await bild("park"); g._nah_f = g.eigene[1]; g.steig(); await warte(.6); g.stick = Vector2(.3, 1); await warte(.7); await bild("fahren"); get_tree().quit(); return
	var werte := {}; var ort := Vector3(-9.5, 0, 8.5); ort.y = g.w.boden(ort.x, ort.z); g.de.mischer.position = Vector3(-14, 7, 2)
	for m: int in [Welt.BETON, Welt.GUMMI, Welt.SEIFE, Welt.TURBO, Welt.WOLKE, Welt.KERAMIK, Welt.HONIG, Welt.REGEN, Welt.GLAS, Welt.LEUCHT, Welt.MOOS]:
		if kurz and not m in [Welt.GUMMI, Welt.KERAMIK, Welt.REGEN]: continue
		await klumpen(ort, m); g.sp.position = ort + Vector3(3.4, .4, 2.6); g.sp.v = Vector3.ZERO; g.form = 8; schau(ort + Vector3(0, .5, 0)); await warte(.2); var vorher := g.menge(ort, 3.0, m)
		g.spruehen = true; await warte(.7); if m == Welt.GUMMI: await bild("flitz0")
		g.spruehen = false; await warte(.1); if m == Welt.GUMMI: await warte(.5); g.sp.position = g.eigene[-1].position + Vector3(2.6, .4, 2.6) if g.eigene else g.sp.position; g.sp.v = Vector3.ZERO; if g.eigene: schau(g.eigene[-1].position + Vector3(0, .8, 0)); await warte(.1); await bild("flitz1")
		if g.eigene.is_empty(): soll("Fahrzeug aus %s" % Welt.NAME[m], false); continue
		var f: Fahrzeug = g.eigene[-1]; while not g.w.fertig(): await get_tree().process_frame
		var rest := g.menge(ort, 3.0, m); await warte(4.0 if m == Welt.WOLKE else 1.2); var gut: bool = vorher > 30 and rest < vorher * .08 and f.bau.haupt == m
		# Hupfhöhe
		var y0 := f.position.y; f.huepf(); var hp := 0.0; for i in 90: await get_tree().process_frame; f.schritt(1 / 60.0, 0, 0); hp = maxf(hp, f.position.y - y0)
		# Tempo auf dem Wasser und auf ebener Bahn (Betonfläche in der Luft)
		f.position = Vector3(0, Welt.WASSER - .8, 34); f.gier = PI / 2; f._kurs = f.gier; f.tempo = 0; f.vy = 0; for i in 150: f.schritt(1 / 60.0, 1, 0)
		var na := f.tempo; f.position = ort; f.position.y += .3; f.tempo = 0; f.vy = 0
		g._nah_f = f; g.steig(); await warte(.1); if m in [Welt.GUMMI, Welt.KERAMIK, Welt.REGEN]: g.stick = Vector2(0, 1); await warte(1.0); await bild("flitz_%d" % m); g.stick = Vector2.ZERO
		g.steig(); await warte(.1); werte[m] = [hp, na]; soll("%s: %d Zellen, Rest %d, hüpft %.1f m, im Wasser %.0f km/h, %s" % [f.fahrname(), vorher, rest, hp, na * 3.6, f.bau.n], gut and hp > .8 and g.sp.faehrt == null)
		# Aufräumen: zerlegen gibt Material zurück
		var l0: int = g.lager.get(m, 0); g.zerlege(f); soll("  zerlegt, %d zurück" % (g.lager[m] - l0), g.lager[m] > l0 and g.eigene.is_empty())
	if not kurz: soll("Stoffe fahren sich verschieden", werte[Welt.GUMMI][0] > werte[Welt.BETON][0] * 1.8 and werte[Welt.WOLKE][0] > 3 and werte[Welt.KERAMIK][1] > werte[Welt.BETON][1] * 1.8)
	# Rennen: Kiris Strecke zu Fuß abstecken, dann mit dem Mischer fahren
	g.rennen.strecke(); var T := g.rennen.tore(); soll("Kiris Strecke: %d Tore, Kiri braucht %.0f s" % [T.size(), g.rennen.best.zeit], T.size() >= 5 and g.rennen.best.zeit > 8)
	var f := g.de.mischer; f.position = T[0].p - Basis(Vector3.UP, T[0].d) * Vector3(0, 0, 3.2); f.position.y = g.w.boden(f.position.x, f.position.z); f.gier = T[0].d; f._kurs = f.gier; f.tempo = 0; g.au.nr = 13; g._nah_f = f; g.steig(); await warte(.1); var s0 := g.t; var fest := 0.0; var foto := false
	while g.t - s0 < 120:
		await get_tree().process_frame; var zi: Variant = g.rennen.ziel(); if zi == null: zi = T[0].p; if g.rennen.siege or (g.t - s0 > 12 and not g.rennen.an): print("Info Ende: %s, Tor %d, Zeit %.1f, Meldung %s" % [g.rennen.an, g.rennen.i, g.rennen.zeit, g.hud._sag]); break
		if g.rennen.i == 2 and not foto: foto = true; await bild("rennen")
		var d: Vector3 = zi - f.position; var wi := wrapf(atan2(d.x, d.z) - f.gier, -PI, PI)
		if f.rumms > .2 or fest > 1.5: g.stick = Vector2(.9, -1); await warte(1.1); fest = 0
		else: g.stick = Vector2(clampf(-wi * 2, -1, 1), 1 if absf(wi) < .8 else .4)
		fest = fest + .016 if absf(f.tempo) < .6 else 0.0
	g.stick = Vector2.ZERO; soll("Rennen gefahren in %.1f s, gewonnen: %d, Geist %d Punkte" % [g.rennen.best.zeit, g.rennen.siege, g.rennen.best.spur.size()], g.rennen.siege == 1 and g.rennen.best.wer == "deine Bestzeit")
	# Zweiter Versuch: Geist fährt mit
	g.steig(); await warte(.2); g.sp.position = T[0].p + Basis(Vector3.UP, T[0].d) * Vector3(0, .3, -1.2); await warte(.2); g.sp.position = T[0].p + Basis(Vector3.UP, T[0].d) * Vector3(0, .3, 1.2); await warte(.8); soll("Geist fährt mit", g.rennen.an and g.rennen._geist.visible)
	# Regen
	g.wetter.schauer(true); g.sp.position = ort + Vector3(0, .3, 0); schau(Vector3(0, 7.5, 0)); await warte(5); await bild("regen"); soll("Regen fällt, Pflanzen wachsen schneller", g.wetter.regen > .95 and g.wetter._netz.visible and g.de.regen > .9)
	var p := g.sp.position; var q := (p - Welt.O) / Welt.V; g.w.auftrag("kuppel", q, q, .95, 8, Welt.BETON, int(q.y - 4), int(q.y + 13)); await warte(1); soll("Unterm Dach bleibt es trocken", g.wetter.dach == 1.0)
	g.wetter.schauer(false); await warte(5); soll("Danach Regenbogen", g.de.bogen.visible and g.wetter.regen < .05); g.wetter.bogen = 0; await warte(.1); soll("Regenbogen vergeht", not g.de.bogen.visible)
	# Kletterwand: der Kleber kommt hoch, der Brocken nicht
	if not kurz:
		ort = Vector3(1, g.w.boden(1, 11), 11); g.sp.faehrt = null
		for e: Array in [[Welt.HONIG, true], [Welt.BETON, false]]:
			await klumpen(ort, e[0]); g.sp.position = ort + Vector3(3.4, .4, 2.6); schau(ort + Vector3(0, .5, 0)); await warte(.2); g.spruehen = true; await warte(.7); g.spruehen = false; await warte(.6); var kf: Fahrzeug = g.eigene[-1]
			var wp := Vector3(-15.0, 0, 0); wp.y = g.w.boden(wp.x, wp.z); if e[1]: var A := (wp + Vector3(-3, 0, 0) - Welt.O) / Welt.V; var B := (wp + Vector3(3, 0, 0) - Welt.O) / Welt.V; for i in 6: g.w.auftrag("wand", A + Vector3(0, 0, -i * 2), B + Vector3(0, 0, -i * 2), .95, 11, Welt.BETON, 5, 60)
			kf.position = Vector3(-15.0, g.w.boden(-15.0, 6) + .1, 6); kf.gier = PI; kf._kurs = PI; kf.tempo = 0; var y0 := kf.position.y; var mx := 0.0; for i in 200: kf.schritt(1 / 60.0, 1, 0); mx = maxf(mx, kf.position.y - y0)
			soll("%s an der Wand: %.1f m hoch" % [kf.fahrname(), mx], (mx > 3) == e[1]); g.zerlege(kf)
	print("Fehler: %d" % fehler); get_tree().quit()
