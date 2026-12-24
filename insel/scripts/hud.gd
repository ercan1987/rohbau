class_name Hud
extends Control
## Anzeige: Auftrag, Wegweiser, Material- und Formenwahl, Mischer, Fingersteuerung. Alles rund
var g: Spiel
var fett: Font = load("res://assets/fonts/titel.woff2")
var text: Font = load("res://assets/fonts/text.woff2")
var safe_k := 1.0
var alt := false
var neu_t := 0.0
var blitz := 0.0
var _sag := ""
var _sag_t := 0.0
var _plus: Array = []
var _sb := {}
var _kn := {}
const HELL := Color("fff6ec")
const TIN := Color("2b2640")
const KOR := Color("ff7a5c")
const GELB := Color("ffc53d")
const TUE := Color("2fa9a0")
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func sage(s: String) -> void: _sag = s; _sag_t = 3.4
func plus(a: String) -> void: _plus.append([a, 0.0]); sage({"pilz": "Leuchtpilz!", "saft": "Blubberbeere!", "glut": "Glutstein! Heiß!"}[a] + " Ab damit in den Mischer")
func _process(dt: float) -> void: _sag_t -= dt; neu_t += dt; blitz = maxf(0, blitz - dt * 1.4); queue_redraw()
func flaeche() -> Rect2: var i := g.info; return Rect2(Vector2(i.get("l", 0.0), i.get("t", 0.0)) * safe_k, size - Vector2(float(i.get("l", 0.0)) + float(i.get("r", 0.0)), float(i.get("t", 0.0)) + float(i.get("b", 0.0)) * .7) * safe_k)
func kasten(r: Rect2, c: Color, rad := 18) -> void:
	var k := [c, rad]
	if not _sb.has(k):
		if _sb.size() > 200: _sb.clear()
		var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad); s.anti_aliasing_size = .8; _sb[k] = s
	draw_style_box(_sb[k], r)
func kreis(p: Vector2, r: float, c: Color) -> void: draw_circle(p, r, c, true, -1, true)
func tx(f: Font, p: Vector2, s: String, z: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, b := -1.0) -> void: draw_string(f, p, s, al, b, z, c)
func breit(f: Font, s: String, z: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
func _draw() -> void:
	_kn.clear(); var a := flaeche(); var hoch := size.x < size.y
	if g.stand == "titel": _titel(a, hoch); return
	if g.stand == "misch": _mischer(a, hoch); return
	var x := g.texte(); _wegweiser(a, x); _auftrag(a, x, hoch); _kreuz(); _formen(a, hoch); _vorrat(a, hoch); if g.hand(): _finger(a, hoch)
	var m := Vector2(a.end.x - 28, a.position.y + 28); _kn["ton"] = Rect2(m - Vector2.ONE * 24, Vector2.ONE * 48); kreis(m, 19, Color(TIN, .75)); _ton(m)
	if g._nah:
		var s := "Mischen" if g.hand() else "E: Mischen"; var b := breit(fett, s, 22) + 44; var r := Rect2(size.x / 2 - b / 2, a.end.y - (158 if not hoch else 344), b, 50); _kn["misch"] = r.grow(8); kasten(Rect2(r.position + Vector2(0, 4), r.size), TIN, 25); kasten(r, GELB, 25); tx(fett, r.position + Vector2(0, 33), s, 22, TIN, HORIZONTAL_ALIGNMENT_CENTER, b)
	_meldung(a, hoch)
	if blitz > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, .95, .85, blitz))
func _meldung(a: Rect2, hoch: bool) -> void:
	if _sag_t <= 0: return
	var z := 20; while breit(text, _sag, z) > a.size.x - 50 and z > 12: z -= 1
	var b := breit(text, _sag, z) + 34; var al := minf(1, _sag_t * 3); var y := size.y * (.36 if hoch else .34); kasten(Rect2(size.x / 2 - b / 2, y, b, 40), Color(TIN, .85 * al), 20); tx(text, Vector2(size.x / 2 - b / 2 + 17, y + 27), _sag, z, Color(HELL, al))
func _ton(m: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([m + Vector2(-9, -4), m + Vector2(-5, -4), m + Vector2(1, -9), m + Vector2(1, 9), m + Vector2(-5, 4), m + Vector2(-9, 4)]), HELL)
	if Sfx.on: draw_arc(m + Vector2(2, 0), 6, -.9, .9, 8, HELL, 2.4, true)
	else: draw_line(m + Vector2(4, -4), m + Vector2(11, 4), KOR, 3, true); draw_line(m + Vector2(11, -4), m + Vector2(4, 4), KOR, 3, true)
