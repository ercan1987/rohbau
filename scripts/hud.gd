class_name Hud
extends Control
## Schnellleiste, Leben, Geld, Follower, Uhr, Auftrag, Sterne und Meldungen
var game: Main
var toasts: Array = []       # [text, icon, zeit]
var gains: Array = []        # [id, n, zeit]
var _name_t := 0.0
var _last := -1
var _red := 0.0
var hit_t := 0.0
var hit_kill := false
var richtung: Array = []       # [Ort, Stärke]
var _plus: Array = []          # [Text, Farbe, Zeit]
var _gz := 0.0
var _flash_q := 0.0
var _place := ""
var _place_t := 0.0
var _look_t := 0
var _look := ""
var S := 54.0
var quest_h := 90.0
var ctx := ""                 # was der grüne Knopf gerade tut
var _tip := ""
var _tip_t := 0

func slot_rect(i: int) -> Rect2:
	var x0 := size.x * .5 - (S + 4) * 4.5 + 2
	return Rect2(x0 + i * (S + 4), game.safe.end.y - S - (10 if game.touch.on else 16), S, S)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	Bus.toast.connect(func(t: String, i: String) -> void:
		t = UI.t(t)
		for e: Array in toasts:
			if e[0] == t: e[2] = 0.0; return
		toasts.append([t, i, 0.0])
		if toasts.size() > 3: toasts.pop_front())
	Bus.say.connect(say)
	Bus.quest_changed.connect(func() -> void: _flash_q = 1.0)

func getroffen(von: Vector3, n: float) -> void:
	_red = clampf(_red + n * .04, .25, 1)
	if von != Vector3.ZERO: richtung.append([von, 1.0]); if richtung.size() > 5: richtung.pop_front()
func treffer(tot: bool, _kopf: bool) -> void: hit_t = .22 if not tot else .4; hit_kill = tot; Sfx.play("treffer", .7 if tot else .4, .8 if tot else 1.2)
func plus(t: String, c: Color) -> void: _plus.append([t, c, 0.0]); if _plus.size() > 4: _plus.pop_front()
var _gsum := 0
func geld(n: int) -> void:
	if _plus.size() and _plus[-1].size() > 3 and _plus[-1][2] < 1.6: _gsum += n; _plus[-1][0] = "+%s $" % tsd(_gsum); _plus[-1][2] = 0.0; return
	_gsum = n; plus("+%s $" % tsd(n), Color("8fe0a4")); _plus[-1].append(true)
func zufluss(n: int) -> void: _gz = 2.2; _gz_n = n
var _gz_n := 0
func ruhm(n: int, warum: String) -> void: plus("+%s Follower  %s" % [tsd(n), warum], Color("ff8ac2"))
func geschafft(t: String) -> void: plus("Geschafft: " + t, UI.YELLOW)
static func tsd(n: int) -> String:
	var s := str(absi(n)); var o := ""
	for i in s.length(): o += s[i]; if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1: o += "."
	return ("-" if n < 0 else "") + o

func gained(id: int, n: int) -> void:
	for g: Array in gains:
		if g[0] == id and g[2] < 2.0: g[1] += n; g[2] = 0.0; return
	gains.append([id, n, 0.0])
	if gains.size() > 6: gains.pop_front()

func _process(dt: float) -> void:
	if _ch_t <= 0:
		for e: Array in toasts: e[2] += dt
	for e: Array in gains: e[2] += dt
	toasts = toasts.filter(func(e: Array) -> bool: return e[2] < 4.5)
	gains = gains.filter(func(e: Array) -> bool: return e[2] < 2.6)
	for e: Array in _plus: e[2] += dt
	_plus = _plus.filter(func(e: Array) -> bool: return e[2] < 3.4); hit_t -= dt; _gz -= dt
	for e: Array in richtung: e[1] -= dt * 1.1
	richtung = richtung.filter(func(e: Array) -> bool: return e[1] > 0)
	_red = maxf(0, _red - dt * 1.6); _name_t -= dt; _flash_q = maxf(0, _flash_q - dt * .7); _place_t -= dt; _ch_t -= dt; _st_t -= dt
	if not (game.touch.on and _ch_t > 0): _say_t -= dt; _say_n = minf(_say.length(), _say_n + dt * 48)
	if game.active:
		var b := game.world.ort(game.player.pos())
		if b != _place: _place = b; _place_t = 3.5
	if game.ui_tick: queue_redraw()

