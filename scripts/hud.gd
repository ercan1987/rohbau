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
const S := 54.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	Bus.toast.connect(func(t: String, i: String) -> void:
		for e: Array in toasts:
			if e[0] == t: e[2] = 0.0; return
		toasts.append([t, i, 0.0])
		if toasts.size() > 3: toasts.pop_front())
	Bus.health_changed.connect(func(v: int) -> void:
		if v < _hp: _red = 1
		_hp = v)
	Bus.quest_changed.connect(func() -> void: _flash_q = 1.0)

func gained(id: int, n: int) -> void:
	for g: Array in gains:
		if g[0] == id and g[2] < 2.0: g[1] += n; g[2] = 0.0; return
	gains.append([id, n, 0.0])
	if gains.size() > 6: gains.pop_front()

func _process(dt: float) -> void:
	for e: Array in toasts: e[2] += dt
	for e: Array in gains: e[2] += dt
	toasts = toasts.filter(func(e: Array) -> bool: return e[2] < 4.5)
	gains = gains.filter(func(e: Array) -> bool: return e[2] < 2.6)
	_red = maxf(0, _red - dt * 1.6); _name_t -= dt; _flash_q = maxf(0, _flash_q - dt * .7); _place_t -= dt
	if game.active:
		var b := game.world.biome_name(game.player.pos())
		if b != _place: _place = b; _place_t = 3.5
	queue_redraw()

func _txt(f: Font, p: Vector2, t: String, s: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, shadow := true) -> void:
	if shadow: draw_string(f, p + Vector2(0, 2), t, al, w, s, Color(0, 0, 0, .55 * c.a))
	draw_string(f, p, t, al, w, s, c)

func _draw() -> void:
	if not game.active: return
	var sz := size; var pl := game.player; var cx := sz.x * .5
	if _red > 0: draw_rect(Rect2(Vector2.ZERO, sz), Color(.85, .12, .05, _red * .3))
	# Fadenkreuz
	if game.playing():
		var c := sz * .5
		for r: Rect2 in [Rect2(c.x - 9, c.y - 1, 18, 2), Rect2(c.x - 1, c.y - 9, 2, 18)]: draw_rect(r.grow(1), Color(0, 0, 0, .35)); draw_rect(r, Color(1, 1, 1, .92))
	# Schnellleiste
	var x0 := cx - S * 4.5 - 16; var y0 := sz.y - S - 16
	draw_style_box(UI.box(Color(UI.INK, .82), 10), Rect2(x0 - 6, y0 - 6, S * 9 + 44, S + 12))
	for i in 9:
		var r := Rect2(x0 + i * (S + 4), y0, S, S)
		draw_style_box(UI.box(UI.YELLOW if i == pl.sel else Color(1, 1, 1, .1), 7), r)
		if i == pl.sel: draw_style_box(UI.box(Color("33404e"), 5), r.grow(-4))
		slot(self, r, pl.inv.slots[i])
		draw_string(UI.semi, r.position + Vector2(5, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, .55))
	var h := pl.held()
	if h != _last: _last = h; _name_t = 2.4
	var tip := _hint()
	if tip != "": _txt(UI.body, Vector2(0, y0 - 46), tip, 17, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	elif h and _name_t > 0: _txt(UI.semi, Vector2(0, y0 - 46), DB.item_name(h), 22, Color(UI.PAPER, minf(1, _name_t * 2)), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# Helme
	for i in 5:
		var v := clampi(pl.hp - i * 2, 0, 2); helm(Vector2(x0 + 14 + i * 29, y0 - 24), v)
	if pl.coffee > 0: _txt(UI.semi, Vector2(x0 + S * 9, y0 - 16), "Koffein %d s" % int(pl.coffee), 17, UI.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 32 + 0)
	_clock(sz); _compass(cx); _quest(sz)
	# Meldungen
	for i in toasts.size():
		var e: Array = toasts[i]; var a := minf(1, minf(e[2] * 6, (4.5 - e[2]) * 2))
		var w := UI.body.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 66
		var r := Rect2(cx - w * .5, 74 + i * 46 - (1 - a) * 12, w, 40)
		draw_style_box(UI.box(Color(UI.INK, .88 * a), 8), r)
		var ic: Texture2D = DB.icons.get(DB.id(e[1]))
		if ic: draw_texture_rect(ic, Rect2(r.position + Vector2(9, 3), Vector2(34, 34)), false, Color(1, 1, 1, a))
		draw_string(UI.body, r.position + Vector2(50, 26), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(UI.PAPER, a))
	for i in gains.size():
		var g: Array = gains[i]; var a := minf(1, (2.6 - g[2]) * 2); var y := sz.y - 110 - (gains.size() - i) * 34
		draw_texture_rect(DB.icons[g[0]], Rect2(sz.x - 52, y - 22, 30, 30), false, Color(1, 1, 1, a))
		_txt(UI.semi, Vector2(sz.x - 360, y), "%s  +%d" % [DB.item_name(g[0]), g[1]], 19, Color(UI.PAPER, a), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if _place_t > 0: _txt(UI.bold, Vector2(0, sz.y * .3), _place, 46, Color(UI.PAPER, minf(1, minf(_place_t, (3.5 - _place_t) * 2))), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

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

func _clock(sz: Vector2) -> void:
	var r := Rect2(sz.x - 176, 16, 160, 44)
	draw_style_box(UI.box(Color(UI.INK, .82), 9), r)
	var night := game.sky.is_night; var c := r.position + Vector2(24, 22)
	if night: draw_circle(c, 9, Color("dfe6ff")); draw_circle(c + Vector2(4, -3), 8, UI.INK)
	else:
		draw_circle(c, 7, UI.YELLOW)
		for i in 8: var d := Vector2.from_angle(i * PI / 4); draw_line(c + d * 9, c + d * 12, UI.YELLOW, 2)
	draw_string(UI.bold, r.position + Vector2(44, 31), game.sky.clock(), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.PAPER)
	draw_string(UI.semi, r.position + Vector2(110, 29), "Tag %d" % game.sky.day, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GREY)

func _compass(cx: float) -> void:
	var w := 330.0; var r := Rect2(cx - w * .5, 18, w, 30)
	draw_style_box(UI.box(Color(UI.INK, .72), 8), r)
	var yaw := game.player.yaw
	for e: Array in [["N", 0.0], ["O", -PI / 2], ["S", PI], ["W", PI / 2]]:
		var d := angle_difference(yaw, e[1]); var x := cx - d / 1.3 * w * .5
		if absf(d) < 1.2: draw_string(UI.bold, Vector2(x - 20, 40), e[0], HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color(UI.PAPER, 1.2 - absf(d)))
	var to := Vector3(16.5, 0, 16.5) - game.player.pos(); var hd := angle_difference(yaw, atan2(-to.x, -to.z)); var hx := clampf(cx - hd / 1.3 * w * .5, r.position.x + 12, r.end.x - 12)
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 9, 33), Vector2(hx, 24), Vector2(hx + 9, 33)]), Color("49b56d")); draw_rect(Rect2(hx - 6, 33, 12, 9), Color("49b56d"))
	var dist := Vector2(to.x, to.z).length()
	if dist > 24: _txt(UI.semi, Vector2(hx - 40, 62), "%d m" % int(dist), 15, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, 80)

