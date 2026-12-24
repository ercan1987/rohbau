class_name Hud
extends Control
## Anzeige: Karten vom Lieferwagen, Kranknöpfe, Werkzeuge, Sprechblasen, Höhe, Abrechnung
var g: Spiel
var fett: Font = load("res://assets/fonts/titel.woff2")
var text: Font = load("res://assets/fonts/text.woff2")
var safe_k := 1.0
var bilanz_t := 0.0
var _sag := ""
var _sag_t := 0.0
var _bl: Array = []               # [Teil, Satz, Wert, Zeit]
var _staub: Array = []
var _sterne: Array = []
var _sb := {}
var _kn := {}
var _ka: Array[String] = []
var _ka_t := 0.0
var _vp: Array[SubViewport] = []
var _bild: Array[Node3D] = []
const PAPIER := Color("fbf4e6")
const TINTE := Color("1e2340")
const ROT := Color("e8482f")
const GELB := Color("f2b21e")
const GRUEN := Color("2fa36b")
const GRAU := Color("77798c")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	for i in 3:
		var v := SubViewport.new(); v.size = Vector2i(300, 190); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(v); _vp.append(v)
		var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 5; v.add_child(c); c.look_at_from_position(Vector3(5, 3.2, 20), Vector3.ZERO); _bild.append(null)
func karten(k: Array) -> void:
	_ka.assign(k); _ka_t = 0
	for i in _ka.size():
		if _bild[i]: _bild[i].queue_free()
		var m := g.b.haus.duplicate(); m.set_shader_parameter("nacht", 0.0); _bild[i] = Teil.bild(_ka[i], m); _vp[i].add_child(_bild[i]); var r := Teile.maß(_ka[i]).size; (_vp[i].get_child(0) as Camera3D).size = maxf(r.y + 1.3, (r.x + 1.7) / 300 * 190); _vp[i].render_target_update_mode = SubViewport.UPDATE_ONCE
func sage(s: String) -> void: _sag = s; _sag_t = 3.6
func blase(x: Teil, s: String, w: int) -> void:
	for e: Array in _bl: if e[0] == x and e[3] > 1.2: e[3] = 1.2
	_bl.append([x, s, w, 0.0]); if w != 0: Sfx.play("ja" if w > 0 else "nein", -4)
	if x.wer and w > 0: x.wer.jubel = 1.2
func staub(p: Vector3, k: float) -> void: for i in int(6 + k * 10): _staub.append([p + Vector3(randf_range(-2, 2), randf_range(-1.2, 0), 2), Vector3(randf_range(-2, 2), randf_range(.2, 1.6), 0), 0.0, randf_range(.5, 1) * (.5 + k)])
func stern(p: Vector3) -> void: _sterne.append([p, 0.0])
func _process(dt: float) -> void:
	_sag_t -= dt; bilanz_t += dt; _ka_t += dt
	for e: Array in _bl.duplicate(): e[3] += dt; if not is_instance_valid(e[0]) or e[3] > 4.2: _bl.erase(e)
	for e: Array in _staub.duplicate(): e[2] += dt; e[0] += e[1] * dt; if e[2] > .9: _staub.erase(e)
	for e: Array in _sterne.duplicate(): e[1] += dt; if e[1] > .6: _sterne.erase(e)
	queue_redraw()

func flaeche() -> Rect2: var i := g.info; return Rect2(Vector2(i.get("l", 0.0), i.get("t", 0.0)) * safe_k, size - Vector2(float(i.get("l", 0.0)) + float(i.get("r", 0.0)), float(i.get("t", 0.0)) + float(i.get("b", 0.0)) * .7) * safe_k)
func kasten(r: Rect2, c: Color, rad := 12, rand := Color(0, 0, 0, 0), lw := 0) -> void:
	var k := [c, rad, rand, lw]
	if not _sb.has(k):
		if _sb.size() > 200: _sb.clear()
		var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad); s.border_color = rand; s.set_border_width_all(lw); s.anti_aliasing_size = .8; _sb[k] = s
	draw_style_box(_sb[k], r)
