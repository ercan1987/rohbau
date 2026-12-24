class_name Hud
extends Control
## Fadenkreuz, Schnellleiste, Helme, Uhr, Kompass, Auftrag und Meldungen
var game: Main
var toasts: Array = []       # [text, icon, zeit]
var gains: Array = []        # [id, n, zeit]
var _name_t := 0.0
var _last := -1
var _red := 0.0
var _hp := 10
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
	Bus.health_changed.connect(func(v: int) -> void:
		if v < _hp: _red = 1
		_hp = v)
	Bus.say.connect(say)
	Bus.quest_event.connect(func(k: String, _n: int) -> void: if k.begins_with("ab_"): _digs += 1)
	Bus.quest_changed.connect(func() -> void: _flash_q = 1.0)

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
	_red = maxf(0, _red - dt * 1.6); _name_t -= dt; _flash_q = maxf(0, _flash_q - dt * .7); _place_t -= dt; _ch_t -= dt; _st_t -= dt
	if not (game.touch.on and _ch_t > 0): _say_t -= dt; _say_n = minf(_say.length(), _say_n + dt * 48)
	if game.active:
		var b := game.world.biome_name(game.player.pos())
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
		draw_style_box(UI.sb(UI.YELLOW if i == pl.sel else Color(1, 1, 1, .1), 7), r)
		if i == pl.sel: draw_style_box(UI.sb(Color("33404e"), 5), r.grow(-4))
		slot(self, r, pl.inv.slots[i])
		if not tc: draw_string(UI.semi, r.position + Vector2(5, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, .55))
	var h := pl.held()
	if h != _last: _last = h; _name_t = 2.4
	_tip_t -= 1
	if _tip_t <= 0:
		_tip_t = 4; var raw := _hint(); _tip = UI.t(raw); ctx = raw if raw.begins_with("Rechtsklick") and not raw.ends_with(" setzen") else ""
	var tip := _tip; var ty := y0 - (32 if tc else 46)
	if tip != "": _txt(UI.body, Vector2(0, ty), tip, 17, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	elif h and _name_t > 0: _txt(UI.semi, Vector2(0, ty), DB.item_name(h), 22, Color(UI.PAPER, minf(1, _name_t * 2)), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# Helme
	for i in 5:
		var v := clampi(pl.hp - i * 2, 0, 2); helm(Vector2(sf.position.x + 26 + i * 27, sf.end.y - 12) if tc and not bar else Vector2(x0 + 14 + i * 29, y0 - 24 + (10 if tc else 0)), v)
	if pl.coffee > 0: _txt(UI.semi, Vector2(x0 + S * 9, y0 - 16), "Koffein %d s" % int(pl.coffee), 17, UI.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 32 + 0)
	_clock(sz); _compass(cx); _wanted(sz); _job(sz)
	if _st_t > 0: _txt(UI.semi, Vector2(sf.end.x - 316, 136 if not tc else 78), _st + UI.t("  (R wechselt)"), 19, Color(UI.PAPER, minf(1, _st_t)), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_quest(sz); _dialog(sz)
	if _ch_t > 0:
		var ca := minf(1, minf(_ch_t, (5 - _ch_t) * 3)); draw_rect(Rect2(0, sz.y * .3 - 62, sz.x, 128), Color(UI.INK, .72 * ca))
		_txt(UI.semi, Vector2(0, sz.y * .3 - 22), _ch[0], 26, Color(UI.YELLOW, ca), HORIZONTAL_ALIGNMENT_CENTER, sz.x); _txt(UI.bold, Vector2(0, sz.y * .3 + 38), _ch[1], 58, Color(UI.PAPER, ca), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if pl.riding is Vehicle:
		var kr := Rect2(cx - 62, sf.end.y - 46, 124, 38) if tc else Rect2(sz.x - 176, 68, 160, 44)
		draw_style_box(UI.sb(Color(UI.INK, .82), 9), kr); draw_string(UI.bold, kr.position + Vector2(12, 29 if tc else 31), "%d km/h" % int(absf(pl.riding.speed) * 5), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.PAPER)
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

func helm(p: Vector2, v: int) -> void:
	for half in 2:
		var on := v > half; var c := UI.YELLOW if on else Color(UI.INK, .75)
		var pts := PackedVector2Array(); var sgn := -1.0 if half == 0 else 1.0
		pts.append(p)
		for k in 9: var a := PI * .5 * k / 8.0; pts.append(p + Vector2(sgn * sin(a) * 10, -cos(a) * 11))
		draw_colored_polygon(pts, c)
		draw_rect(Rect2(p.x - 13 if half == 0 else p.x, p.y, 13, 4), c.darkened(.18) if on else c)
	if v == 2: draw_rect(Rect2(p.x - 2, p.y - 12, 4, 11), Color("ffd673"))

## Freier Platz oben in der Mitte (Handy): zwischen Auftrag und Sternen
func _mid() -> Rect2:
	var a := game.safe.position.x + 292; var b := game.safe.end.x - (206 if game.police.stars > 0 else 112); var w := minf(430, b - a)
	return Rect2((a + b - w) * .5, game.safe.position.y + (74 if game.jobs.cur != "" else 44), w, 100)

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
	var to := Vector3(16.5, 0, 16.5) - game.player.pos(); var hd := angle_difference(yaw, atan2(-to.x, -to.z)); var hx := clampf(cx - hd / 1.3 * w * .5, r.position.x + 12, r.end.x - 12)
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 9, 33), Vector2(hx, 24), Vector2(hx + 9, 33)]), Color("49b56d")); draw_rect(Rect2(hx - 6, 33, 12, 9), Color("49b56d"))
	var dist := Vector2(to.x, to.z).length()
	if dist > 24: _txt(UI.semi, Vector2(hx - 40, 62), "%d m" % int(dist), 15, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, 80)

