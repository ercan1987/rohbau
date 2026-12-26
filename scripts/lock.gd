class_name Lock
extends Control
## Schloss knacken: dreimal im grünen Bereich zuschlagen
var game: Main
var car: Vehicle = null
var pin := 0
var _p := 0.0
var _z := .5
var _w := .2
var _shake := 0.0
var _wait := 0.0

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false

func start(v: Vehicle) -> void: car = v; pin = 0; _p = 0; _wait = .25; visible = true; _next(); Sfx.play("knack")
func _next() -> void: _z = randf_range(.2, .8); _w = .2 - pin * .04
func stop() -> void: visible = false; car = null; game.player._place_cool = .4

func _process(dt: float) -> void:
	if not visible or game.paused: return
	if not is_instance_valid(car) or car.body.pos.distance_to(game.player.pos()) > 5: stop(); return
	_p += dt * (.75 + pin * .22); _shake = maxf(0, _shake - dt * 4); _wait -= dt; queue_redraw()
	if Input.is_action_just_pressed("leave") or Input.is_action_just_pressed("back"): stop(); return
	if _wait <= 0 and (Input.is_action_just_pressed("use") or Input.is_action_just_pressed("dig") or Input.is_action_just_pressed("jump")): tap()

func needle() -> float: return pingpong(_p, 1.0)
func tap() -> void:
	if absf(needle() - _z) <= _w * .5 + .015:
		pin += 1; Sfx.play("knack", 1, 1 + pin * .15)
		if pin == 3: var v := car; stop(); game.traffic.knacken(v)
		else: _next()
	else:
		_shake = 1; Sfx.play("alarm")
		if randf() < .45: game.player.inv.take(DB.id("dietrich"), 1); Bus.toast.emit("Dietrich abgebrochen", "dietrich")
		game.police.crime("Autodiebstahl", 1, 18)
		if game.player.inv.count(DB.id("dietrich")) == 0: stop()
		else: _next()

func _input(e: InputEvent) -> void:
	if not visible or not e is InputEventScreenTouch or not e.pressed or game.paused: return
	if e.position.distance_to(_mid() + Vector2(208, -52)) < 34: stop()
	elif _wait <= 0: tap()
	get_viewport().set_input_as_handled()

func _mid() -> Vector2: return size * Vector2(.5, .58)
func _draw() -> void:
	var c := _mid() + Vector2(sin(_shake * 40) * 8 * _shake, 0); var w := 380.0
	draw_style_box(UI.sb(Color(UI.INK, .92), 12), Rect2(c.x - 220, c.y - 62, 440, 124))
	draw_string(UI.bold, c + Vector2(-190, -28), "Schloss knacken", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.PAPER)
	for i in 3: draw_circle(c + Vector2(110 + i * 24, -36), 8, Color("49b56d") if i < pin else Color(1, 1, 1, .2))
	draw_style_box(UI.sb(Color("33404e"), 6), Rect2(c.x - w / 2, c.y - 8, w, 24))
	draw_style_box(UI.sb(Color("49b56d"), 5), Rect2(c.x - w / 2 + (_z - _w / 2) * w, c.y - 8, _w * w, 24))
	draw_rect(Rect2(c.x - w / 2 + needle() * w - 2.5, c.y - 14, 5, 36), UI.YELLOW)
	draw_string(UI.body, c + Vector2(-190, 46), UI.t("Klick im grünen Bereich, X bricht ab"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GREY)
	if game.touch.on:
		var x := c + Vector2(208, -52); draw_circle(x, 17, UI.ORANGE)
		for k: float in [-1, 1]: draw_line(x + Vector2(-6, -6 * k), x + Vector2(6, 6 * k), UI.PAPER, 4)
