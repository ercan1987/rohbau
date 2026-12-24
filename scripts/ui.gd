class_name UI
extends RefCounted
## Farben, Schriften und Bausteine der Oberfläche
const INK := Color("17212c")
const PAPER := Color("f7f5ee")
const BLUE := Color("1f5fae")
const ORANGE := Color("e8632c")
const YELLOW := Color("f2b01e")
const GREY := Color("8b949c")
static var bold: Font = load("res://assets/fonts/barlow-condensed-latin-800-normal.woff2")
static var semi: Font = load("res://assets/fonts/barlow-condensed-latin-600-normal.woff2")
static var body: Font = load("res://assets/fonts/barlow-latin-500-normal.woff2")

static func box(c: Color, r := 8, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_content_margin_all(pad); s.anti_aliasing_size = .7
	return s

## Gleiche Kästen beim Zeichnen wiederverwenden, statt sie jedes Bild neu anzulegen
static var _sb: Dictionary = {}
static func sb(c: Color, r := 8) -> StyleBoxFlat:
	var k := c.to_rgba32() * 100 + r
	if not _sb.has(k):
		if _sb.size() > 400: _sb.clear()
		_sb[k] = box(c, r)
	return _sb[k]

## Texte sprechen von Tasten. Mit Touch-Steuerung heißen sie anders
static var touch := false
static var _tx: Dictionary = {}
const SWAP: Array[Array] = [["WASD fahren, Leertaste bremsen, X aussteigen", "Links lenken und Gas geben, rechts umsehen"], ["WASD fahren, Umschalt Gas, Leertaste absteigen", "Links lenken, weit durchziehen gibt Gas"], ["Klick oder Leertaste: ", "Tippen: "], ["  (R wechselt)", ""],
	["Rechtsklick setzt das Modul, R dreht, X verwirft es", "Grüner Knopf setzt das Modul"], ["Klick im grünen Bereich, X bricht ab", "Tipp, wenn der Strich im Grünen ist"], ["Leertaste halten", "Sprungknopf halten"], ["Linke Maustaste gedrückt halten", "Orangen Knopf halten"], ["linke Maustaste halten", "orangen Knopf halten"],
	["Drück E und bau dort", "Öffne oben rechts das Handy und bau dort"], ["Mit E holst du dein Handy raus.", "Oben rechts ist dein Handy."], ["Handy (E), Jobs", "Handy, Jobs"], ["(E, an der", "(Handy, an der"], ["(E)", "(Handy)"], ["(1 bis 9) ", "(unten antippen) "],
	["mit Rechtsklick", "mit dem grünen Knopf"], [", Rechtsklick auf", ", grüner Knopf auf"], [": Rechtsklick", ": grüner Knopf"], ["Rechtsklick", "Grüner Knopf"]]
static func t(s: String) -> String:
	if not touch: return s
	if not _tx.has(s):
		if _tx.size() > 300: _tx.clear()
		var o := s
		for e: Array in SWAP: o = o.replace(e[0], e[1])
		_tx[s] = o
	return _tx[s]

static func label(t: String, size: int, col := PAPER, f: Font = null) -> Label:
	var l := Label.new(); l.text = t
	l.add_theme_font_override("font", f if f else body); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	return l

static func button(t: String, col: Color, size := 24, ink := PAPER) -> Button:
	var b := Button.new(); b.text = t
	b.add_theme_font_override("font", bold); b.add_theme_font_size_override("font_size", size)
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(st, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, .45))
	for st: Array in [["normal", col], ["hover", col.lightened(.12)], ["pressed", col.darkened(.15)], ["disabled", Color(col.darkened(.35), .7)], ["focus", Color(0, 0, 0, 0)]]:
		var s := box(st[1], 7, 9); s.content_margin_left = 18; s.content_margin_right = 18
		if st[0] == "normal" or st[0] == "hover": s.border_width_bottom = 4; s.border_color = col.darkened(.3)
		elif st[0] == "focus": s.draw_center = false; s.set_border_width_all(3); s.border_color = PAPER
		b.add_theme_stylebox_override(st[0], s)
	b.pressed.connect(func() -> void: Sfx.play("klick"))
	return b