func _wrap(t: String, f: Font, sz: int, w: float) -> float: return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, sz).y

## Auftrag mit Etappe und Schritten. Der aktuelle Schritt ist hervorgehoben
func _quest(_sz: Vector2) -> void:
	var tc := game.touch.on; var qs := game.quests; var q := qs.current(); var w := 272.0 if tc else 336.0
	if q.is_empty(): quest_h = 0; return
	var now := qs.step(); var hs: Array[float] = []; var h := 62.0
	var list: Array = q.steps; var head := str(q.title)
	if list.size() > (1 if tc else 3):
		var at := maxi(0, list.find(now)); head += "  (%d von %d)" % [at + 1, list.size()]; list = list.slice(at, at + (1 if tc else 2))
	if tc: draw_set_transform(Vector2(game.safe.position.x - 6, game.safe.position.y - 6))
	for s: Array in list:
		var t := maxf(24, _wrap(UI.t(s[0]), UI.body, 16, w - (56 if s[2] == 1 else 92)) + 6); hs.append(t); h += t
	var src := ""
	if not now.is_empty() and now[1].begins_with("mat:"): src = DB.items[DB.id(now[1].substr(4))].src
	if src != "": h += _wrap(src, UI.body, 14, w - 56) + 6
	quest_h = h
	draw_style_box(UI.sb(UI.PAPER, 6), Rect2(16, 16, w, h))
	var hc := UI.BLUE.lerp(UI.YELLOW, _flash_q)
	draw_style_box(UI.sb(hc, 6), Rect2(16, 16, w, 48)); draw_rect(Rect2(16, 56, w, 8), hc)
	draw_string(UI.semi, Vector2(28, 33), "Etappe %d von 5: %s" % [q.ch + 1, Quests.CHAPTERS[q.ch]], HORIZONTAL_ALIGNMENT_LEFT, w - 24, 15, Color(UI.PAPER, .85))
	draw_string(UI.bold, Vector2(28, 55), head, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 23, UI.PAPER)
	var y := 72.0
	for i in list.size():
		var s: Array = list[i]; var st := qs.state(s); var ok := st[0] >= st[1]; var cur: bool = s == now
		if cur: draw_style_box(UI.sb(Color("ffe9b0"), 5), Rect2(20, y - 3, w - 8, hs[i] - 1 + ((_wrap(src, UI.body, 14, w - 56) + 6) if src != "" else 0.0)))
		var c := Vector2(35, y + 10)
		draw_circle(c, 8, Color("3a9a5b") if ok else UI.ORANGE if cur else Color("c9c5b8"))
		if ok: draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(-1, 3.5), c + Vector2(4.5, -3.5)]), UI.PAPER, 2.4)
		draw_multiline_string(UI.body, Vector2(50, y + 16), UI.t(s[0]), HORIZONTAL_ALIGNMENT_LEFT, w - (56 if s[2] == 1 else 92), 16, -1, Color(UI.INK, .5) if ok and not cur else UI.INK)
		if st[1] > 1: draw_string(UI.bold, Vector2(16 + w - 62, y + 16), "%d %%" % st[0] if s[1] == "site" else "%d/%d" % [st[0], st[1]], HORIZONTAL_ALIGNMENT_RIGHT, 52, 17, Color("2b8a57") if ok else UI.ORANGE.darkened(.15))
		y += hs[i]
		if cur and src != "":
			draw_multiline_string(UI.body, Vector2(50, y + 10), src, HORIZONTAL_ALIGNMENT_LEFT, w - 56, 14, -1, Color("7a5a12")); y += _wrap(src, UI.body, 14, w - 56) + 6
	if tc: draw_set_transform(Vector2.ZERO)

