class_name MiniMap
extends Control
## Gedrehte Karte unten links: Straßen, Ziele, Polizei
var SZ := Vector2(210, 156)
const Z := 1.75          # Pixel je Meter
var game: Main
var tex: Dictionary = {}
var _todo: Array[Vector2i] = []
var _touched: Dictionary = {}
var _t := 0.0

func _ready() -> void:
	clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; custom_minimum_size = SZ
	place()
	Bus.plot_loaded.connect(func(k: Vector2i) -> void: if not k in _todo: _todo.append(k))
	Bus.block_changed.connect(func(p: Vector3i, _a: int, _b: int) -> void: _touched[Vector2i(p.x >> 5, p.z >> 5)] = true)

func place() -> void:
	var s := game.safe
	if game.touch.on: SZ = Vector2(126, 94); position = Vector2(s.position.x + 10, s.position.y + 18 + game.hud.quest_h)
	else: SZ = Vector2(210, 156); position = Vector2(16, get_parent().get_viewport().get_visible_rect().size.y - SZ.y - 16)
	size = SZ; custom_minimum_size = SZ

func _process(dt: float) -> void:
	place()
	visible = game.active and game.intro == 0 and not game.phone.visible
	_t -= dt
	if _t <= 0:
		_t = 2.0
		for k: Vector2i in _touched: if not k in _todo: _todo.append(k)
		_touched.clear()
		for k: Vector2i in tex.keys(): if not game.world.plots.has(k): tex.erase(k)
	if not _todo.is_empty(): _bake(_todo.pop_front())
	if visible and game.ui_tick: queue_redraw()

func _bake(k: Vector2i) -> void:
	var p: Plot = game.world.plots.get(k)
	if not p: return
	var d := PackedByteArray(); d.resize(32 * 32 * 3); var t := DB.tex; var lc := DB.layer_color
	for x in 32:
		for z in 32:
			var c := x * 32 + z; var y := p.ht[c]; var id := p.blocks[c * 96 + y]
			var col := lc[t[id * 6 + 2]] if id else Color.BLACK
			col = col * (.62 if y <= 41 else .85 + minf(y - 41, 24) * .012)
			if id in [8, 9, 10]: col = Color("5a6472") if id == 8 else Color("c9d3d8")
			var i := (z * 32 + x) * 3; d[i] = int(clampf(col.r, 0, 1) * 255); d[i + 1] = int(clampf(col.g, 0, 1) * 255); d[i + 2] = int(clampf(col.b, 0, 1) * 255)
	tex[k] = ImageTexture.create_from_image(Image.create_from_data(32, 32, false, Image.FORMAT_RGB8, d))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SZ), Color("1b2531"))
	var pp := game.player.pos(); var c := SZ * Vector2(.5, .62); var yaw := game.player.yaw
	var tf := Transform2D(yaw, c).scaled_local(Vector2(Z, Z)).translated_local(Vector2(-pp.x, -pp.z))
	draw_set_transform_matrix(tf)
	for k: Vector2i in tex:
		if absf(k.x * 32 + 16 - pp.x) > 100 or absf(k.y * 32 + 16 - pp.z) > 100: continue
		draw_texture_rect(tex[k], Rect2(k.x * 32, k.y * 32, 32.05, 32.05), false)
	var pol := game.police
	if pol.stars > 0 and not pol.seen: draw_circle(Vector2(pol.last.x, pol.last.z), 10 + pol.unseen * 1.6, Color(.25, .5, 1, .28))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for v: Vehicle in game.traffic.cars():
		if v.cop and v.ai: _dot(tf, v.body.pos, 5, Color("ff4030") if fmod(Time.get_ticks_msec() * .004, 2) < 1 else Color("3f8bff"))
		elif v.rec.get("mine", false) and v != game.player.riding: _dot(tf, v.body.pos, 4, UI.PAPER)
	for p: Person in game.people.all():
		if p.job == "cop": _dot(tf, p.body.pos, 3.5, Color("3f8bff"))
		elif p.calling > 0: _dot(tf, p.body.pos, 5, Color("ff4030"))
		elif not p.favour.is_empty(): _dot(tf, p.body.pos, 3.5, UI.YELLOW)
	_edge(tf, Jobs.MANNI, Color("e8632c"), false); _edge(tf, Vector3(17, 0, 16), Color("49b56d"), false)
	if game.quests.mark != Vector3.INF: _edge(tf, game.quests.mark, UI.YELLOW, true)
	if game.jobs.mark != Vector3.INF: _edge(tf, game.jobs.mark, Color("4fb8ff"), true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6.5, 7), c + Vector2(0, 3.5), c + Vector2(-6.5, 7)]), UI.PAPER)
	draw_rect(Rect2(Vector2.ZERO, SZ), Color("3f8bff") if pol.stars > 0 and fmod(Time.get_ticks_msec() * .003, 2) < 1 else UI.INK, false, 5)

func _dot(tf: Transform2D, p: Vector3, r: float, col: Color) -> void:
	var q := tf * Vector2(p.x, p.z); draw_circle(q, r + 1.5, UI.INK); draw_circle(q, r, col)
func _edge(tf: Transform2D, p: Vector3, col: Color, always: bool) -> void:
	var q := tf * Vector2(p.x, p.z); var r := Rect2(Vector2.ZERO, SZ).grow(-11)
	if not r.has_point(q) and not always: return
	q = q.clamp(r.position, r.end); draw_circle(q, 7.5, UI.INK); draw_circle(q, 5.5, col)