func tx(f: Font, p: Vector2, s: String, z: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void: draw_string(f, p, s, al, w, z, c)
func breit(f: Font, s: String, z: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
func bei(p: Vector3) -> Vector2: return g.cam.unproject_position(p)
func meter(h: float) -> String: return ("%.1f m" % h).replace(".", ",")
func knopf(n: String, r: Rect2, s: String, c := GELB, f := TINTE, z := 20) -> void: _kn[n] = r.grow(4); kasten(Rect2(r.position + Vector2(0, 5), r.size), TINTE, 12); kasten(r, c, 12, TINTE, 3); tx(fett, r.position + Vector2(0, r.size.y * .5 + z * .37), s, z, f, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
func pille(p: Vector2, s: String, c := PAPIER, f := TINTE, z := 17) -> float: var w := breit(text, s, z) + 24; kasten(Rect2(p, Vector2(w, 34)), c, 9, TINTE, 2); tx(text, p + Vector2(12, 23), s, z, f); return w

func _draw() -> void:
	_kn.clear(); var a := flaeche(); var hoch := size.x < size.y
	if g.stand == "titel": _titel(a, hoch); return
	_welt(); _wetter()
	_oben(a, hoch)
	match g.stand:
		"wahl": if g.werkzeug == "": _karten(a, hoch)
		"haken": _kranknoepfe(a, hoch)
		"bilanz": _bilanz(a)
	if g.stand in ["wahl", "abend"]: _werkzeuge(a, hoch)
	if _sag_t > 0 and g.stand != "bilanz": var w := breit(text, _sag, 20) + 36; var al := minf(1, _sag_t * 3); var y := a.position.y + (112 if hoch else 72); kasten(Rect2(a.get_center().x - w / 2, y, w, 40), Color(TINTE, .92 * al), 9); tx(text, Vector2(a.get_center().x - w / 2 + 18, y + 27), _sag, 20, Color(PAPIER, al))

func _welt() -> void:
	# Zielhöhe
	var l := bei(Vector3(-7.4, Buehne.ZIEL, 0)); var r := bei(Vector3(11.4, Buehne.ZIEL, -2)); if l.y > -20: draw_dashed_line(l, r, Color(ROT, .9), 3, 12); var zp := l.lerp(r, .55); kasten(Rect2(zp + Vector2(0, -30), Vector2(breit(text, "Ziel: 24 m", 15) + 16, 24)), ROT, 6); tx(text, zp + Vector2(8, -13), "Ziel: 24 m", 15, PAPIER)
	for e: Array in _staub: draw_circle(bei(e[0]), 26 * e[3] * (.5 + e[2]), Color(.93, .86, .74, .5 * (1 - e[2] / .9)), true, -1, true)
	for e: Array in _sterne: for i in 8: var d := Vector2.from_angle(TAU * i / 8); var p := bei(e[0]); draw_line(p + d * (12 + e[1] * 50), p + d * (22 + e[1] * 75), Color(GELB, 1 - e[1] / .6), 4, true)
	# Hilfslinien unter der Last
	if g.last:
		var x0 := INF; var x1 := -INF
		for e in g.last.umriss(): x0 = minf(x0, e.x); x1 = maxf(x1, e.x)
		var y := g.last.unten()
		for x: float in [x0, x1]: draw_dashed_line(bei(Vector3(x, y, 1.9)), bei(Vector3(x, maxf(-.1, y - 7), 1.9)), Color(PAPIER, .75), 2, 7)
	# Laune über den Bewohnern
	for x in g.teile:
		if not x.wer or not x.im_haus or _bl.any(func(e: Array) -> bool: return e[0] == x): continue
		if x.punkte != 0: _gesicht(bei(x.wer.global_position + Vector3(0, 1.75, 0)), 9, x.punkte)
	if g.werkzeug == "beton":
		for k in g.fugen_frei(): var p := bei(Vector3(k.p.x, k.p.y, 1.9)); var q := 15 + sin(g.t * 6) * 2; draw_circle(p, q + 3, TINTE, true, -1, true); draw_circle(p, q, GELB, true, -1, true); draw_line(p - Vector2(6, 0), p + Vector2(6, 0), TINTE, 3); draw_line(p - Vector2(0, 6), p + Vector2(0, 6), TINTE, 3)
	var belegt: Array[Rect2] = []
	for i in range(_bl.size() - 1, -1, -1):
		var e: Array = _bl[i]; var x: Teil = e[0]; if not is_instance_valid(x): continue
		var k := minf(1, e[3] * 6) * clampf((4.2 - e[3]) * 5, 0, 1); var p := bei(x.wer.global_position + Vector3(0, 1.75, 0)) if x.wer else bei(x.global_position); var w := minf(size.x - 16, breit(text, e[1], 16) + 24); var bx := Rect2(clampf(p.x - w * .4, 8, size.x - w - 8), p.y - 50, w, 34)
		for o in belegt: if o.intersects(bx): bx.position.y = o.position.y - 38
		if bx.position.y < 8 or belegt.size() > 3: continue
		belegt.append(bx); var c: Color = PAPIER if e[2] == 0 else Color("d4f2c8") if e[2] > 0 else Color("ffd2c4"); var sp := Vector2(clampf(p.x, bx.position.x + 16, bx.end.x - 16), bx.end.y)
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-9, -3), sp + Vector2(9, -3), sp + Vector2(0, 13)]), Color(TINTE, k)); kasten(bx, Color(c, k), 10, Color(TINTE, k), 2); draw_colored_polygon(PackedVector2Array([sp + Vector2(-5, -3), sp + Vector2(5, -3), sp + Vector2(0, 7)]), Color(c, k)); tx(text, bx.position + Vector2(12, 23), e[1], 16, Color(TINTE, k), HORIZONTAL_ALIGNMENT_LEFT, w - 16)

