class_name Touch
extends Control
## Steuerung mit den Daumen: links laufen, rechts umsehen, dazu Knöpfe je nach Lage.
const STICK := 56.0
const LOOK := 2.7
var game: Main
var on := false
var vec := Vector2.ZERO           # Laufstick, Länge 0 bis 1
var run := false
var looking := 0.0                # Sekunden seit dem letzten Umsehen, 0 = gerade dabei
var btns: Array[Dictionary] = []
var _f: Dictionary = {}           # Finger -> {kind, act, from, t, way}
var _base := Vector2.ZERO
var _knob := Vector2.ZERO
var _off: Dictionary = {}         # Aktion -> Bild, in dem sie losgelassen wird
var _sig := 0
var _pulse := 0.0
var zielt := false

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_priority = -10

func stick() -> Vector2: return vec if on else Input.get_vector("left", "right", "fwd", "back")

## Welche Knöpfe gerade gebraucht werden
func _layout() -> void:
	btns.clear()
	var s := game.safe; var r := s.end.x; var b := s.end.y; var pl := game.player
	_btn("pause", Vector2(r - 28, s.position.y + 28), 22, UI.INK)
	_btn("handy", Vector2(r - 80, s.position.y + 28), 22, UI.INK)
	var g := pl.waffe()
	if pl.riding:
		if pl.riding.fliegt(): _btn("jump", Vector2(r - 52, b - 150), 40, UI.BLUE, "sprung"); _btn("crouch", Vector2(r - 52, b - 52), 40, UI.BLUE, "runter")
		else:
			_btn("jump", Vector2(r - 62, b - 62), 46, Color("b3261e"), "drift"); _btn("radio", Vector2(r - 62, b - 156), 28, UI.INK)
			if Leben.t(pl.riding, "nitro") > 0: _btn("run", Vector2(r - 236, b - 60), 32, Color("1f8fd0"), "drift")
			if pl.held_key() in ["pistole", "mp"]: _btn("dig", Vector2(r - 154, b - 146), 38, UI.ORANGE, "schuss")
		_btn("leave", Vector2(r - 160, b - 52), 36, UI.BLUE, "raus"); return
	if game.plan.aktiv():
		_btn("use", Vector2(r - 62, b - 128), 50, Color("2b8a57"), "bauen"); _btn("drehen", Vector2(r - 160, b - 128), 32, UI.INK); _btn("weg", Vector2(r - 160, b - 50), 30, UI.INK); _btn("jump", Vector2(r - 52, b - 44), 34, UI.BLUE, "sprung"); return
	_btn("jump", Vector2(r - 48, b - 48), 36, UI.BLUE, "sprung")
	_btn("use", Vector2(r - 58, b - 148), 44, Color("2b8a57"), "hand")
	_btn("dig", Vector2(r - 154, b - 112), 48, UI.ORANGE, "hammer" if g.is_empty() else "schuss")
	if g.size(): _btn("zielen", Vector2(r - 232, b - 60), 28, UI.INK); _btn("laden", Vector2(r - 246, b - 132), 24, UI.INK)
	else: zielt = false
	if pl.climbing(): _btn("crouch", Vector2(r - 238, b - 60), 28, UI.BLUE, "runter")

func _btn(act: String, p: Vector2, r: float, col: Color, icon := "") -> void:
	btns.append({"act": act, "p": p, "r": r, "col": col, "icon": icon if icon != "" else act})

func _down(act: String) -> bool:
	for k: int in _f: if _f[k].act == act: return true
	return false

var _new: Dictionary = {}
## Frisch gedrückt? Gilt genau einmal, egal wann im Bild der Finger ankam
func fresh(act: String) -> bool:
	if _new.erase(act): return true
	return not on and Input.is_action_just_pressed(act)
func press(act: String) -> void: _off.erase(act); _new[act] = true; Input.action_press(act)
## Erst im nächsten Bild loslassen, sonst geht ein kurzer Tipp verloren
func release(act: String) -> void: _off[act] = Engine.get_process_frames() + 2
func clear() -> void:
	for k: int in _f: if _f[k].act != "": release(_f[k].act)
	_f.clear(); vec = Vector2.ZERO; run = false

