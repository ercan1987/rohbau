extends Node
## Ein ehrlicher Testspieler: bewegt nur Haken und Winkel, setzt ab, spannt Seile. Prüft Ablauf und Physik
var g: Spiel
var fehler := 0
var zeit := 0.0
var bilder := false
var klug := true
var a_ := OS.get_cmdline_user_args()
func soll(n: String, ok: bool) -> void: print(("OK " if ok else "FEHLER ") + n); if not ok: fehler += 1
func bild(n: String) -> void: if bilder: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/hh_%s.png" % n)
func phy(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func bis(f: Callable, s: float) -> bool:
	for i in int(s * 60):
		if f.call(): return true
		await get_tree().physics_frame
	return f.call()
## Oberkante des Hauses als Höhenprofil, daraus der beste ebene Platz
func platz(id: String) -> Vector2:
	var br := Teile.maß(id); var uh: Array = []
	for x in g.teile: if x != g.last: uh.append_array(x.hüllen())
	var best := Vector2(0, 0); var bw := INF
	for i in 41:
		var cx := -5.0 + i * .25; if cx + br.position.x < -6.8 or cx + br.end.x > 6.8: continue
		var hs: Array = []
		for j in 9:
			var px: float = cx + lerpf(br.position.x + .15, br.end.x - .15, j / 8.0); var y := 0.0
			for h: PackedVector2Array in uh:
				for k in h.size(): var c: Variant = Geometry2D.segment_intersects_segment(h[k], h[(k + 1) % h.size()], Vector2(px, -1), Vector2(px, 90)); if c: y = maxf(y, c.y)
			hs.append(y)
		var st: float = clampf((hs[8] - hs[0]) / (br.size.x - .3), -.25, .25); var gl: Array = []
		for j in 9: gl.append(hs[j] - st * (j - 4) / 8.0 * (br.size.x - .3))
		var m: float = gl.max(); var lx := 9; var rx := -1
		for j in 9: if m - gl[j] < .2: lx = mini(lx, j); rx = maxi(rx, j)
		var w := m * 1.0 + (8 - (rx - lx)) * .5 + (0.0 if lx < 4 and rx > 4 else 8.0) + absf(cx) * .12 + absf(st) * 2; m = hs.max()
		if not klug: w = absf(cx) + randf()
		if w < bw: bw = w; best = Vector2(cx, m)
	return best
func setze(i: int) -> void:
	var id: String = g.angebot[i]; g.hud.tippe(g.hud._kn["k%d" % i].get_center()) if g.hud._kn.has("k%d" % i) else g.nimm(id)
	if g.last == null: g.nimm(id)
	var x := g.last; var p := platz(id); var r := Teile.maß(id); g.zeig = Vector2(p.x, maxf(g.hoehe, p.y) - r.position.y + 2.5)
	await bis(func() -> bool: return absf(x.position.x - p.x) < .12 and absf(x.linear_velocity.x) < .15, 9)
	g.zeig.y = p.y - r.position.y - .15; await bis(func() -> bool: return x.unten() < p.y + .12 and absf(x.linear_velocity.y) < .1, 6); await phy(.3)
	if "--genau" in a_: print("Info vor Loslassen %s ziel %.2f/%.2f ist %.2f/%.2f winkel %.1f v %.2f" % [id, p.x, p.y, x.position.x, x.unten(), rad_to_deg(x.neigung()), x.linear_velocity.length()])
	g.los(); await bis(func() -> bool: return x.zustand == "drin", 5)
	print("Info %s bei %.1f/%.1f, Neigung %.0f Grad, drin %s, Haus %.1f m" % [id, x.position.x, x.position.y, rad_to_deg(x.neigung()), x.zustand == "drin", g.hoehe])
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); bilder = "--bilder" in a; klug = not "--dumm" in a
	for x in a: if x.split("x").size() == 2 and x.split("x")[0].is_valid_int(): get_window().size = Vector2i(int(x.split("x")[0]), int(x.split("x")[1]))
	var sd := 3
	for x in a: if x.begins_with("seed="): sd = int(x.substr(5))
	seed(sd); Engine.time_scale = 1; Engine.max_physics_steps_per_frame = 60
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await phy(.5); g.starte(); await phy(.3); await bild("wahl")
	soll("Spiel beginnt mit drei Karten", g.angebot.size() == 3)
	var tage := 4
	for x in a: if x.begins_with("tage="): tage = int(x.substr(5))
	for t in tage:
		var n := 0
		while g.stand == "wahl" and g.rest > 0:
			var bi := 0; var bw := -INF
			for i in g.angebot.size(): var r := Teile.maß(g.angebot[i]); var w := r.size.x * r.size.y * .1 + (4.0 if g.angebot[i] in ["ubahn", "buch", "oma", "probe", "baecker"] else -2.0 if g.angebot[i] in ["halle", "bad"] else 0.0) - (3.0 if g.angebot[i] in ["stern", "kirche", "garten", "sauna"] and g.rest > 1 else 0.0); if w > bw: bw = w; bi = i
			if t == 0 and n == 1 and bilder: _mitte()
			await setze(bi); n += 1
		await phy(1.0); await bild("tag%d" % g.tag)
		var vor := g.hoehe
		var hilfe := not "--ohne" in a
		if hilfe and g.geld >= 240 and t >= 2: for s in [-1.0, 1.0]: var o: Teil = g.teile.filter(func(x: Teil) -> bool: return x.im_haus).reduce(func(u: Teil, v: Teil) -> Teil: return u if u.oben() > v.oben() else v); g.werkzeug = "seil"; g.spanne(o, Vector2(o.position.x + s, o.position.y))
		var fl := g.fugen_frei(); if hilfe and fl.size() and g.geld >= 80: fl.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return u.p.y > v.p.y); g.betoniere(fl[0])
		g.feierabend(); await phy(3 + g.ab.zeit * .5); await bild("abend%d" % g.tag)
		var ok: bool = await bis(func() -> bool: return g.stand == "bilanz", 40); soll("Abend %d endet" % g.tag, ok); await phy(1.5); await bild("bilanz%d" % g.tag)
		print("Tag %d: %s, vorher %.1f m, nachher %.1f m, Geld %d, froh %d, sauer %d, abgestürzt %d, Fugen %d" % [g.tag, g.ab.name, vor, g.hoehe, g.geld, g.bericht.froh, g.bericht.sauer, g.abgestuerzt, g.fugen.size()])
		g.weiter(); await phy(.5)
	# Nehmen, drehen, wieder abstellen
	var x: Teil = g.teile.filter(func(y: Teil) -> bool: return y.im_haus).reduce(func(u: Teil, v: Teil) -> Teil: return u if u.oben() > v.oben() else v); g.greife(x); g.zeig = x_hoch(x); g.drehe(1); await phy(6); print("Info gegriffen: %s Winkel %.2f soll %.2f, Ort %s, Ziel %s" % [x.id, x.rotation.z, g.soll, x.position, g.zeig]); soll("Teil lässt sich wieder greifen und drehen", absf(wrapf(x.rotation.z - g.soll, -PI, PI)) < .12); g.los()
	print("Fehler: %d" % fehler); get_tree().quit()
func _mitte() -> void: await phy(3.2); await bild("haken")
func x_hoch(x: Teil) -> Vector2: return Vector2(x.position.x, x.position.y + 3)