func _quest(sz: Vector2) -> void:
	var q := game.quests.current()
	if q.is_empty(): return
	var w := 306.0; var r := Rect2(16, 16, w, 108)
	draw_style_box(UI.box(UI.PAPER, 6), r)
	draw_style_box(UI.box(UI.BLUE.lerp(UI.YELLOW, _flash_q), 6), Rect2(16, 16, w, 32)); draw_rect(Rect2(16, 40, w, 8), UI.BLUE.lerp(UI.YELLOW, _flash_q))
	draw_string(UI.bold, Vector2(28, 39), "%s" % q.title, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 21, UI.PAPER)
	draw_multiline_string(UI.body, Vector2(28, 68), q.text, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 15, 2, UI.INK)
	var k := clampf(float(game.quests.progress) / q.n, 0, 1)
	draw_style_box(UI.box(Color("d9d5c8"), 4), Rect2(28, 106, w - 74, 8))
	if k > 0: draw_style_box(UI.box(UI.ORANGE, 4), Rect2(28, 106, maxf(8, (w - 74) * k), 8))
	draw_string(UI.semi, Vector2(16 + w - 60, 116), "%d/%d" % [mini(game.quests.progress, q.n), q.n], HORIZONTAL_ALIGNMENT_RIGHT, 50, 16, UI.INK)

func _hint() -> String:
	var pl := game.player
	if not game.playing(): return ""
	if pl.riding: return "WASD fahren, Umschalt Gas, Leertaste absteigen"
	if pl.held_key() == "scanner": return pl.ghost.hint()
	var h := pl.hit
	if h.is_empty(): return ""
	var k: String = DB.blocks[h.id].key
	match k:
		"kiste": return "Rechtsklick: Werkzeugkiste öffnen"
		"werkbank": return "Rechtsklick: an der Werkbank bauen"
		"schalter", "schalter_an": return "Rechtsklick: umschalten"
		"generator": return "Rechtsklick mit Benzinkanister: auftanken"
		"kuehlschrank", "waschmaschine", "automat", "schaltschrank", "server": return "%s: abbauen zerlegt das Gerät" % DB.blocks[h.id].name
		"geruest", "kranstahl": return "Leertaste halten: hochklettern"
	if pl.held_key() == "betonsack": return "Rechtsklick: Beton in die Schalung gießen"
	return ""
