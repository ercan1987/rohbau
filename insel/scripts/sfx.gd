extends Node
## Klänge und Musik
var on := true
var pool: Array[AudioStreamPlayer] = []
var music := AudioStreamPlayer.new()
var loops: Dictionary = {}
var _i := 0
var _song := ""
var _c: Dictionary = {}
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	add_child(music); music.volume_db = -11
func get_s(n: String) -> AudioStream:
	if not _c.has(n): _c[n] = load("res://assets/sfx/%s.%s" % [n, "ogg" if ResourceLoader.exists("res://assets/sfx/%s.ogg" % n) else "wav"])
	return _c[n]
func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not on: return
	_i = (_i + 1) % pool.size(); var p := pool[_i]; p.stream = get_s(n); p.volume_db = db - 4; p.pitch_scale = pitch * randf_range(.96, 1.04); p.play()
func song(n: String) -> void:
	if n == _song: return
	_song = n
	if n == "": music.stop(); return
	var s := get_s(n) as AudioStreamOggVorbis; s.loop = true; music.stream = s; music.stream_paused = not on; music.play()
func loop(n: String, go: bool, db := -14.0) -> void:
	if go and not loops.has(n): var p := AudioStreamPlayer.new(); var s := get_s(n) as AudioStreamOggVorbis; s.loop = true; p.stream = s; p.volume_db = db; add_child(p); p.play(); loops[n] = p
	if loops.has(n): (loops[n] as AudioStreamPlayer).stream_paused = not go or not on
func toggle() -> void:
	on = not on; music.stream_paused = not on
	for n: String in loops: if not on: loops[n].stream_paused = true
	if on and _song != "" and not music.playing: music.play()