func _kreuz() -> void:
	var c := size / 2; var f := KOR if g.saugen else Color(Welt.FARBE[g.mat]); var r := 11.0 + (sin(g.t * 30) * 2 if g.saugen or g.spruehen else 0.0); draw_arc(c, r, 0, TAU, 32, Color(TIN, .5), 5, true); draw_arc(c, r, 0, TAU, 32, HELL, 2.5, true); kreis(c, 3.4, TIN); kreis(c, 2.4, f)
func _auftrag(a: Rect2, x: Dictionary, hoch: bool) -> void:
	var b := minf(a.size.x - 76, 470); var z := 18 if b > 380 else 16; var zt := 14; var h1 := text.get_multiline_string_size(x.t, HORIZONTAL_ALIGNMENT_LEFT, b - 78, z).y; var h2 := text.get_multiline_string_size(x.tipp, HORIZONTAL_ALIGNMENT_LEFT, b - 78, zt).y; var h := h1 + h2 + 20 + (12 if x.k >= 0 else 0); var k := 1 - pow(1 - minf(1, neu_t * 2), 3); var p := a.position + Vector2(10, 10 - (1 - k) * (h + 30))
	kasten(Rect2(p + Vector2(0, 3), Vector2(b, h)), Color(TIN, .5), 24); kasten(Rect2(p, Vector2(b, h)), HELL, 24); var m := p + Vector2(34, minf(h / 2, 40)); _kopf(m, x.wer)
	draw_multiline_string(text, p + Vector2(66, 10 + z), x.t, HORIZONTAL_ALIGNMENT_LEFT, b - 78, z, -1, TIN); draw_multiline_string(text, p + Vector2(66, 12 + h1 + zt), x.tipp, HORIZONTAL_ALIGNMENT_LEFT, b - 78, zt, -1, Color("8a5f6e"))
	if x.k >= 0: var r := Rect2(p + Vector2(66, h - 15), Vector2(b - 90, 7)); kasten(r, Color(TIN, .14), 4); if x.k > .02: kasten(Rect2(r.position, Vector2(maxf(7, r.size.x * x.k), 7)), TUE, 4)
func _kopf(m: Vector2, wer: String) -> void:
	var f: Color = {"Rita": Color("ff8a5c"), "Ole": Color("5f8fd0"), "Kiri": Color("7fc7e8"), "Bo": Color("8fcf7a"), "Mina": Color("e8a0d0")}.get(wer, KOR); kreis(m, 24, f); kreis(m + Vector2(0, 3), 15, Color("ffd9b8")); for s in [-6, 6]: kreis(m + Vector2(s, 1), 2.4, TIN)
	draw_arc(m + Vector2(0, 5), 5, .3, PI - .3, 8, TIN, 1.8, true); if wer in ["Rita", "Ole"]: draw_colored_polygon(_bogen(m + Vector2(0, -6), 17, PI, TAU), GELB); draw_line(m + Vector2(-20, -6), m + Vector2(20, -6), GELB, 4, true)
func _bogen(m: Vector2, r: float, a: float, b: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 13: var k := lerpf(a, b, i / 12.0); o.append(m + Vector2(cos(k), sin(k)) * r)
	return o
func _wegweiser(a: Rect2, x: Dictionary) -> void:
	if not x.has("ort"): return
	var o: Vector3 = x.ort; var d := o.distance_to(g.sp.auge()); var c := g.sp.cam; var hinten := c.is_position_behind(o); var p := c.unproject_position(o); var r := a.grow(-60); r.position.y += 60; r.size.y -= 150; var drin := not hinten and r.has_point(p)
	if drin and d < 4: return
	if not drin: var q := (p - size / 2) * (-1.0 if hinten else 1.0); q = q.normalized() * size.length(); p = (size / 2 + q).clamp(r.position, r.end)
	else: p.y += sin(g.t * 4) * 5
	kreis(p, 17, HELL); kreis(p, 14, KOR); if drin: draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 13), p + Vector2(7, 13), p + Vector2(0, 25)]), KOR)
	tx(text, p + Vector2(-17, 5), str(int(d)), 14, HELL, HORIZONTAL_ALIGNMENT_CENTER, 34)
func _blase(p: Vector2, r: float, c: Color, an := false) -> void:
	if an: kreis(p, r + 5, HELL)
	kreis(p, r + 2, TIN); kreis(p, r, c); kreis(p + Vector2(-r * .33, -r * .38), r * .22, Color(1, 1, 1, .55))