func _gesicht(p: Vector2, r: float, w: int) -> void:
	draw_circle(p, r + 2.5, TINTE, true, -1, true); draw_circle(p, r, Color("8fdc7a") if w > 0 else Color("ff8a6e") if w < 0 else Color("f6dc8a"), true, -1, true)
	for s in [-.35, .35]: draw_circle(p + Vector2(s * r, -.2 * r), r * .14, TINTE, true, -1, true)
	if w > 0: draw_arc(p + Vector2(0, r * .05), r * .5, .3, PI - .3, 10, TINTE, r * .18, true)
	elif w < 0: draw_arc(p + Vector2(0, r * .75), r * .5, PI + .4, TAU - .4, 10, TINTE, r * .18, true)
	else: draw_line(p + Vector2(-r * .35, r * .35), p + Vector2(r * .35, r * .35), TINTE, r * .18, true)

func _wetter() -> void:
	if g.stand != "abend" or g.ab.art != "wind" or g.sturm < .05: return
	var v := g.boe; var s := signf(v) if v != 0 else 1.0; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 46: var y := rng.randf() * size.y; var sp := 500 + rng.randf() * 700; var x := fposmod(rng.randf() * size.x + g.t * sp * s, size.x + 200) - 100; var l := (30 + 90 * absf(v)) * s; draw_line(Vector2(x, y), Vector2(x + l, y + absf(l) * .18), Color(.85, .9, 1, .32 * g.sturm), 2, true)

