class_name Power
extends Node
## Stromnetz: Quellen speisen über Kabel, Stahl und Schalter alle Verbraucher.
const GEN := 45; const SOLAR := 46; const KABEL := 47; const LAMP := 48; const LAMP_ON := 49
const SW := 50; const SW_ON := 51; const TOR := 52; const TOR_AUF := 53; const SENSOR := 54; const STAHL := 17
const TRACK: Array[int] = [45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 17]
const CAP := {GEN: 12, SOLAR: 4}
var world: World
var sky: SkyCycle
var parts: Dictionary = {}        # pos -> id
var fuel: Dictionary = {}         # Generator -> Sekunden
var sensed: Dictionary = {}       # Melder -> bool
var watch: Array = []             # Positionen, die Melder auslösen
var dirty := true
var overload := false
var _t := 0.0
var _day := true

static func conducts(id: int) -> bool: return id in TRACK

func _ready() -> void:
	Bus.block_changed.connect(_on_block)

func _on_block(p: Vector3i, _old: int, id: int) -> void:
	if id in TRACK: parts[p] = id; dirty = true
	elif parts.has(p): parts.erase(p); fuel.erase(p); sensed.erase(p); dirty = true

func rebuild() -> void:
	parts.clear()
	for k: Vector2i in world.edits:
		for i: int in world.edits[k]:
			var id: int = world.edits[k][i]
			if id in TRACK: parts[Vector3i(k.x * 32 + (i / 3072), i % 96, k.y * 32 + ((i / 96) & 31))] = id
	dirty = true

func running(p: Vector3i) -> bool:
	if parts.get(p) == GEN: return fuel.get(p, 0.0) > 0
	return sky.t < .68 and world.top_y(p.x, p.z) <= p.y

func _process(dt: float) -> void:
	_t += dt
	if _t < .25: return
	for p: Vector3i in fuel:
		if fuel[p] > 0:
			fuel[p] = maxf(0, fuel[p] - _t)
			if fuel[p] == 0:
				dirty = true; Bus.toast.emit("Generator ist leer. Er braucht Benzin", "benzin")
	_t = 0
	var d := sky.t < .68
	if d != _day: _day = d; dirty = true
	for p: Vector3i in parts:
		if parts[p] == SENSOR:
			var s := false
			for q: Vector3 in watch:
				if q.distance_squared_to(Vector3(p) + Vector3.ONE * .5) < 36: s = true
			if sensed.get(p, false) != s: sensed[p] = s; dirty = true
	if dirty: solve()

func solve() -> void:
	dirty = false
	var on: Dictionary = {}
	var seen: Dictionary = {}
	var over := false
	for src: Vector3i in parts.keys():
		if not (parts.get(src) in [GEN, SOLAR]) or seen.has(src): continue
		var q: Array[Vector3i] = [src]; seen[src] = true
		var cap := 0; var users: Array[Vector3i] = []; var h := 0
		while h < q.size():
			var v := q[h]; h += 1
			var id: int = parts[v]
			if CAP.has(id) and running(v): cap += CAP[id]
			if id in [LAMP, LAMP_ON, TOR, TOR_AUF]: users.append(v)
			if id == SW or (id == SENSOR and not sensed.get(v, false)): continue
			for d: Vector3i in DB.DIRS:
				var n := v + d
				if parts.has(n) and not seen.has(n): seen[n] = true; q.append(n)
		if users.size() > cap and cap > 0: over = true
		elif cap > 0:
			for u in users: on[u] = true
	for p: Vector3i in parts.keys():
		var id: int = parts.get(p, 0)
		var want := id
		if id == LAMP and on.has(p): want = LAMP_ON
		elif id == LAMP_ON and not on.has(p): want = LAMP
		elif id == TOR and on.has(p): want = TOR_AUF
		elif id == TOR_AUF and not on.has(p): want = TOR
		if want != id:
			world.set_block(p, want)
			Sfx.at("klick", Vector3(p), .7)
			if want == LAMP_ON: Bus.quest_event.emit("licht", 1)
	dirty = false
	if over and not overload: Bus.toast.emit("Sicherung raus! Zu viele Geräte an einem Netz", "generator")
	overload = over
	Bus.power_changed.emit()

func toggle(p: Vector3i) -> void:
	if parts.get(p) == SW: world.set_block(p, SW_ON)
	elif parts.get(p) == SW_ON: world.set_block(p, SW)
	Sfx.at("klick", Vector3(p), 1)

func add_fuel(p: Vector3i, s: float) -> void:
	fuel[p] = fuel.get(p, 0.0) + s; dirty = true