func _vorrat(a: Rect2, hoch: bool) -> void:
	var L := g.vorrat(); if L.is_empty(): return
	var hand := g.hand(); var n := L.size(); var s := minf(50.0 if not hand else 46.0, (a.size.x - 30 if hoch or not hand else a.size.x - 420) / n); var rr := minf(17.0, s * .42); var x0 := size.x / 2 - (n - 1) * s / 2; var y := a.end.y - 40
	if hoch and hand: y = a.end.y - 236
	for i in n:
		var m: int = L[i]; var p := Vector2(x0 + i * s, y - (6 if m == g.mat else 0)); _blase(p, rr, Color(Welt.FARBE[m]), m == g.mat); _kn["m%d" % m] = Rect2(p - Vector2(s / 2, 25), Vector2(s, 56)); var q := str(g.lager.get(m, 0)); draw_string_outline(text, p + Vector2(-23, 33), q, HORIZONTAL_ALIGNMENT_CENTER, 46, 12, 5, TIN); tx(text, p + Vector2(-23, 33), q, 12, HELL, HORIZONTAL_ALIGNMENT_CENTER, 46)
	var na: String = Welt.NAME[g.mat]; draw_string_outline(text, Vector2(size.x / 2 - 100, y - 32), na, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, 6, TIN); tx(text, Vector2(size.x / 2 - 100, y - 32), na, 15, HELL, HORIZONTAL_ALIGNMENT_CENTER, 200)
func _formen(a: Rect2, hoch: bool) -> void:
	if g.formen_frei < 2: return
	var x := a.position.x + 36; var y := a.position.y + (150 if not hoch else 170); if size.y < 480: y = a.position.y + 118
	var s := 62.0 if size.y > 480 else 50.0; var r := 24.0 if size.y > 480 else 20.0
	for i in g.formen_frei:
		var p := Vector2(x + (0.0 if size.y > 480 else i * s), y + (i * s if size.y > 480 else 0.0)); _kn["f%d" % i] = Rect2(p - Vector2.ONE * s / 2, Vector2.ONE * s); kreis(p, r + 2, TIN); kreis(p, r, GELB if i == g.form else HELL); var f := TIN
		match i:
			0: draw_polyline(_welle(p, r * .55), f, 5, true)
			1: draw_arc(p + Vector2(0, r * .35), r * .55, PI, TAU, 16, f, 5, true); draw_line(p + Vector2(-r * .7, r * .38), p + Vector2(r * .7, r * .38), f, 3, true)
			2: kasten(Rect2(p - Vector2(r * .55, r * .4), Vector2(r * 1.1, r * .8)), f, 5)
			3: draw_arc(p + Vector2(0, r * .75), r * .8, PI + .5, TAU - .5, 14, f, 5, true)
		if not g.hand(): kreis(p + Vector2(r * .8, -r * .8), 9, TIN); tx(text, p + Vector2(r * .8 - 9, -r * .8 + 4), str(i + 1), 12, HELL, HORIZONTAL_ALIGNMENT_CENTER, 18)
func _welle(p: Vector2, r: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 13: o.append(p + Vector2(lerpf(-r, r, i / 12.0), sin(i * .52) * r * .6))
	return o
func _finger(a: Rect2, hoch: bool) -> void:
	var o := g.stick_o if g._finger.values().has("stick") else Vector2(a.position.x + 86, a.end.y - 92); kreis(o, 52, Color(TIN, .28)); draw_arc(o, 52, 0, TAU, 40, Color(HELL, .6), 3, true); kreis(o + Vector2(g.stick.x, -g.stick.y) * 34, 23, Color(HELL, .85))
	for e: Array in [["spr", Vector2(-62, -72), 42.0, Color(Welt.FARBE[g.mat]), "Sprühen", g.spruehen], ["sau", Vector2(-150, -50), 33.0, KOR, "Saugen", g.saugen], ["hopp", Vector2(-52, -160), 27.0, HELL, "Hopp", false]]:
		var p: Vector2 = a.end + e[1]; var r: float = e[2]; _kn[e[0]] = Rect2(p - Vector2.ONE * (r + 6), Vector2.ONE * (r + 6) * 2); kreis(p, r + 3, TIN); kreis(p, r * (.92 if e[5] else 1.0), e[3]); var z := 14 if r > 30 else 12; tx(text, p + Vector2(-r, z * .36), e[4], z, TIN, HORIZONTAL_ALIGNMENT_CENTER, r * 2)
func knopf_bei(p: Vector2) -> String:
	for n: String in _kn: if (_kn[n] as Rect2).has_point(p): return n
	return ""

func _zbild(p: Vector2, z: String, r: float) -> void:
	match z:
		"sand": _blase(p, r, Color(Welt.FARBE[Welt.SAND]))
		"lehm": _blase(p, r, Color(Welt.FARBE[Welt.LEHM]))
		"stein": _blase(p, r, Color(Welt.FARBE[Welt.STEIN]))
		"pilz": kreis(p, r + 2, TIN); kreis(p, r, Color("3f3a5e")); kasten(Rect2(p + Vector2(-r * .13, 0), Vector2(r * .26, r * .6)), HELL, 4); draw_colored_polygon(_bogen(p + Vector2(0, r * .1), r * .55, PI, TAU), Color(Deko.ZFARBE.pilz))
		"saft": kreis(p, r + 2, TIN); kreis(p, r, Color("ffd6e2")); for q: Vector2 in [Vector2(-.25, .15), Vector2(.28, .1), Vector2(0, -.25)]: kreis(p + q * r, r * .32, Color(Deko.ZFARBE.saft))
		"glut": kreis(p, r + 2, TIN); kreis(p, r, Color("4a2f3f")); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * .65), p + Vector2(r * .35, r * .1), p + Vector2(r * .18, r * .55), p + Vector2(-r * .18, r * .55), p + Vector2(-r * .35, r * .1)]), Color(Deko.ZFARBE.glut))