func _process(dt: float) -> void:
	for a: String in _off.keys(): if Engine.get_process_frames() >= _off[a]: Input.action_release(a); _off.erase(a); _new.erase(a)
	visible = on and game.playing()
	if not visible:
		if _f.size(): clear()
		return
	looking = 0.0 if _f.values().any(func(e: Dictionary) -> bool: return e.kind == "look") else looking + dt
	_layout()
	var hint: bool = game.hud.ctx != ""; _pulse = _pulse + dt * 5 if hint else 0.0
	var sig := hash([btns.map(func(b: Dictionary) -> Array: return [b.act, b.p]), _f.keys(), _knob, _base, hint, game.player.held(), int(_pulse * 6)])
	if sig != _sig: _sig = sig; queue_redraw()

func handle(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: _begin(e.index, e.position)
		elif _f.has(e.index): _end(e.index)
	elif e is InputEventScreenDrag and _f.has(e.index): _drag(e)

func _begin(i: int, p: Vector2) -> void:
	for k in 9:
		if game.player.riding == null and game.hud.slot_rect(k).grow_individual(2, 10, 2, 16).has_point(p): game.player.select(k); return
	var best: Dictionary = {}; var bd := 14.0
	for b: Dictionary in btns:
		var d := p.distance_to(b.p) - float(b.r)
		if d < bd: bd = d; best = b
	if best.size():
		match str(best.act):
			"pause": game.pause()
			"handy": game.open_phone(game.phone.tab)
			"radio": game.hud.station(Sfx.next_station())
			"drehen": game.plan.drehe()
			"weg": game.plan.abbrechen()
			"zielen": zielt = not zielt; Sfx.play("klick")
			"laden": game.player.nachladen()
			_: _f[i] = {"kind": "btn", "act": best.act, "from": p, "t": Time.get_ticks_msec(), "way": 0.0}; press(best.act)
		return
	if game.hud._say_t > 0 and Rect2(game.hud._mid().position, Vector2(game.hud._mid().size.x, game.hud._say_h)).has_point(p): game.hud._say_t = minf(game.hud._say_t, .3); return      # Tippen schließt die Sprechblase
	if p.x < size.x * .42 and not _f.values().any(func(e: Dictionary) -> bool: return e.kind == "stick"):
		_f[i] = {"kind": "stick", "act": "", "from": p, "t": 0, "way": 0.0}; _base = p; _knob = p; return
	_f[i] = {"kind": "look", "act": "", "from": p, "t": Time.get_ticks_msec(), "way": 0.0}

func _drag(e: InputEventScreenDrag) -> void:
	var f: Dictionary = _f[e.index]
	if f.kind == "stick":
		var v := e.position - _base; var l := v.length()
		if l > STICK * 1.5: _base = e.position - v / l * STICK * 1.5; v = e.position - _base; l = v.length()
		run = l > STICK * 1.2 or (run and l > STICK); _knob = e.position
		vec = Vector2.ZERO if l < 7 else v / l * clampf((l - 7) / (STICK * .75), 0, 1)
	else:
		# Auch der Finger auf dem Abbau-Knopf dreht die Kamera
		f.way += e.relative.length()
		if f.kind == "look" or f.way > (4 if f.act == "dig" and game.player.waffe().size() else 12): game.player.turn(e.relative * LOOK * game.sens)

func _end(i: int) -> void:
	var f: Dictionary = _f[i]; _f.erase(i)
	if f.kind == "stick": vec = Vector2.ZERO; run = false
	elif f.act != "": release(f.act)
	elif Time.get_ticks_msec() - f.t < 260 and f.way < 10 and game.hud.ctx != "": press("use"); release("use")

func _draw() -> void:
	var s := game.safe; var held := _f.values().any(func(e: Dictionary) -> bool: return e.kind == "stick")
	var c := _base if held else Vector2(s.position.x + 92, s.end.y - 92)
	draw_circle(c, STICK + 8, Color(UI.INK, .3 if held else .18)); draw_arc(c, STICK + 8, 0, TAU, 40, Color(UI.YELLOW if run else UI.PAPER, .75 if held else .3), 3, true)
	draw_circle(c + ((_knob - c).limit_length(STICK) if held else Vector2.ZERO), 24, Color(UI.YELLOW if run else UI.PAPER, .85 if held else .35))
	for b: Dictionary in btns:
		var d := _down(b.act); var r: float = b.r * (.93 if d else 1.0)
		if b.act == "use" and game.hud.ctx != "": draw_arc(b.p, r + 5 + sin(_pulse) * 2, 0, TAU, 36, UI.YELLOW, 4, true)
		draw_circle(b.p, r, Color((b.col as Color).lightened(.2) if d else b.col, .92 if d else .72), true, -1, true); draw_arc(b.p, r, 0, TAU, 36, Color(UI.PAPER, .55), 2, true)
		_icon(b.icon, b.p, r)

func _poly(at: Vector2, k: float, pts: Array) -> void:
	var a := PackedVector2Array()
	for p: Vector2 in pts: a.append(at + p * k)
	draw_colored_polygon(a, UI.PAPER)

func _icon(n: String, p: Vector2, r: float) -> void:
	var k := r / 40.0; var W := UI.PAPER
	match n:
		"pause": for x: float in [-9, 3]: draw_rect(Rect2(p + Vector2(x, -9) , Vector2(6, 18)), W)
		"handy":
			draw_rect(Rect2(p + Vector2(-8, -13), Vector2(16, 26)), W); draw_rect(Rect2(p + Vector2(-5.5, -10), Vector2(11, 17)), UI.BLUE); draw_circle(p + Vector2(0, 10), 1.6, UI.INK)
		"sprung": _poly(p, k, [Vector2(0, -20), Vector2(18, 0), Vector2(8, 0), Vector2(8, 18), Vector2(-8, 18), Vector2(-8, 0), Vector2(-18, 0)])
		"runter": _poly(p, k, [Vector2(0, 20), Vector2(18, 0), Vector2(8, 0), Vector2(8, -18), Vector2(-8, -18), Vector2(-8, 0), Vector2(-18, 0)])
		"drift": draw_string(UI.bold, p + Vector2(-r, 8), "Drift", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 22, W)
		"raus": draw_string(UI.bold, p + Vector2(-r, 7), "Raus", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 21, W)
		"radio": draw_circle(p + Vector2(-6, 9), 5, W); draw_circle(p + Vector2(8, 6), 5, W); draw_line(p + Vector2(-2, 9), p + Vector2(-2, -11), W, 3); draw_line(p + Vector2(12, 6), p + Vector2(12, -14), W, 3); draw_line(p + Vector2(-3, -10), p + Vector2(13, -13), W, 6)
		"drehen": draw_arc(p, 11, -.6, 4.2, 20, W, 4, true); _poly(p + Vector2(10, -7), .5, [Vector2(-10, 4), Vector2(12, 4), Vector2(4, -16)])
		"weg": draw_line(p + Vector2(-8, -8), p + Vector2(8, 8), W, 4, true); draw_line(p + Vector2(8, -8), p + Vector2(-8, 8), W, 4, true)
		"bauen": draw_string(UI.bold, p + Vector2(-r, 8), "Bauen", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 24, W)
		"schuss": draw_texture_rect(DB.icons[game.player.held()], Rect2(p - Vector2.ONE * r * .62, Vector2.ONE * r * 1.24), false)
		"zielen": draw_arc(p, 12, 0, TAU, 24, UI.YELLOW if zielt else W, 3, true); for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(p + d * 7, p + d * 18, UI.YELLOW if zielt else W, 3)
		"laden": draw_arc(p, 9, -.6, 4.2, 20, W, 3, true); _poly(p + Vector2(8, -6), .42, [Vector2(-10, 4), Vector2(12, 4), Vector2(4, -16)])
		"hammer": draw_texture_rect(DB.icons[DB.id("vorschlag")], Rect2(p - Vector2.ONE * r * .62, Vector2.ONE * r * 1.24), false)
		"hand":
			var h := game.player.held()
			if h and game.hud.ctx == "" and DB.items[h].get("tool") == null and game.player.waffe().is_empty(): draw_texture_rect(DB.icons[h], Rect2(p - Vector2.ONE * r * .62, Vector2.ONE * r * 1.24), false); return
			# Tippende Hand
			for e: Array in [[-7, -24, 9, 34], [2, -8, 8, 20], [10, -6, 8, 20], [18, -2, 7, 18]]: draw_style_box(UI.sb(W, 4), Rect2(p + Vector2(e[0], e[1]) * k, Vector2(e[2], e[3]) * k))
			_poly(p, k, [Vector2(-7, 6), Vector2(25, 8), Vector2(23, 20), Vector2(17, 27), Vector2(-3, 27), Vector2(-20, 9), Vector2(-16, 3), Vector2(-7, 10)])
