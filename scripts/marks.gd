class_name Marks
extends Control
## Fadenkreuz und Wegweiser. Läuft in jedem Bild mit, der Rest der Anzeige am Handy seltener
var game: Main
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func _process(_d: float) -> void: queue_redraw()

## Wegweiser: Pfeil über dem Ziel, am Bildrand wenn es außerhalb liegt
func _draw() -> void:
	if not game.active or not game.playing(): return
	var sz := size; var c := sz * .5
	for r: Rect2 in [Rect2(c.x - 9, c.y - 1, 18, 2), Rect2(c.x - 1, c.y - 9, 2, 18)]: draw_rect(r.grow(1), Color(0, 0, 0, .35)); draw_rect(r, Color(1, 1, 1, .92))
	_mark_at(sz, game.quests.mark, UI.YELLOW); _mark_at(sz, game.jobs.mark, Color("4fb8ff"))

func _mark_at(sz: Vector2, m: Vector3, col: Color) -> void:
	if m == Vector3.INF or not game.playing(): return
	var cam := game.player.cam; var d := game.player.pos().distance_to(m); var behind := cam.is_position_behind(m)
	var p := cam.unproject_position(m); var c := sz * .5
	if behind: p = c - (p - c); if p.distance_to(c) < 1: p = c + Vector2(0, 1)
	var r := Rect2(70, 110, sz.x - 140, sz.y - 270)
	if game.touch.on: r = Rect2(game.safe.position.x + 170, 100, game.safe.size.x - 400, sz.y - 235)
	var out := behind or not r.has_point(p)
	if out:
		var v := (p - c).normalized()
		if behind and absf(v.x) < .3: v = Vector2(signf(v.x + .001), .2).normalized()
		var k := minf((r.size.x * .5) / maxf(absf(v.x), .001), (r.size.y * .5) / maxf(absf(v.y), .001)); p = r.get_center() + v * k
		var n := v.orthogonal(); draw_colored_polygon(PackedVector2Array([p + v * 34, p + v * 20 + n * 11, p + v * 20 - n * 11]), col)
	elif d < 2.6: return
	var b := 0.0 if out else sin(Time.get_ticks_msec() * .005) * 4; p.y += b
	draw_circle(p, 18, Color(UI.INK, .85)); draw_arc(p, 18, 0, TAU, 28, col, 3, true)
	if not out: draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -5), p + Vector2(8, -5), p + Vector2(0, 8)]), col)
	else: draw_circle(p, 5, col)
	for o: float in [2, 0]: draw_string(UI.bold, p + Vector2(-50, 38 + o), "%d m" % int(d), HORIZONTAL_ALIGNMENT_CENTER, 100, 18, Color(0, 0, 0, .55) if o else UI.PAPER)