func _mischer(a: Rect2, hoch: bool) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(TIN, .45)); var b := minf(a.size.x - 20, 560); var h := minf(a.size.y - 16, 450.0 if hoch else 372.0); var r := Rect2(a.get_center() - Vector2(b, h) / 2, Vector2(b, h)); var o := r.position; kasten(Rect2(o + Vector2(0, 6), r.size), TIN, 34); kasten(r, HELL, 34)
	tx(fett, o + Vector2(0, 40), "Betonmischer", 26, KOR, HORIZONTAL_ALIGNMENT_CENTER, b); var c := r.end - Vector2(b - (b - 30), h - 30); _kn["zu"] = Rect2(c - Vector2.ONE * 26, Vector2.ONE * 52); kreis(c, 17, TIN); draw_line(c - Vector2(6, 6), c + Vector2(6, 6), HELL, 4, true); draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), HELL, 4, true)
	# Trommel in der Mitte
	var m := Vector2(o.x + b / 2, o.y + 112); var w := g.misch_t; var dr: float = g.t * (12 if w >= 0 else .8); var sh := Vector2(sin(g.t * 60), cos(g.t * 47)) * (3 if w >= 0 else 0); kreis(m + sh, 52, TIN); kreis(m + sh, 48, KOR)
	for i in 6: var q: float = dr + TAU * i / 6; kreis(m + sh + Vector2(cos(q), sin(q)) * 40, 5, HELL)
	kreis(m + sh, 30, TIN)
	if g.ergebnis > 0 and w < 0: var k := minf(1, g.ergebnis_t * 4); _blase(m, 28 * k, Color(Welt.FARBE[g.ergebnis]))
	for i in 2:
		var p := m + Vector2(-108 if i == 0 else 108, 0)
		if i < g.wahl.size(): var k := clampf(w * 2.5, 0, 1) if w >= 0 else 0.0; _zbild(p.lerp(m, k), g.wahl[i], 26 * (1 - k * .6))
		else: draw_arc(p, 26, 0, TAU, 30, Color(TIN, .25), 3, true); tx(fett, p + Vector2(-26, 9), "?", 24, Color(TIN, .3), HORIZONTAL_ALIGNMENT_CENTER, 52)
	var s := "Wähl zwei Zutaten"; var f := Color("8a5f6e")
	if w >= 0: s = "Rumpel, rumpel ..."
	elif g.ergebnis > 0: s = str(Welt.NAME[g.ergebnis]) + "! " + str(Spiel.KANN[g.ergebnis]); f = TUE.darkened(.25)
	elif g.ergebnis == -2: s = "Bäh. Matsch. Das passt nicht zusammen."; f = KOR.darkened(.15)
	var z := 18; while breit(text, s, z) > b - 30 and z > 11: z -= 1
	tx(text, o + Vector2(0, 190), s, z, f, HORIZONTAL_ALIGNMENT_CENTER, b)
	var n := 3 if hoch else 6; var sp := (b - 20) / n
	for i in 6:
		var e: Array = Spiel.ZUTAT[i]; var p := Vector2(o.x + 10 + sp * (i % n + .5), o.y + 236 + (i / n) * 84); var k := g.menge_von(e[0]); var an: bool = e[0] in g.wahl; _kn["z" + e[0]] = Rect2(p - Vector2(sp / 2, 32), Vector2(sp, 80)); if an: kreis(p, 32, GELB)
		_zbild(p, e[0], 25); if k < 1: kreis(p, 27, Color(HELL, .65))
		tx(text, p + Vector2(-sp / 2, 43), e[1], 13, TIN if k else Color(TIN, .45), HORIZONTAL_ALIGNMENT_CENTER, sp); kreis(p + Vector2(20, -18), 11, TIN if k else Color("b9b0bd")); tx(text, p + Vector2(9, -14), str(mini(k, 99)), 12, HELL, HORIZONTAL_ALIGNMENT_CENTER, 22)
	var y := r.end.y - 28; var L := [Welt.BETON, Welt.GLAS, Welt.GUMMI, Welt.LEUCHT, Welt.KERAMIK, Welt.SEIFE, Welt.MOOS, -1]; tx(text, Vector2(o.x, y - 20), "Entdeckt: %d von 8" % g.entdeckt.size(), 13, Color("8a5f6e"), HORIZONTAL_ALIGNMENT_CENTER, b)
	for i in 8:
		var p := Vector2(o.x + b / 2 + (i - 3.5) * 34, y)
		if g.entdeckt.has(L[i]): _blase(p, 11, Color(Welt.FARBE[L[i]]) if L[i] > 0 else KOR)
		else: draw_arc(p, 11, 0, TAU, 20, Color(TIN, .25), 2, true)
	if _sag_t > 0 and w < 0 and g.ergebnis == 0: tx(text, o + Vector2(0, 66), _sag, 14, KOR, HORIZONTAL_ALIGNMENT_CENTER, b)