## Kopf mit Frisur oder Helm
func face(at: Vector2, l: Dictionary, k: float) -> void:
	var hel: bool = l.get("helmet", "") != ""
	draw_style_box(UI.sb(Color(l.shirt), int(8 * k)), Rect2(at + Vector2(-26, 24) * k, Vector2(52, 20) * k))
	draw_style_box(UI.sb(Color(l.hair), int(12 * k)), Rect2(at + Vector2(-21, -22) * k, Vector2(42, 44) * k))
	draw_style_box(UI.sb(Color(l.skin), int(9 * k)), Rect2(at + Vector2(-17, -16) * k, Vector2(34, 40) * k))
	var blink := 1.0 if fmod(Time.get_ticks_msec() * .001, 3.4) > .14 else .15
	for x: float in [-7.0, 7.0]: draw_rect(Rect2(at + Vector2(x - 2.5, 1 - 4 * blink) * k, Vector2(5, 8 * blink) * k), UI.INK)
	var open := absf(sin(Time.get_ticks_msec() * .014)) * 5 if _say_n < _say.length() else 0.0
	draw_style_box(UI.sb(Color("8a3b30"), int(2 * k)), Rect2(at + Vector2(-6, 13) * k, Vector2(12, 3 + open) * k))
	if hel: draw_style_box(UI.sb(Color(l.helmet), int(12 * k)), Rect2(at + Vector2(-21, -28) * k, Vector2(42, 22) * k)); draw_rect(Rect2(at + Vector2(-24, -10) * k, Vector2(48, 5) * k), Color(l.helmet).darkened(.15))

