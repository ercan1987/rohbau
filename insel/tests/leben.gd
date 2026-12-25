extends Node
## Schauen sich Bewohner Gebautes an, nutzen sie Möbel und Trampoline, finden sie zurück?  tests/lauf.sh leben schnell   oder ohne schnell mit Fotos
var g: Spiel
func warte(s: float) -> void: var z := g.t + s; while g.t < z: await get_tree().process_frame
func bild(n: String) -> void: if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/in_%s.png" % n)
func schau(p: Vector3) -> void: var d := (p - g.sp.auge()).normalized(); g.sp.dreh = atan2(-d.x, -d.z); g.sp.neig = asin(d.y)
func _ready() -> void:
	if DisplayServer.get_name() != "headless": get_window().size = Vector2i(960, 540)
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame; g.los(); g.au.nachbarn(); g.auftrag = 13; g.formen_frei = 7
	for x in g.leute: x.hat_haus = true
	await warte(9); var fehler := 0; var mi := Vector3(0, 0, 9); mi.y = g.w.boden(0, 9); g.de.mischer.position = Vector3(-6, 7, 13)
	g.sp.position = Vector3(2, g.w.boden(2, 14) + .1, 14); schau(mi + Vector3(0, .6, 0))
	for e: Array in [["hocker", Vector2(1.5, 8.5)], ["bett", Vector2(-1.5, 7.5)], ["teppich", Vector2(3, 7)]]: g._stelle(e[0], Welt.GUMMI, Vector3(e[1].x, g.w.boden(e[1].x, e[1].y), e[1].y), .4)
	for i in 8: var p := Vector3(-4.0 + i * .4, 0, 10); p.y = g.w.boden(p.x, p.z) + .05; g.jobs.append({"f": "strang", "a": (p - Welt.O) / Welt.V, "b": (p + Vector3(.5, 0, 0) - Welt.O) / Welt.V, "r": .6 / Welt.V, "h": 0.0, "m": Welt.GUMMI, "y": int((p.y - .8) / Welt.V), "y1": int((p.y + .9) / Welt.V), "p": p}); g.lager[Welt.GUMMI] = 500
	var sass := {}; var sprang := {}; var kam := {}; var fern := 0.0; var foto := 0
	var bis := g.t + 100
	while g.t < bis:
		await get_tree().process_frame
		for x in g.leute:
			if x.platz: sass[x.platz.art] = true
			if x.huepft and x._y > 2: sprang[x.name_] = true
			if not x.tut.is_empty() and x.tut.ph == 1: kam[x.name_] = true
		if DisplayServer.get_name() != "headless":
			var sitzt := g.leute.filter(func(x: Kiesel) -> bool: return x.platz or (x.huepft and x._y > 3)).size(); if sitzt >= 2 and foto < 3 and g.t > bis - 100 + foto * 12: await bild("leben%d" % foto); foto += 1
			if foto >= 3: break
	for x in g.leute: if x.tut.is_empty() and x.weg.is_empty() and x.position.distance_to(g.sp.position) < 28: fern = maxf(fern, Vector2(x.position.x, x.position.z).distance_to(x.heim))
	for b in g.au.bauten: print("Info Bau ", b.f, " ", b.m, " ", b.p, " wer ", b.wer)
	for x in g.leute: print("Info ", x.name_, " ", x.position, " ", x.tut.get("ph"))
	print("Info besessen %s, gesprungen %s, geschaut %s, weitester Abstand von zu Hause %.1f" % [sass.keys(), sprang.keys(), kam.keys(), fern])
	for e: Array in [["Möbel benutzt", sass.size() >= 2], ["Trampolin benutzt", sprang.size() >= 1], ["Mehrere schauen", kam.size() >= 3], ["Finden heim", fern < 7]]: print(("OK " if e[1] else "FEHLER ") + e[0]); fehler += 0 if e[1] else 1
	print("Fehler: %d" % fehler); get_tree().quit()