func _oben(a: Rect2, hoch: bool) -> void:
	var p := a.position + Vector2(10, 10); var w := pille(p, "Tag %d" % g.tag, TINTE, PAPIER); w += 6 + pille(p + Vector2(w + 6, 0), "%d €" % g.geld, GELB)
	var n := g.heute(); var s := "Heute Abend: " + str(n.name); if g.stand == "abend": s = "Noch %d Sekunden" % ceili(maxf(0, g.ab.zeit - g.ab_t)) if g.ab_t < g.ab.zeit else "Durchatmen"
	var wo := p + (Vector2(0, 40) if hoch else Vector2(w + 6, 0))
	if g.last and g.last.d.wer != "": _wunsch(wo, a.end.x - wo.x - 60)
	elif g.stand != "bilanz": pille(p + (Vector2(0, 40) if hoch else Vector2(w + 6, 0)), s, PAPIER if g.stand != "abend" else ROT, TINTE if g.stand != "abend" else PAPIER)
	var m := Rect2(a.end.x - 46, a.position.y + 10, 36, 36); _kn["ton"] = m.grow(5); kasten(m, PAPIER, 9, TINTE, 2); var c := m.get_center(); draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -4), c + Vector2(-5, -4), c + Vector2(1, -9), c + Vector2(1, 9), c + Vector2(-5, 4), c + Vector2(-10, 4)]), TINTE)
	if Sfx.on: draw_arc(c + Vector2(2, 0), 6, -.9, .9, 8, TINTE, 2.4, true); draw_arc(c + Vector2(2, 0), 11, -.9, .9, 10, TINTE, 2.4, true)
	else: draw_line(c + Vector2(4, -5), c + Vector2(12, 5), ROT, 3, true); draw_line(c + Vector2(12, -5), c + Vector2(4, 5), ROT, 3, true)
	# Höhenmesser wie ein Zollstock
	if g.stand == "bilanz": return
	var h := minf(230, a.size.y * .42); var q := Rect2(a.end.x - 34, a.position.y + 58, 24, h); kasten(q, GELB, 4, TINTE, 2); var top := Buehne.ZIEL * 1.1
	for i in 23: var y := q.end.y - i / top * h; draw_line(Vector2(q.end.x - (12 if i % 5 == 0 else 6), y), Vector2(q.end.x - 2, y), TINTE, 1.5)
	var zy := q.end.y - Buehne.ZIEL / top * h; draw_line(Vector2(q.position.x - 5, zy), Vector2(q.end.x, zy), ROT, 4)
	var y := q.end.y - clampf(g.hoehe / top, 0, 1) * h; var mt := meter(g.hoehe); var mw := breit(text, mt, 16) + 14; kasten(Rect2(q.position.x - mw - 7, y - 14, mw, 28), TINTE, 7); draw_colored_polygon(PackedVector2Array([Vector2(q.position.x - 8, y - 7), Vector2(q.position.x + 3, y), Vector2(q.position.x - 8, y + 7)]), TINTE); tx(text, Vector2(q.position.x - mw, y + 6), mt, 16, PAPIER)

func _karten(a: Rect2, hoch: bool) -> void:
	if _ka.is_empty():
		var bw := minf(330, a.size.x - 24); var r := Rect2(a.get_center().x - bw / 2, a.end.y - 74, bw, 58); knopf("feierabend", r, "Feierabend!", ROT, PAPIER, 24); var s := "Alles fest? Dann kommt: " + str(g.heute().name); var w := breit(text, s, 16) + 24; pille(Vector2(a.get_center().x - w / 2, r.position.y - 46), s, PAPIER, TINTE, 16); return
	var lk := 1 - pow(1 - minf(1, _ka_t * 2.4), 3); var gap := 8.0; var w := minf(clampf(size.y * .36, 150, 210), (a.size.x - 20 - gap * 2) / 3); var bh := w * .62; var h := bh + (66 if w > 150 else 60 if not hoch else 78); var x := a.get_center().x - (w * 3 + gap * 2) / 2; var y := a.end.y - h - 10 + (1 - lk) * 220
	var s := "Such dir ein Teil aus. Noch %d heute" % g.rest if g.rest > 1 else "Such dir ein Teil aus. Das letzte heute"; var sw := breit(text, s, 16) + 24; kasten(Rect2(a.get_center().x - sw / 2, y - 38, sw, 30), Color(TINTE, .9), 8); tx(text, Vector2(a.get_center().x - sw / 2 + 12, y - 17), s, 16, PAPIER)
	var maus := get_local_mouse_position() if not g.hand() else Vector2(-1, -1)
	for i in _ka.size():
		var d := Teile.D(_ka[i]); var r := Rect2(x + i * (w + gap), y, w, h); _kn["k%d" % i] = r; if r.has_point(maus): r.position.y -= 7
		kasten(Rect2(r.position + Vector2(0, 5), r.size), TINTE, 12); kasten(r, PAPIER, 12, TINTE, 3); kasten(Rect2(r.position + Vector2(7, 7), Vector2(w - 14, bh - 6)), Color("9fd3dc"), 8); draw_texture_rect(_vp[i].get_texture(), Rect2(r.position + Vector2(7, 7), Vector2(w - 14, (w - 14) / 300 * 190)), false)
		var z := 17 if w > 150 else 14; while breit(text, d.name, z) > w - 14 and z > 10: z -= 1
		tx(text, r.position + Vector2(0, bh + 19), d.name, z, TINTE, HORIZONTAL_ALIGNMENT_CENTER, w)
		draw_multiline_string(text, r.position + Vector2(6, bh + 37), "Mag " + d.mag, HORIZONTAL_ALIGNMENT_CENTER, w - 12, 13 if w > 150 else 12, 2 if w > 150 else 3, GRAU.darkened(.25))