func _titel(a: Rect2, hoch: bool) -> void:
	var z := int(minf(a.size.x * .2, a.size.y * .3)); var s := "ROHBAU"; var b := breit(fett, s, z); var x := size.x / 2 - b / 2; var y := a.position.y + a.size.y * (.27 if hoch else .36)
	for i in 6:
		var c := s[i]; var f := [KOR, GELB, TUE, Color("f0688f"), Color("8f7fe0"), KOR][i] as Color; var p := Vector2(x, y + sin(g.t * 1.6 + i * .9) * z * .045); draw_string_outline(fett, p + Vector2(0, z * .05), c, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * .22), TIN); draw_string_outline(fett, p, c, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * .16), HELL); tx(fett, p, c, z, f); x += breit(fett, c, z)
	var u := "Eine Welt ohne Ecken. Form sie dir."; var bu := breit(text, u, 20) + 36; kasten(Rect2(size.x / 2 - bu / 2, y + z * .28, bu, 40), Color(TIN, .85), 20); tx(text, Vector2(size.x / 2 - bu / 2 + 18, y + z * .28 + 27), u, 20, HELL)
	var r := Rect2(size.x / 2 - 130, a.end.y - (130 if not hoch else 210), 260, 64); _kn["start"] = r.grow(20); kasten(Rect2(r.position + Vector2(0, 5), r.size), TIN, 32); kasten(r, GELB, 32); tx(fett, r.position + Vector2(0, 42), "Weiter" if alt else "Los!", 28, TIN, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if alt: var q := Rect2(size.x / 2 - 90, r.end.y + 14, 180, 36); _kn["neu"] = q.grow(4); kasten(q, Color(HELL, .92), 18); tx(text, q.position + Vector2(0, 24), "Neue Insel", 16, TIN, HORIZONTAL_ALIGNMENT_CENTER, 180)
	elif not g.hand(): var h := "WASD laufen, Leertaste springen, links sprühen, rechts saugen"; var bh := breit(text, h, 15) + 28; kasten(Rect2(size.x / 2 - bh / 2, r.end.y + 16, bh, 30), Color(HELL, .92), 15); tx(text, Vector2(size.x / 2 - bh / 2 + 14, r.end.y + 36), h, 15, TIN)
func tippe(p: Vector2) -> bool:
	var n := ""
	for k: String in ["ton", "neu", "start", "zu", "misch"] + _kn.keys(): if _kn.has(k) and (_kn[k] as Rect2).has_point(p): n = k; break
	if n == "": return false
	match n:
		"ton": Sfx.toggle()
		"start": Sfx.play("klick"); g.los()
		"neu": g.neu()
		"zu": g.mische_zu()
		"misch": g.mische_auf()
		_:
			if n[0] == "z": g.zutat(n.substr(1))
			elif n[0] == "f" and n.length() == 2: g.form_wahl(int(n[1]))
			elif n[0] == "m": g.mat = int(n.substr(1)); Sfx.play("klick", -6)
	return true
