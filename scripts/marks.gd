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
	var pl := game.player; var g := pl.waffe()
	if g.size() and (pl.riding == null or pl.held_key() in ["pistole", "mp"]):
		# Vier Striche, die mit der Streuung auseinandergehen
		var w := 5.0 + float(g.spread) * 260 * (1.0 - pl.ziel * .6) + pl._kick * 9; var col := Color("ff5a4a") if _feind() else Color(1, 1, 1, .95)
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(c + d * (w - 1), c + d * (w + 9), Color(0, 0, 0, .4), 4); draw_line(c + d * w, c + d * (w + 8), col, 2)
		draw_circle(c, 1.5, col)
		if pl.laedt > 0: draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * (1.0 - pl.laedt / float(g.reload)), 32, UI.YELLOW, 4, true)
		if pl.held_key() == "scharfschuetze" and pl.ziel > .8: draw_arc(c, sz.y * .42, 0, TAU, 80, Color(0, 0, 0, .8), 6, true)
	elif pl.riding == null:
		for r: Rect2 in [Rect2(c.x - 9, c.y - 1, 18, 2), Rect2(c.x - 1, c.y - 9, 2, 18)]: draw_rect(r.grow(1), Color(0, 0, 0, .35)); draw_rect(r, Color(1, 1, 1, .92))
	var hm := game.hud.hit_t
	if hm > 0: for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * 6, c + d * 13, Color(Color("ff4a3a") if game.hud.hit_kill else UI.PAPER, minf(1, hm * 6)), 3)
	# Woher der Treffer kam
	for e: Array in game.hud.richtung:
		var v: Vector3 = e[0] - pl.pos(); var a := pl.yaw - atan2(-v.x, -v.z); draw_arc(c, 92, a - PI / 2 - .32, a - PI / 2 + .32, 12, Color(1, .2, .12, e[1]), 9, true)
	_mark_at(sz, game.story.mark, UI.YELLOW); _mark_at(sz, game.jobs.mark, Color("4fb8ff")); _mark_at(sz, game.wegpunkt, Color("d06bff"))
	if game.reich.unter_angriff.y > 0: _mark_at(sz, Vector3(game.reich.unter_angriff) + Vector3(.5, 3, .5), Color("ff3020"))
	_leben()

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

var _ft := 0
var _fv := false
func _feind() -> bool:
	_ft -= 1
	if _ft <= 0: _ft = 5; var pl := game.player; var h := game.kampf.strahl(pl.eye(), pl.look(), float(pl.waffe().range), pl); _fv = h.get("node") is Person and h.node.job in ["gang", "cop"]
	return _fv

## Lebensbalken über angeschlagenen Gegnern
func _leben() -> void:
	var cam := game.player.cam
	for m: Person in game.people.all():
		if m.tot >= 0 or m.job in ["gehen", "stehen", "laden", "tanz"] or m.hp >= m.maxhp and not m.boss or m.body.pos.distance_to(game.player.pos()) > 45: continue
		var p := m.position + Vector3(0, 2.05 * m.scale.y, 0); if cam.is_position_behind(p): continue
		var q := cam.unproject_position(p); var w := 60.0 if not m.boss else 130.0; draw_rect(Rect2(q.x - w / 2 - 1, q.y - 1, w + 2, 8), Color(0, 0, 0, .6)); draw_rect(Rect2(q.x - w / 2, q.y, w * clampf(m.hp / m.maxhp, 0, 1), 6), Color("ff4a3a") if m.job != "freund" else Color("49b56d"))
		if m.boss: draw_string(UI.bold, q + Vector2(-100, -8), m.who, HORIZONTAL_ALIGNMENT_CENTER, 200, 19, UI.PAPER)