func _kranknoepfe(a: Rect2, hoch: bool) -> void:
	if not g.hand():
		var t := "Klick: loslassen     Mausrad oder Q und E: drehen"; var w := breit(text, t, 18) + 24; pille(Vector2(a.get_center().x - w / 2, a.end.y - 48), t, PAPIER, TINTE, 18); return
	var y := a.end.y - 76; var c := a.get_center().x; var W := minf(200, a.size.x - 190)
	for i in 2:
		var r := Rect2(c + (-W / 2 - 78 if i == 0 else W / 2 + 14), y, 64, 58); knopf("links" if i == 0 else "rechts", r, "", PAPIER); var p := r.get_center(); var s := -1.0 if i == 0 else 1.0
		var pts := PackedVector2Array(); for j in 14: var w := -PI / 2 + s * (lerpf(-2.0, 1.5, j / 13.0)); pts.append(p + Vector2(cos(w), sin(w)) * 14)
		draw_polyline(pts, TINTE, 5, true); var e := pts[13]; var ri := (pts[13] - pts[12]).normalized(); var n := Vector2(-ri.y, ri.x); draw_colored_polygon(PackedVector2Array([e + ri * 11, e + n * 9, e - n * 9]), TINTE)
	knopf("los", Rect2(c - W / 2, y, W, 58), "Loslassen", ROT, PAPIER, 21)

func _wunsch(p: Vector2, platz: float) -> void:
	var d := g.last.d; var s: String = g.last.wort(g.last.name_z) + " mag: " + str(d.mag); var s2: String = "Stört: " + str(d.nein) if d.nein != "" else ""; var z := 16
	while maxf(breit(text, s, z), breit(text, s2, z)) > platz - 26 and z > 11: z -= 1
	var w := maxf(breit(text, s, z), breit(text, s2, z)) + 26; kasten(Rect2(p, Vector2(w, 54 if s2 != "" else 34)), PAPIER, 9, TINTE, 2); tx(text, p + Vector2(13, 23), s, z, GRUEN.darkened(.3)); if s2 != "": tx(text, p + Vector2(13, 43), s2, z, ROT.darkened(.15))

