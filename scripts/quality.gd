class_name Quality
extends Node
## Hält das Spiel flüssig: misst die Bilder je Sekunde und wählt danach Auflösung, Sichtweite, Schatten und wie viel los ist.
const LV: Array[Dictionary] = [
	{"mp": 9.0, "r": 6, "shadow": true, "msaa": 1, "folk": 1.0}, {"mp": 1.6, "r": 5, "shadow": true, "msaa": 1, "folk": 1.0},
	{"mp": 1.3, "r": 5, "shadow": false, "msaa": 1, "folk": 1.0}, {"mp": .95, "r": 4, "shadow": false, "msaa": 1, "folk": .8},
	{"mp": .7, "r": 3, "shadow": false, "msaa": 1, "folk": .65}, {"mp": .5, "r": 3, "shadow": false, "msaa": 0, "folk": .5}, {"mp": .36, "r": 3, "shadow": false, "msaa": 0, "folk": .4}]
const MODES := {"auto": "automatisch", "hoch": "hoch", "mittel": "mittel", "niedrig": "niedrig"}
var game: Main
var mode := "auto"
var level := 0
var folk := 1.0
var fps := 60.0
var show := false
var label := Label.new()
var _t := 0.0
var _d := PackedFloat32Array()
var _last := 0
var _good := 0.0
var _bad: Dictionary = {}        # Stufe -> Zeitpunkt, an dem sie zu langsam war
var _from := -1                  # Stufe, bei der das Absenken begann
var _from_fps := 0.0
var _target := 47.0
var _wait := 4.0
var _show_t := 0.0
var _peak := 0.0
# Messwerte: Zeit in Skripten und beim Zeichnen, Mittel seit der letzten Anzeige
var _a0 := 0
var _script := 0
var _draw := 0
var _d0 := 0
var _n := 0
class End extends Node:
	var q: Quality
	func _process(_d: float) -> void: q._script += Time.get_ticks_usec() - q._a0

func _ready() -> void:
	process_priority = -100; process_mode = Node.PROCESS_MODE_ALWAYS
	var e := End.new(); e.q = self; e.process_priority = 100; add_child(e)
	RenderingServer.frame_pre_draw.connect(func() -> void: _d0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw += Time.get_ticks_usec() - _d0; _n += 1)

func top() -> int: return 2 if game.touch.on else 0
func start() -> void: set_mode(mode)

func set_mode(m: String) -> void:
	mode = m; _bad.clear(); _from = -1; _target = 47; _wait = 4
	use({"auto": 3 if game.touch.on else 0, "hoch": 2 if game.touch.on else 0, "mittel": 4 if game.touch.on else 2, "niedrig": 5}[m])

func next_mode() -> String:
	var k := MODES.keys(); set_mode(k[(k.find(mode) + 1) % k.size()]); return MODES[mode]

func use(i: int) -> void:
	level = clampi(i, 0, LV.size() - 1); var l := LV[level]; var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if l.msaa else Viewport.MSAA_DISABLED
	folk = l.folk; resize(); game.world.fein(level < 4)
	if game.sky.shadows != l.shadow: game.sky.shadows = l.shadow; game.sky.apply()
	if game.world.radius != l.r: game.world.radius = l.r; game.world.center = Vector2i(99999, 0)
	_d.clear(); _t = 0; _wait = maxf(_wait, 2.0)

## Die 3D-Auflösung richtet sich nach Bildpunkten, Schrift und Knöpfe bleiben scharf
func resize() -> void:
	var s := get_window().size
	get_viewport().scaling_3d_scale = clampf(sqrt(LV[level].mp * 1e6 / maxf(1, s.x * s.y)), .25, 1.0)

func _process(dt: float) -> void:
	var now := Time.get_ticks_usec(); _a0 = now; var ms := (now - _last) / 1000.0; _last = now
	fps = lerpf(fps, 1000.0 / maxf(ms, 1), .05)
	_show_t -= dt
	if show and _show_t < 0:
		_show_t = .5; var ri := RenderingServer
		label.text = "%d Bilder/s  Skripte %.1f ms  Zeichnen %.1f ms  Stufe %d  %d %%  %d Aufrufe  offen %d" % [roundi(fps), _script / 1000.0 / maxi(1, _n), _draw / 1000.0 / maxi(1, _n), level, int(get_viewport().scaling_3d_scale * 100), ri.get_rendering_info(ri.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), game.world.pending()]
	_peak = maxf(_peak, ms)
	if show and _show_t == .5:
		if OS.has_feature("web"): JavaScriptBridge.eval("window.lhWerte=%s" % JSON.stringify([snappedf(fps, .1), snappedf(_script / 1000.0 / maxi(1, _n), .1), snappedf(_draw / 1000.0 / maxi(1, _n), .1), snappedf(_peak, .1), level, get_viewport().scaling_3d_scale, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), game.world.pending(), game.active]))
		_peak = 0; _script = 0; _draw = 0; _n = 0
	label.visible = show
	if mode != "auto" or not game.playing() or ms > 1000 or "--test" in OS.get_cmdline_user_args(): return
	if _wait > 0: _wait -= dt; return
	# Während die Welt noch lädt, sagt die Messung wenig
	if game.world.pending() > 80: return
	_d.append(ms); _t += ms / 1000.0
	if _t >= 2.5: _judge()

func _judge() -> void:
	var f := _d.size() / _t; _d.sort(); var p90 := _d[int(_d.size() * .9)]; var p10 := _d[int(_d.size() * .1)]
	_d.clear(); _t = 0
	if f < _target:
		_good = 0; _bad[level] = Time.get_ticks_msec()
		if _from < 0: _from = level; _from_fps = f
		# Zwei Stufen ohne Gewinn: Das Gerät deckelt die Bildrate selbst, etwa im Stromsparmodus
		elif level >= _from + 2 and f < _from_fps * 1.1 and p90 - p10 < 5 and f > 27:
			_target = 26; var b := _from; _from = -1; _bad.clear(); use(b); return
		if level < LV.size() - 1: use(level + 1)
	else:
		if _from >= 0 and f > _from_fps * 1.1: _from = -1
		_good += 2.5 if f > _target + 9 and p90 < 1000.0 / _target else -_good
		if _good >= 15 and level > top() and Time.get_ticks_msec() - int(_bad.get(level - 1, -999999)) > 120000: _good = 0; use(level - 1)
