extends Node
## Spielt die erzeugten Klänge aus assets/sfx
var on := true
var _cache: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)

func _stream(n: String) -> AudioStream:
	if not _cache.has(n):
		var f := "res://assets/sfx/%s.wav" % n
		_cache[n] = load(f) if ResourceLoader.exists(f) else null
	return _cache[n]

func play(n: String, vol := 1.0, pan_pitch := 1.0) -> void:
	if not on: return
	var s := _stream(n)
	if not s or vol < .02: return
	var p := _pool[_i]; _i = (_i + 1) % _pool.size()
	p.stream = s; p.volume_db = linear_to_db(vol); p.pitch_scale = pan_pitch * randf_range(.94, 1.06); p.play()

func at(n: String, pos: Vector3, vol := 1.0, pitch := 1.0) -> void:
	var c := get_viewport().get_camera_3d()
	var d := c.global_position.distance_to(pos) if c else 0.0
	play(n, vol * clampf(1.0 - d / 34.0, 0, 1), pitch)

# ---------- Radio ----------
const STATIONS: Array[Array] = [["", "Radio aus"], ["radio_neon", "Neonwelle 104"], ["radio_beton", "Beton FM"], ["radio_feierabend", "Feierabend-Insel"]]
var station := 1
var _radio := AudioStreamPlayer.new()
var _in_car := false

func radio(in_car: bool) -> void:
	if in_car == _in_car and _radio.get_parent(): return
	_in_car = in_car; _tune()

func next_station() -> String: station = (station + 1) % STATIONS.size(); _tune(); return STATIONS[station][1]

func _tune() -> void:
	if not _radio.get_parent(): add_child(_radio); _radio.volume_db = -13
	if not _in_car or station == 0 or not on: _radio.stop(); return
	var f := "res://assets/sfx/%s.ogg" % STATIONS[station][0]
	if not ResourceLoader.exists(f): return
	_radio.stream = load(f); _radio.play(randf() * 12.0)
