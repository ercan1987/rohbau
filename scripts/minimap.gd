class_name MiniMap
extends Control
## Gedrehte Karte unten links. Das Bild der Stadt ist fertig gebacken, ein Bildpunkt je Meter.
static var bild: ImageTexture
var SZ := Vector2(210, 156)
var Z := 1.35
var game: Main
static func lade() -> ImageTexture:
	if not bild: var i := Image.new(); i.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/karte.bin")); bild = ImageTexture.create_from_image(i)
	return bild
func _ready() -> void: lade(); clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; place()
func place() -> void:
	var s := game.safe
	if game.touch.on: SZ = Vector2(124, 92); position = Vector2(s.position.x + 10, s.position.y + 14 + game.hud.quest_h)
	else: SZ = Vector2(210, 156); position = Vector2(16, get_parent().get_viewport().get_visible_rect().size.y - SZ.y - 16)
	size = SZ
func _process(_dt: float) -> void:
	place(); visible = game.active and game.intro == 0 and not game.phone.visible
	if visible and game.ui_tick: queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SZ), Color("2a66a0"))
	var pp := game.player.pos(); var c := SZ * Vector2(.5, .62); var yaw := game.player.yaw; var z := Z if game.player.riding == null else Z * .72
	var tf := Transform2D(yaw, c).scaled_local(Vector2(z, z)).translated_local(Vector2(-pp.x, -pp.z)); draw_set_transform_matrix(tf)
	draw_texture_rect(bild, Rect2(-192, -192, 384, 384), false); viertel(self, .16)
	var pol := game.police
	if pol.stars > 0 and not pol.seen: draw_circle(Vector2(pol.last.x, pol.last.z), 12 + pol.unseen * 2.2, Color(.25, .5, 1, .28))
	draw_set_transform_matrix(Transform2D.IDENTITY); punkte(self, tf, 1.0); ziele(self, tf, Rect2(Vector2.ZERO, SZ).grow(-11))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6.5, 7), c + Vector2(0, 3.5), c + Vector2(-6.5, 7)]), UI.PAPER)
	draw_rect(Rect2(Vector2.ZERO, SZ), Color("3f8bff") if pol.stars > 0 and fmod(Time.get_ticks_msec() * .003, 2) < 1 else UI.INK, false, 5)

## Viertel einfärben: Gelb gehört dir, sonst die Farbe der Gang
func viertel(k: CanvasItem, a: float) -> void:
	for y in range(-6, 6): for x in range(-6, 6):
		var q := Vector2i(x, y); if Karte.viertel(q) == "": continue
		k.draw_rect(Rect2(x * 32, y * 32, 32, 32), Color(game.krieg.farbe(q), a))
		if game.krieg.tuerme.has(q) and not game.krieg.tuerme[q].leer: k.draw_circle(Vector2(x * 32 + 16, y * 32 + 16), 4, Color(Gangs.WER[game.krieg.tuerme[q].v].farbe))
func punkte(k: CanvasItem, tf: Transform2D, g: float) -> void:
	for b: Vector3i in game.reich.betriebe: _dot(k, tf, Vector3(b), 4 * g, Color("8fe0a4"))
	for v: Vehicle in game.traffic.cars():
		if v.cop and v.ai: _dot(k, tf, v.body.pos, 5 * g, Color("ff4030") if fmod(Time.get_ticks_msec() * .004, 2) < 1 else Color("3f8bff"))
		elif v.rec.get("mine", false) and v != game.player.riding: _dot(k, tf, v.body.pos, 4 * g, UI.PAPER)
	for p: Person in game.people.all():
		if p.tot >= 0: continue
		if p.job == "cop": _dot(k, tf, p.body.pos, 3.5 * g, Color("3f8bff"))
		elif p.job == "gang" and p.wut > 0: _dot(k, tf, p.body.pos, 4 * g, Color("ff4030"))
		elif p.job == "freund": _dot(k, tf, p.body.pos, 3.5 * g, Color("49b56d"))
		elif p.calling > 0: _dot(k, tf, p.body.pos, 5 * g, Color("ff4030"))
		elif not p.favour.is_empty(): _dot(k, tf, p.body.pos, 3.5 * g, UI.YELLOW)
func ziele(k: CanvasItem, tf: Transform2D, r: Rect2) -> void:
	_edge(k, tf, r, Karte.WERKSTATT, Color("ff8a1f"), false); _edge(k, tf, r, Karte.HEIM, Color("49b56d"), true)
	for v: String in Gangs.WER: if not game.reich.meins(v): _edge(k, tf, r, game.gangs.mitte(v), Color(Gangs.WER[v].farbe), false)
	for e: Array in game.marken(): _edge(k, tf, r, e[0], e[1], true)
	for q: String in game.leben.offene(): _dot(k, tf, game.leben.ort(q), 5, Color("8fe0a4"))
	for c: String in Crew.LEUTE: if game.crew.frei(c): _dot(k, tf, game.crew.ort(c), 5, Color("ff8ac2"))
func _dot(k: CanvasItem, tf: Transform2D, p: Vector3, r: float, col: Color) -> void: var q := tf * Vector2(p.x, p.z); k.draw_circle(q, r + 1.5, UI.INK); k.draw_circle(q, r, col)
func _edge(k: CanvasItem, tf: Transform2D, r: Rect2, p: Vector3, col: Color, always: bool) -> void:
	var q := tf * Vector2(p.x, p.z); if not r.has_point(q) and not always: return
	q = q.clamp(r.position, r.end); k.draw_circle(q, 7.5, UI.INK); k.draw_circle(q, 5.5, col)