func _werkzeuge(a: Rect2, hoch: bool) -> void:
	var l := [["beton", "Beton"], ["seil", "Seil"], ["pfeiler", "Pfeiler"]]; if g.stand == "abend": l.pop_back()
	var s := 60.0; var y := a.position.y + (96 if hoch else 58)
	for i in l.size():
		var n: String = l[i][0]; var r := Rect2(a.position.x + 10, y + i * (s + 10), s, s); var on := g.werkzeug == n; var ok: bool = g.geld >= Spiel.PREIS[n]; _kn[n] = r.grow(4)
		kasten(Rect2(r.position + Vector2(0, 4), r.size), TINTE, 11); kasten(r, GELB if on else PAPIER if ok else Color("cfcabd"), 11, TINTE, 3); var c := r.get_center() + Vector2(0, -12); var f := TINTE if ok else GRAU
		match n:
			"beton": draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -7), c + Vector2(13, -7), c + Vector2(9, 9), c + Vector2(-9, 9)]), f); draw_circle(c + Vector2(-4, -8), 6, Color("aeb1b0"), true, -1, true); draw_circle(c + Vector2(5, -8), 5, Color("aeb1b0"), true, -1, true)
			"seil": draw_line(c + Vector2(12, 9), c + Vector2(-9, -9), f, 4, true); draw_circle(c + Vector2(-9, -8), 5, ROT, true, -1, true); draw_line(c + Vector2(5, 10), c + Vector2(17, 10), f, 4)
			"pfeiler": draw_rect(Rect2(c + Vector2(-6, -11), Vector2(12, 22)), f); draw_rect(Rect2(c + Vector2(-10, -12), Vector2(20, 4)), f); draw_rect(Rect2(c + Vector2(-10, 8), Vector2(20, 4)), f)
		tx(text, r.position + Vector2(0, 42), l[i][1], 12, f, HORIZONTAL_ALIGNMENT_CENTER, s); tx(text, r.position + Vector2(0, 55), "%d €" % Spiel.PREIS[n], 11, f if ok else ROT, HORIZONTAL_ALIGNMENT_CENTER, s)

func _titel(a: Rect2, hoch: bool) -> void:
	var W := "ROHBAU"; var z := int(minf(a.size.y * .13, a.size.x * .17)); var x := a.position.x + (a.size.x * .07 if not hoch else 14.0); var y := a.position.y + 12.0
	if hoch: z = int(a.size.x * .165)
	for i in 6:
		var bx := Rect2(x + sin(i * 2.2) * z * .1, y + i * z * 1.12, z * 1.2, z * 1.06) if not hoch else Rect2(x + i * z * .97, y + 6 + absf(sin(i * 2.2)) * z * .16, z * .94, z * 1.1)
		var c := [ROT, GELB, Color("2fa39a"), Color("2f6db0"), ROT, GELB][i] as Color; draw_set_transform(bx.get_center(), sin(i * 1.7 + 1) * .06); var q := Rect2(-bx.size / 2, bx.size); kasten(Rect2(q.position + Vector2(3, 5), q.size), TINTE, 6); kasten(q, c, 6, TINTE, 3); tx(fett, Vector2(q.position.x, z * .36), W[i], z, PAPIER, HORIZONTAL_ALIGNMENT_CENTER, q.size.x); draw_set_transform(Vector2.ZERO)
	var bw := minf(320, a.size.x - 40); var bx := a.position.x + a.size.x * .07 + z * 1.7 if not hoch else a.get_center().x - bw / 2; var by := a.end.y - (150 if not hoch else 160)
	var s := "Bau das verrückteste Hochhaus der Stadt." ; var s2 := "Es muss nur stehen bleiben."
	for i in 2: var q: String = [s, s2][i]; var tz := 20 if a.size.x > 420 else 18; var w := breit(text, q, tz) + 22; var px := bx if not hoch else a.get_center().x - w / 2; kasten(Rect2(px, by - 84 + i * 36, w, 33), TINTE, 7); tx(text, Vector2(px + 11, by - 61 + i * 36), q, tz, PAPIER)
	_kn["start"] = Rect2(Vector2.ZERO, size); var r := Rect2(bx, by, bw, 64); knopf("start2", r, "Baustelle auf!", GELB, TINTE, 25)
	var h := "Rekord: " + meter(g.rekord) if g.rekord > 0 else ("Mit dem Finger ziehen, mit dem Knopf loslassen" if g.hand() else "Maus bewegt den Kran, Klick lässt los"); var hw := breit(text, h, 16) + 20; var hx := bx if not hoch else a.get_center().x - hw / 2; kasten(Rect2(hx, r.end.y + 16, hw, 30), Color(PAPIER, .92), 7); tx(text, Vector2(hx + 10, r.end.y + 37), h, 16, TINTE)