func _txt(f: Font, p: Vector2, t: String, s: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, shadow := true) -> void:
	if t == "": return
	if shadow: draw_string(f, p + Vector2(0, 2), t, al, w, s, Color(0, 0, 0, .55 * c.a))
	draw_string(f, p, t, al, w, s, c)

func _draw() -> void:
	if not game.active: return
	var sz := size; var pl := game.player; var cx := sz.x * .5
	if game.intro > 0: _card(sz); return
	if _red > 0: draw_rect(Rect2(Vector2.ZERO, sz), Color(.85, .12, .05, _red * .3))
	# Schnellleiste
	var tc := game.touch.on; var sf := game.safe; var r0 := slot_rect(0); var x0 := r0.position.x; var y0 := r0.position.y
	var bar := not (tc and pl.riding)
	if bar: draw_style_box(UI.sb(Color(UI.INK, .82), 10), Rect2(x0 - 6, y0 - 6, S * 9 + 44, S + 12))
	for i in (9 if bar else 0):
		var r := slot_rect(i)
		draw_style_box(UI.sb(UI.YELLOW if i == pl.sel else Color(.62, .69, .77, .42), 7), r)
		if i == pl.sel: draw_style_box(UI.sb(Color("7d8b99"), 5), r.grow(-4))
		slot(self, r, pl.inv.slots[i])
		if not tc: draw_string(UI.semi, r.position + Vector2(5, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, .55))
	var h := pl.held()
	if h != _last: _last = h; _name_t = 2.4
	_tip_t -= 1
	if _tip_t <= 0:
		_tip_t = 4; var raw := _hint(); _tip = UI.t(raw); ctx = raw if raw.begins_with("F:") else ""
	var tip := _tip; var ty := y0 - (42 if tc else 52)
	if tip != "":
		var tw := UI.semi.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28; draw_style_box(UI.sb(Color(UI.INK, .78), 7), Rect2(cx - tw * .5, ty - 20, tw, 28)); _txt(UI.semi, Vector2(0, ty), tip, 18, UI.YELLOW if tip.begins_with("F:") or tip.begins_with("Grüner") else UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, sz.x, false)
	elif h and _name_t > 0: _txt(UI.semi, Vector2(0, ty), DB.item_name(h), 22, Color(UI.PAPER, minf(1, _name_t * 2)), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# Leben, Weste, Munition
	var bx := x0 - 6 if bar else sf.position.x + 180; var by := y0 - (30 if tc else 34) if bar else sf.end.y - 24; var bw := 190.0 if not tc else 150.0
	draw_style_box(UI.sb(Color(UI.INK, .8), 6), Rect2(bx, by, bw, 18 if not tc else 14)); var lw := (bw - 6) * clampf(pl.hp / 100, 0, 1); var bh := 12.0 if not tc else 8.0
	if lw > 2: draw_style_box(UI.sb(Color("e8483a") if pl.hp < 35 else Color("5fc36f"), 4), Rect2(bx + 3, by + 3, lw, bh))
	if pl.panzer > 0: draw_style_box(UI.sb(Color("4fb8ff"), 3), Rect2(bx + 3, by - 5, (bw - 6) * pl.panzer / 100, 4))
	var wa := pl.waffe()
	if wa.size() and (bar or pl.held_key() in ["pistole", "mp"]):
		var am := "%d / %d" % [pl.mag.get(pl.held_key(), 0), pl.inv.count(DB.id(wa.ammo))]; _txt(UI.bold, Vector2((x0 + S * 9 + 38 if bar else bx + bw + 130) - 220, (by + 16) if bar else by + 13), am, 26 if not tc else 21, UI.PAPER if pl.mag.get(pl.held_key(), 0) > 0 else Color("ff7a5c"), HORIZONTAL_ALIGNMENT_RIGHT, 220)
	_clock(sz); _compass(cx); _wanted(sz); _job(sz)
	if _st_t > 0: _txt(UI.semi, Vector2(sf.end.x - 316, 136 if not tc else 78), _st + UI.t("  (R wechselt)"), 19, Color(UI.PAPER, minf(1, _st_t)), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_quest(sz); _dialog(sz)
	if _ch_t > 0:
		var ca := minf(1, minf(_ch_t, (5 - _ch_t) * 3)); draw_rect(Rect2(0, sz.y * .3 - 62, sz.x, 128), Color(UI.INK, .72 * ca))
		_txt(UI.semi, Vector2(0, sz.y * .3 - 22), _ch[0], 26, Color(UI.YELLOW, ca), HORIZONTAL_ALIGNMENT_CENTER, sz.x); _txt(UI.bold, Vector2(0, sz.y * .3 + 38), _ch[1], 58, Color(UI.PAPER, ca), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if pl.riding:
		var kr := Rect2(cx - 62, sf.end.y - 46, 124, 38) if tc else Rect2(sz.x - 176, 100, 160, 44)
		draw_style_box(UI.sb(Color(UI.INK, .82), 9), kr); var sb := clampf(pl.riding.hp / pl.riding.maxhp(), 0, 1); draw_rect(Rect2(kr.position + Vector2(8, kr.size.y - 5), Vector2((kr.size.x - 16) * sb, 3)), Color("e8483a") if sb < .4 else Color("5fc36f")); draw_string(UI.bold, kr.position + Vector2(12, 27 if tc else 30), ("%d km/h" % int(absf(pl.riding.speed) * 5.2)) if not pl.riding.fliegt() else "%d m hoch" % int(maxf(0, pl.pos().y - 25)), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.PAPER)
	# Gewinne laufen in der Mitte hoch
	for i in _plus.size():
		var e: Array = _plus[i]; var pa := minf(1, minf(e[2] * 8, (3.4 - e[2]) * 2)); _txt(UI.bold, Vector2(0, sz.y * (.66 if not tc else .62) - (_plus.size() - 1 - i) * (30 if not tc else 23) - minf(e[2] * 14, 14)), e[0], 25 if not tc else 19, Color(e[1], pa), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# Meldungen
	var mid := _mid(); var tys := 104.0
	if tc: tys = mid.position.y + (_say_h + 6 if _say_t > 0 else 0.0)
	for i in (0 if _ch_t > 0 else mini(toasts.size(), 1) if tc and _say_t > 0 else toasts.size()):
		var e: Array = toasts[toasts.size() - 1 - i if tc else i]; var a := minf(1, minf(e[2] * 6, (4.5 - e[2]) * 2))
		var fs := 15 if tc else 18; var w := UI.body.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 66
		if tc and w > mid.size.x + 40: w = mid.size.x + 40
		var r := Rect2((mid.get_center().x if tc else cx) - w * .5, tys + i * (38 if tc else 46) - (1 - a) * 12, w, 34 if tc else 40)
		draw_style_box(UI.sb(Color(UI.INK, .88 * a), 8), r)
		var ic: Texture2D = DB.icons.get(DB.id(e[1]))
		if ic: draw_texture_rect(ic, Rect2(r.position + Vector2(9, 3), Vector2.ONE * (r.size.y - 6)), false, Color(1, 1, 1, a))
		var tw := r.size.x - 58; var need := UI.body.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(UI.body, r.position + Vector2(50, 23 if tc else 26), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs if need <= tw else maxi(10, int(fs * tw / need)), Color(UI.PAPER, a))
	for i in gains.size():
		var g: Array = gains[i]; var a := minf(1, (2.6 - g[2]) * 2); var y := sz.y - 40 - (gains.size() - i) * 34 - (_say_h + 24 if _say_t > 0 and not tc else 0.0)
		var gx := sf.end.x - (210 if tc else 0)
		if tc: y -= 60
		draw_texture_rect(DB.icons[g[0]], Rect2(gx - 52, y - 22, 30, 30), false, Color(1, 1, 1, a))
		_txt(UI.semi, Vector2(gx - 360, y), "%s  +%d" % [DB.item_name(g[0]), g[1]], 19, Color(UI.PAPER, a), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if _place_t > 0 and _ch_t <= 0: _txt(UI.bold, Vector2(0, sz.y * .3), _place, 46, Color(UI.PAPER, minf(1, minf(_place_t, (3.5 - _place_t) * 2))), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

static func slot(c: Control, r: Rect2, s: Array) -> void:
	if s[0] == 0: return
	c.draw_texture_rect(DB.icons[s[0]], r.grow(-6), false)
	if s[1] > 1:
		var p := r.position + Vector2(0, r.size.y - 5)
		for o: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: c.draw_string(UI.bold, p + o, str(s[1]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 5, 19, UI.INK)
		c.draw_string(UI.bold, p, str(s[1]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 5, 19, UI.PAPER)

## Freier Platz oben in der Mitte (Handy): zwischen Auftrag und Sternen
func _mid() -> Rect2:
	var a := game.safe.position.x + 292; var b := game.safe.end.x - (206 if game.police.stars > 0 else 112); var w := minf(430, b - a)
	return Rect2((a + b - w) * .5, game.safe.position.y + (74 if _zeile_da else 44), w, 100)

func _clock(sz: Vector2) -> void:
	if game.touch.on:
		var q := Rect2(game.safe.end.x - 186, game.safe.position.y + 9, 74, 38); draw_style_box(UI.sb(Color(UI.INK, .72), 9), q)
		draw_string(UI.bold, q.position + Vector2(0, 27), game.sky.clock(), HORIZONTAL_ALIGNMENT_CENTER, 74, 23, Color("cfd8ff") if game.sky.is_night else UI.YELLOW); return
	var r := Rect2(sz.x - 176, 16, 160, 44)
	draw_style_box(UI.sb(Color(UI.INK, .82), 9), r)
	var night := game.sky.is_night; var c := r.position + Vector2(24, 22)
	if night: draw_circle(c, 9, Color("dfe6ff")); draw_circle(c + Vector2(4, -3), 8, UI.INK)
	else:
		draw_circle(c, 7, UI.YELLOW)
		for i in 8: var d := Vector2.from_angle(i * PI / 4); draw_line(c + d * 9, c + d * 12, UI.YELLOW, 2)
	draw_string(UI.bold, r.position + Vector2(44, 31), game.sky.clock(), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.PAPER)
	draw_string(UI.semi, r.position + Vector2(110, 29), "Tag %d" % game.sky.day, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GREY)

func _compass(cx: float) -> void:
	var w := 330.0; var r := Rect2(cx - w * .5, 18, w, 30)
	if game.touch.on: return      # die Minikarte genügt
	draw_style_box(UI.sb(Color(UI.INK, .72), 8), r)
	var yaw := game.player.yaw
	for e: Array in [["N", 0.0], ["O", -PI / 2], ["S", PI], ["W", PI / 2]]:
		var d := angle_difference(yaw, e[1]); var x := cx - d / 1.3 * w * .5
		if absf(d) < 1.2: draw_string(UI.bold, Vector2(x - 20, 40), e[0], HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color(UI.PAPER, 1.2 - absf(d)))
	var to := Karte.HEIM - game.player.pos(); var hd := angle_difference(yaw, atan2(-to.x, -to.z)); var hx := clampf(cx - hd / 1.3 * w * .5, r.position.x + 12, r.end.x - 12)
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 9, 33), Vector2(hx, 24), Vector2(hx + 9, 33)]), Color("49b56d")); draw_rect(Rect2(hx - 6, 33, 12, 9), Color("49b56d"))
	var dist := Vector2(to.x, to.z).length()
	if dist > 24: _txt(UI.semi, Vector2(hx - 40, 62), "%d m" % int(dist), 15, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, 80)

func _wrap(t: String, f: Font, sz: int, w: float) -> float: return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, sz).y

## Aktueller Schritt der Geschichte
func _quest(_sz: Vector2) -> void:
	var tc := game.touch.on; var st := game.story; var q := st.jetzt(); var w := 268.0 if tc else 336.0
	if q.is_empty():
		q = {"t": "König von Loothattan", "s": "Bau, was du willst. %d $ pro Minute" % (game.reich.ertrag() + game.reich.miete()), "ch": 4}
	var fs := 15 if tc else 17; var hh := 46.0 if tc else 54.0; var txt := UI.t(q.s); var h := hh + _wrap(txt, UI.body, fs, w - 30 - (44 if st.soll() > 1 else 0)) + 16; quest_h = h
	var o := Vector2(16, 16) if not tc else game.safe.position + Vector2(10, 10); var hc := Color("24303d").lerp(UI.YELLOW, _flash_q)
	draw_style_box(UI.sb(Color(UI.PAPER, .96), 7), Rect2(o, Vector2(w, h))); draw_style_box(UI.sb(hc, 7), Rect2(o, Vector2(w, hh))); draw_rect(Rect2(o + Vector2(0, hh - 8), Vector2(w, 8)), hc); draw_rect(Rect2(o + Vector2(0, hh - 3), Vector2(w, 3)), UI.YELLOW)
	draw_string(UI.semi, o + Vector2(13, 17), "Kapitel %d: %s" % [int(q.ch) + 1, Story.KAPITEL[q.ch]], HORIZONTAL_ALIGNMENT_LEFT, w - 24, 14 if not tc else 13, Color(UI.PAPER, .75)); draw_string(UI.bold, o + Vector2(13, 41 if not tc else 36), str(q.t), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 24 if not tc else 20, UI.PAPER)
	draw_multiline_string(UI.body, o + Vector2(14, hh + fs + 5), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 30 - (44 if st.soll() > 1 else 0), fs, -1, UI.INK)
	if st.soll() > 1: draw_string(UI.bold, o + Vector2(w - 60, hh + fs + 6), "%d/%d" % [mini(st.n, st.soll()), st.soll()], HORIZONTAL_ALIGNMENT_RIGHT, 48, 20, UI.ORANGE)

## Kopf mit Frisur oder Helm
func face(at: Vector2, l: Dictionary, k: float) -> void:
	l = Figur.voll(l); var hu: String = l.get("hat", ""); var ex: String = l.get("extra", ""); var ha := Color(l.hair); var sk := Color(l.skin); var ka := func(x: float, y: float, w: float, h: float, c: Color, r := 3) -> void: draw_style_box(UI.sb(c, int(r * k)), Rect2(at + Vector2(x, y) * k, Vector2(w, h) * k))
	var zu := fmod(Time.get_ticks_msec() * .001, 3.4) < .14; var auf := absf(sin(Time.get_ticks_msec() * .014)) * 5 if _say_n < _say.length() else 0.0; var lang: bool = int(l.get("frisur", 0)) == 1 and hu == ""
	if lang: ka.call(-24, -24, 48, 52, ha, 4)
	if int(l.get("frisur", 0)) == 3 and hu == "": ka.call(-26, -32, 52, 36, ha, 8)
	ka.call(-27, 26, 54, 18, Color(l.shirt), 4); if l.muster in [2, 5]: ka.call(-5, 26, 10, 18, Color(l.zier), 1)
	ka.call(-23, -4, 46, 10, sk.darkened(.1), 2); ka.call(-20, -22, 40, 40, sk, 4); ka.call(-22, 8, 44, 17, sk.lightened(.05), 4)
	if ex == "bart": ka.call(-22, 14, 44, 14, ha, 4); ka.call(-9, 9, 18, 4, ha.lightened(.1), 1)
	if ex == "maske": ka.call(-23, 6, 46, 20, Color("1a1e25"), 4)
	else: ka.call(-7, 15, 14, 3 + auf, Color("7a2f28"), 1)
	for x: float in [-1.0, 1.0]:
		if not zu: ka.call(x * 9.5 - 5.5, -9, 11, 10, Color.WHITE, 1); ka.call(x * 8.5 - 2.5, -8, 5, 8, UI.INK, 1)
		ka.call(x * 9.5 - 7, -14.5, 14, 4, ha.darkened(.1), 1)
	ka.call(-4, -3, 8, 11, sk.darkened(.12), 2)
	if ex in ["brille", "boss"]: ka.call(-19, -11, 16, 11, Color("1a1e25"), 2); ka.call(3, -11, 16, 11, Color("1a1e25"), 2); ka.call(-20, -10, 40, 2.5, Color("1a1e25"), 0)
	if hu != "": ka.call(-22, -33, 44, 16, Color(hu), 4); ka.call(-22 if ex == "muetze" else -25, -20, 44 if ex == "muetze" else 50, 5, Color(hu).darkened(.22), 1)
	elif int(l.get("frisur", 0)) == 2: ka.call(-6, -36, 12, 18, ha, 2)
	else: ka.call(-22, -29, 44, 11, ha, 3); ka.call(-10, -33, 28, 8, ha.lightened(.12), 3)

var _who := ""
var _say := ""
var _say_n := 0.0
var _say_t := 0.0
var _say_look := {}
var _say_h := 0.0
var _ch := ["", ""]
var _ch_t := 0.0
func say(who: String, t: String, l: Dictionary) -> void: _who = who; _say = UI.t(t); t = _say; _say_n = 0; _say_t = 5.0 + t.length() * .055; _say_look = l
func kapitel(a: String, b: String) -> void: _ch = [a, b]; _ch_t = 5.0; Sfx.play("fanfare", .5)

func _dialog(sz: Vector2) -> void:
	if _say_t <= 0 or (game.touch.on and _ch_t > 0): return
	var a := minf(1, _say_t * 2); var tc := game.touch.on; var mid := _mid(); var fs := 15 if tc else 17; var w := mid.size.x if tc else minf(392, sz.x * .5 - 300); var tw := w - (88 if tc else 104)
	var h := maxf(74 if tc else 92, _wrap(_say, UI.body, fs, tw) + (36 if tc else 48)); var r := Rect2(sz.x - w - 16, sz.y - 16 - h, w, h); _say_h = h
	if tc: r = Rect2(mid.position, Vector2(w, h))
	draw_style_box(UI.sb(Color(UI.INK, .92 * a), 10), r)
	if a > .6: face(r.position + Vector2(38 if tc else 46, minf(h * .5 - (4 if tc else 6), 62)), _say_look, .8 if tc else 1.0)
	draw_string(UI.bold, r.position + (Vector2(76, 21) if tc else Vector2(90, 28)), _who, HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if tc else 20, Color(UI.YELLOW, a))
	draw_multiline_string(UI.body, r.position + (Vector2(76, 40) if tc else Vector2(90, 52)), _say.substr(0, int(_say_n)), HORIZONTAL_ALIGNMENT_LEFT, tw, fs, -1, Color(UI.PAPER, a))

const CARDS: Array[Array] = [
	["Willkommen in Loothattan", "Eine Stadt aus Blöcken. Alles, was du siehst, kannst du einreißen, sprengen, klauen oder selbst bauen."],
	["Geld, Macht, Ruhm", "Verdien Geld mit krummen Dingern und eigenen Läden. Nimm den vier Gangs ihre Viertel ab. Sammle Follower mit Sprüngen, Verfolgungsjagden und immer höheren Türmen."],
	["Dein Ziel: der höchste Turm", "Im goldenen Turm sitzt Viktor Vandervault. Noch. Oben links steht immer, was als Nächstes dran ist, und das gelbe Licht zeigt dir den Weg."]]
func _card(sz: Vector2) -> void:
	var c: Array = CARDS[game.intro - 1]; var w := minf(680, sz.x - 60); var fs := 17 if game.touch.on else 21; var h := _wrap(c[1], UI.body, fs, w - 64) + 138
	var r := Rect2(sz.x * .5 - w * .5, sz.y - h - (18 if game.touch.on else 46), w, h)
	draw_style_box(UI.sb(Color(UI.INK, .93), 12), r)
	draw_string(UI.bold, r.position + Vector2(32, 54), c[0], HORIZONTAL_ALIGNMENT_LEFT, w - 64, 38, UI.PAPER)
	draw_multiline_string(UI.body, r.position + Vector2(32, 90), c[1], HORIZONTAL_ALIGNMENT_LEFT, w - 64, fs, -1, UI.PAPER)
	for i in 3: draw_circle(r.position + Vector2(40 + i * 20, h - 28), 6, UI.YELLOW if i == game.intro - 1 else Color(1, 1, 1, .25))
	draw_string(UI.semi, r.position + Vector2(0, h - 20), UI.t("Klick oder Leertaste: weiter" if game.intro < 3 else "Klick oder Leertaste: loslegen"), HORIZONTAL_ALIGNMENT_RIGHT, w - 32, 20, UI.YELLOW)

var _st := ""
var _st_t := 0.0
func station(n: String) -> void: _st = n; _st_t = 4.0

func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10: pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * .45))
	draw_colored_polygon(pts, col)

## Sterne, Steckbrief und Geld oben rechts
func _wanted(sz: Vector2) -> void:
	var tc := game.touch.on; var y := 152.0 if game.player.riding else 104.0; var rx := sz.x
	if tc: y = game.safe.position.y + 64; rx = game.safe.end.x + 6
	if tc: _txt(UI.bold, Vector2(game.safe.end.x - 320, game.safe.position.y + 36), "%s $" % tsd(game.money), 23, Color("8fe0a4"), HORIZONTAL_ALIGNMENT_RIGHT, 126)
	else:
		var gw := UI.bold.get_string_size("%s $" % tsd(game.money), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 26; draw_style_box(UI.sb(Color(UI.INK, .82), 9), Rect2(sz.x - 184 - gw, 16, gw, 44)); _txt(UI.bold, Vector2(sz.x - 323, 48), "%s $" % tsd(game.money), 28, Color("8fe0a4"), HORIZONTAL_ALIGNMENT_RIGHT, 126)
	var pol := game.police; var r := game.reich; var ft := "%s Follower" % tsd(r.follower) if not tc else tsd(r.follower)
	if tc: _txt(UI.semi, Vector2(rx - 326, game.safe.position.y + 56), ft + " Follower", 15, Color("ff8ac2"), HORIZONTAL_ALIGNMENT_RIGHT, 126)
	else:
		var fw := UI.semi.get_string_size(r.titel() + "  ·  " + ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24; draw_style_box(UI.sb(Color(UI.INK, .82), 8), Rect2(sz.x - 16 - fw, 66, fw, 30)); _txt(UI.semi, Vector2(sz.x - 328, 87), r.titel() + "  ·  " + ft, 18, Color("ff8ac2"), HORIZONTAL_ALIGNMENT_RIGHT, 300, false)
	if _gz > 0: _txt(UI.semi, Vector2(sz.x - 470 if not tc else rx - 446, 45 if not tc else game.safe.position.y + 35), "+%s" % tsd(_gz_n), 19 if not tc else 15, Color(Color("8fe0a4"), minf(1, _gz)), HORIZONTAL_ALIGNMENT_RIGHT, 150 if not tc else 110)
	if pol.stars == 0: return
	_st_t = 0
	if tc: draw_set_transform(Vector2(rx * .12 , y * .12), 0, Vector2(.88, .88))
	draw_style_box(UI.sb(Color(UI.INK, .86), 9), Rect2(rx - 226, y, 210, 92))
	var blink := pol.seen or fmod(Time.get_ticks_msec() * .004, 2) < 1.2
	for i in 5: _star(Vector2(rx - 196 + i * 39, y + 22), 13, UI.YELLOW if i < pol.stars and blink else Color(1, 1, 1, .16))
	var w: Array[String] = []
	if pol.known_outfit >= 0: w.append(Player.OUTFITS[pol.known_outfit].name)
	if pol.known_car != "": w.append(_car(pol.known_car))
	draw_string(UI.semi, Vector2(rx - 216, y + 56), "Gesucht: " + (", ".join(w) if w.size() else "Unbekannt"), HORIZONTAL_ALIGNMENT_LEFT, 194, 15, UI.PAPER)
	if pol.seen: draw_string(UI.bold, Vector2(rx - 216, y + 80), "Sie sehen dich!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ff7a5c"))
	else:
		draw_rect(Rect2(rx - 216, y + 68, 190, 10), Color(1, 1, 1, .14)); draw_rect(Rect2(rx - 216, y + 68, 190 * clampf(pol.unseen / pol.lose_time(), 0, 1), 10), Color("49b56d"))
	if tc: draw_set_transform(Vector2.ZERO)
	if pol.arrest > .02:
		var c := sz * .5; draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * minf(pol.arrest, 1), 40, Color("3f8bff"), 7, true); _txt(UI.bold, c + Vector2(-100, 66), "Lauf!", 26, Color("ff7a5c"), HORIZONTAL_ALIGNMENT_CENTER, 200)

func _car(s: String) -> String:
	var a := s.split("_"); return Vehicle.KINDS[a[1]].name + " in " + Vehicle.NAMEN.get(a[0], "bunt")

## Laufender Job als blaue Zeile unter dem Kompass
var _zeile_da := false
func _job(sz: Vector2) -> void:
	var t: String = game.zeile()
	if t == "": t = game.leben.zeile()
	_zeile_da = t != ""
	if t == "": return
	var tc := game.touch.on; var mid := _mid(); var cx := mid.get_center().x if tc else sz.x * .5; var y := game.safe.position.y + 44 if tc else 66.0; var w := minf(UI.semi.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28, mid.size.x + 20 if tc else 560.0)
	draw_style_box(UI.sb(Color("155a94"), 7), Rect2(cx - w * .5, y, w, 30 if not tc else 26)); draw_string(UI.semi, Vector2(cx - w * .5 + 14, y + (19 if tc else 21)), t, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 18, UI.PAPER)

func _hint() -> String:
	var pl := game.player; var h := pl.hit; _soft = {}
	if pl.riding: return "" if pl.riding.speed > 2 or game.touch.on else "WASD fahren, Leertaste bremsen, X aussteigen" if pl.riding.schwimmt() else "WASD fahren, Leertaste driften, X aussteigen" if not pl.riding.fliegt() else "WASD fliegen, Leertaste steigen, C sinken, X aussteigen"
	if game.plan.aktiv(): return "F: %s bauen für %s $   R: drehen   X: abbrechen" % [game.plan.eintrag(game.plan.wahl).name, tsd(game.plan.preis(game.plan.wahl))] if game.plan.ok else game.plan.warum
	var far: float = 4.4 if h.is_empty() else minf(4.4, h.t); var so := pl.seek(); var who := game.people.hit(pl.eye(), pl.look(), far); var car: Vehicle = game.traffic.hit(pl.eye(), pl.look(), far).get("car")
	if not who and not car: who = so[0]; car = so[1]; if so[2].size(): h = so[2]
	if who:
		if who.calling > 0: return "F: 50 $ geben, damit %s auflegt" % who.who
		if who.job == "laden" and pl.waffe().size(): return "F: Überfall!"
		if who.job != "gang": return "F: mit %s sprechen" % who.who
	if car: return "F: Fahrer rauswerfen" if car.ai else "F: einsteigen" if car.rec.get("mine", false) else "F: Schloss knacken" if pl.inv.count(DB.id("dietrich")) and not car.fliegt() else "F: klauen"
	match pl.held_key():
		"doener", "verband": if pl.hp < 100: return "F: %s benutzen" % DB.item_name(pl.held())
		"weste": return "F: anziehen"
		"granate": return "F: werfen"
		"spraydose": return "F: dein Zeichen sprühen"
	if h.is_empty(): return ""
	match str(DB.blocks[h.id].key):
		"kiste": return "F: Kiste öffnen"
		"werkbank": return "F: Werkbank"
		"planungstisch": return "F: Coup planen"
		"beutetresor": return "F: Beute einlagern" if game.player.inv.count(DB.id("beutesack")) + game.player.inv.count(DB.id("schmuck")) > 0 else "F: Beutetresor"
		"waffenschrank": return "F: Munition und Weste auffüllen"
		"tunneltor": return "F: Tunnel prüfen"
		"lager", "fabrik": return "F: Handel öffnen"
		"stahltuer", "geheimregal": return "F: öffnen"
		"stahltuer_auf", "geheimregal_auf": return "F: schließen"
		"dynamit": return "F: zünden, dann weg!"
		"aufzug": return "F: Aufzug"
		"schild": return "F: Grundstück kaufen (3.500 $)" if not game.reich.nachbar and Karte.ch(Vector2i(h.pos.x >> 5, h.pos.z >> 5)) == "x" else ""
		"fahnenmast": return "F: deine Fahne hissen" if game.gangs.frei.size() else ""
		"geruest", "kran": return "Leertaste halten: hochklettern"
		"automat", "tresor": return "Halten: Selma knackt ihn mit dir" if h.id == 57 and game.crew.hat("dieb") else "Hart wie Stahl: Dynamit oder Bohrhammer" if pl.held_key() != "dynamit" else "F: Dynamit davorstellen"
	if pl.held() and DB.is_block(pl.held()) and game.world.placed.size() < 6: return "Rechtsklick: %s setzen" % DB.item_name(pl.held())
	return ""
var _soft := {}