var _who := ""
var _say := ""
var _say_n := 0.0
var _say_t := 0.0
var _say_look := {}
var _say_h := 0.0
var _ch := ["", ""]
var _ch_t := 0.0
func say(who: String, t: String, l: Dictionary) -> void: _who = who; _say = UI.t(t); t = _say; _say_n = 0; _say_t = 5.0 + t.length() * .055; _say_look = l
func chapter(a: String, b: String) -> void: _ch = [a, b]; _ch_t = 5.0; Sfx.play("fanfare", .5)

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
	["Willkommen auf der Baustelle", "Ein Konzern wollte hier eine ganze Stadt bauen und ging mittendrin pleite. Die Leute sind geblieben. Der grüne Container ist ab heute dein Zuhause."],
	["Dein Ziel: der Fernsehturm", "Von hier kommt nachts der alte Schichtplan. Dann fahren die Baumaschinen los und reißen alles ein. Bau den Turm fertig, dann übernimmst du die Bauleitung und die Stadt erwacht."],
	["So kommst du hin", "Fünf Etappen: ankommen, Ritas Haus bauen, Strom in die Straße bringen, die Konzernbank knacken, den Turm vollenden. Oben links steht immer, was dran ist. Das gelbe Licht zeigt dir den Weg."]]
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
	var tc := game.touch.on; var y := 122.0 if game.player.riding is Vehicle else 70.0; var rx := sz.x
	if tc: y = game.safe.position.y + 56; rx = game.safe.end.x + 6
	if tc: _txt(UI.bold, Vector2(game.safe.end.x - 320, game.safe.position.y + 36), "%d €" % game.money, 23, Color("8fe0a4"), HORIZONTAL_ALIGNMENT_RIGHT, 126)
	else: _txt(UI.bold, Vector2(sz.x - 316, 46), "%d €" % game.money, 28, Color("8fe0a4"), HORIZONTAL_ALIGNMENT_RIGHT, 126)
	var pol := game.police
	if pol.alarm > 0: _txt(UI.bold, Vector2(0, sz.y * .24), "Stiller Alarm: %d" % ceili(pol.alarm), 34, Color("ff7a5c"), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if pol.stars == 0: return
	_st_t = 0
	if tc: draw_set_transform(Vector2(rx * .12 , y * .12), 0, Vector2(.88, .88))
	draw_style_box(UI.sb(Color(UI.INK, .86), 9), Rect2(rx - 226, y, 210, 92))
	var blink := pol.seen or fmod(Time.get_ticks_msec() * .004, 2) < 1.2
	for i in 6: _star(Vector2(rx - 204 + i * 33, y + 22), 13, UI.YELLOW if i < pol.stars and blink else Color(1, 1, 1, .16))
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
	var a := s.split("_")
	return ({"rot": "roter ", "blau": "blauer ", "gelb": "gelber ", "gruen": "grüner "}[a[0]] if a[1] != "polizei" else "") + str(Vehicle.KINDS[a[1]].name)

## Laufender Job als blaue Zeile unter dem Kompass
func _job(sz: Vector2) -> void:
	if game.jobs.cur == "": return
	var t: String = str(Jobs.LIST[game.jobs.cur].title) + ": " + game.jobs.line; var tc := game.touch.on; var mid := _mid(); var cx := mid.get_center().x if tc else sz.x * .5; var y := game.safe.position.y + 44 if tc else 66.0; var w := minf(UI.semi.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28, mid.size.x + 20 if tc else 560.0)
	draw_style_box(UI.sb(Color("155a94"), 7), Rect2(cx - w * .5, y, w, 30 if not tc else 26)); draw_string(UI.semi, Vector2(cx - w * .5 + 14, y + (19 if tc else 21)), t, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 18, UI.PAPER)

func _hint() -> String:
	var pl := game.player
	if not game.playing(): return ""
	if pl.riding is Vehicle: return "WASD fahren, Leertaste bremsen, X aussteigen" if game.quests.count.get("einsteigen", 0) < 4 or absf(pl.riding.speed) < .3 else ""
	if pl.riding: return "WASD fahren, Umschalt Gas, Leertaste absteigen"
	if _look_t <= 0:
		_look_t = 2
		var far := 4.2 if pl.hit.is_empty() else minf(4.2, pl.hit.t); _look = ""
		var who := game.people.hit(pl.eye(), pl.look(), far); var car := game.traffic.hit(pl.eye(), pl.look(), far)
		if not who and not car:
			var so := pl.seek(); who = so[0]; car = so[1]; _soft = so[3]
		else: _soft = {}
		if who: _look = "Rechtsklick: 50 € zustecken, damit %s auflegt" % who.who if who.calling > 0 else "Rechtsklick: mit %s sprechen" % who.who
		elif car and car.ai: _look = "Rechtsklick: Fahrer rauswerfen, %s nehmen" % car.title()
		elif car: _look = "Rechtsklick: %s fahren" % car.title() if car.rec.get("mine", false) or pl.inv.count(DB.id("schluessel_" + car.color)) > 0 else "Rechtsklick: Schloss knacken" if pl.inv.count(DB.id("dietrich")) > 0 else "%s, abgeschlossen. Schlüssel oder Dietrich nötig" % car.title()
	_look_t -= 1
	if _look != "": return _look
	if pl.held_key() == "scanner": return pl.ghost.hint()
	var h := pl.hit if _soft.is_empty() else _soft
	if h.is_empty(): return ""
	var k: String = DB.blocks[h.id].key
	match k:
		"kiste": return "Rechtsklick: Werkzeugkiste öffnen"
		"werkbank": return "Rechtsklick: an der Werkbank bauen"
		"spind": return "Rechtsklick: umziehen"
		"bett": return "Rechtsklick: schlafen (ab dem Abend)"
		"schild":
			if game.sites.sign_at(h.pos) != "": return "Rechtsklick: Material einbauen" if game.quests.current().has("site") else "Hier entsteht etwas Großes. Folge erst deinem Auftrag"
		"schalter", "schalter_an": return "Rechtsklick: umschalten"
		"generator": return "Rechtsklick mit Benzinkanister: auftanken"
		"kuehlschrank", "waschmaschine", "automat", "schaltschrank", "server": return "%s: abbauen zerlegt das Gerät" % DB.blocks[h.id].name
		"geruest", "kranstahl": return "Leertaste halten: hochklettern"
	if pl.held_key() == "betonsack": return "Rechtsklick: Beton in die Schalung gießen"
	if pl.held_key() == "hackmodul": return "Rechtsklick auf eine Baumaschine: hacken"
	if pl.held() and DB.is_block(pl.held()) and game.world.placed.size() < 5: return "Rechtsklick: %s setzen" % DB.item_name(pl.held())
	var st := game.quests.step()
	if _digs < 6 and st.size() and str(st[1]).begins_with("ab_"): return "Linke Maustaste gedrückt halten: abbauen"
	return ""
var _digs := 0
var _soft := {}