func _bilanz(a: Rect2) -> void:
	var B := g.bericht; var k := 1 - pow(1 - minf(1, bilanz_t * 1.6), 3); var w := minf(400, a.size.x - 24); var h := 316.0; var hoch := size.x < size.y; var r := Rect2(a.end.x - w - 24 if not hoch else a.get_center().x - w / 2, (a.get_center().y - h / 2 if not hoch else a.end.y - h - 16) + (1 - k) * 400, w, h); var o := r.position; var sieg: bool = B.get("sieg", false)
	kasten(Rect2(o + Vector2(0, 7), r.size), TINTE, 16); kasten(r, PAPIER, 16, TINTE, 3); var heil: bool = B.nach > B.vor - .6; var ti := "Höher als der Turm!" if sieg else "Steht noch!" if heil and B.nach > 0 else "Rumms." if B.nach > 0 else "Alles platt."; var z := 28; while breit(fett, ti, z) > w - 30: z -= 1
	tx(fett, o + Vector2(0, 46), ti, z, GRUEN if heil or sieg else ROT, HORIZONTAL_ALIGNMENT_CENTER, w); tx(fett, o + Vector2(0, 98), meter(B.nach * minf(1, maxf(0, bilanz_t - .3) * 1.2)), 42, TINTE, HORIZONTAL_ALIGNMENT_CENTER, w)
	var ze: Array = [["Miete von %d Bewohnern" % B.leute, "+%d €" % B.miete], ["Höhenprämie", "+%d €" % B.bonus]]
	for i in 2: tx(text, o + Vector2(28, 132 + i * 26), ze[i][0], 17, TINTE); tx(text, o + Vector2(0, 132 + i * 26), ze[i][1], 17, GRUEN.darkened(.2), HORIZONTAL_ALIGNMENT_RIGHT, w - 28)
	for i in 2: _gesicht(o + Vector2(38 + i * 150, 192), 12, 1 if i == 0 else -1); tx(text, o + Vector2(58 + i * 150, 198), "%d zufrieden" % B.froh if i == 0 else "%d sauer" % B.sauer, 17, TINTE)
	var s := "Jetzt darf es noch höher werden." if sieg else "Neuer Rekord!" if B.neu else "Noch %s bis zum Fernsehturm" % meter(maxf(0, Buehne.ZIEL - B.nach)) if B.nach < Buehne.ZIEL else "Der Fernsehturm guckt neidisch."
	if B.weg > 0 and not sieg: s = "Abgestürzte Teile kannst du wieder einhängen."
	tx(text, o + Vector2(0, 230), s, 15, GRAU.darkened(.2), HORIZONTAL_ALIGNMENT_CENTER, w)
	if bilanz_t > .6: knopf("weiter", Rect2(o.x + w / 2 - 125, o.y + h - 70, 250, 52), "Nächster Tag", GELB, TINTE, 21)

func tippe(p: Vector2) -> bool:
	for n: String in ["ton", "links", "rechts", "los", "beton", "seil", "pfeiler", "feierabend", "weiter", "k0", "k1", "k2", "start"]:
		if not _kn.has(n) or not (_kn[n] as Rect2).has_point(p): continue
		match n:
			"ton": Sfx.toggle()
			"links": g.drehe(1)
			"rechts": g.drehe(-1)
			"los": g.los()
			"feierabend": Sfx.play("klick"); g.feierabend()
			"weiter": Sfx.play("klick"); g.weiter()
			"start": Sfx.play("klick"); g.starte()
			"k0", "k1", "k2": Sfx.play("klick"); g.nimm(_ka[int(n[1])])
			_: g.waehle(n)
		return true
	return g.stand in ["titel", "bilanz"]
