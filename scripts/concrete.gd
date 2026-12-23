class_name Concrete
extends Node
## Beton gießen: füllt den Hohlraum einer Schalung von unten nach oben und trocknet dann aus.
const FRESH := 13
const BETON := 12
const MAX_CELLS := 420
const DRY := 14.0
var world: World
var pour: Array[Vector3i] = []      # wird gerade eingegossen
var wet: Dictionary = {}            # pos -> Restzeit
var batch := 0
var _t := 0.0

## Liefert die nächsten n Zellen von unten nach oben, oder [], wenn der Beton wegläuft.
## Beton fließt seitlich und nach unten, nie über die Höhe der Eingussstelle.
func plan(start_cell: Vector3i, n: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if not _free(start_cell): return out
	var q: Array[Vector3i] = [start_cell]; var seen := {start_cell: true}; var h := 0
	while h < q.size():
		var v := q[h]; h += 1
		for d: Vector3i in [Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var m := v + d
			if m.y > 0 and not seen.has(m) and _free(m): seen[m] = true; q.append(m)
		if q.size() > MAX_CELLS: return out
	q.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		if a.y != b.y: return a.y < b.y
		return (a - start_cell).length_squared() < (b - start_cell).length_squared())
	out.assign(q.slice(0, n))
	return out

func _free(v: Vector3i) -> bool:
	var id := world.gv(v)
	return (id == 0 or (DB.solid[id] == 0 and DB.kind[id] == DB.K_CROSS)) and not v in pour

func start(cells: Array[Vector3i]) -> void:
	pour.append_array(cells); batch += cells.size(); Bus.quest_event.emit("gegossen", cells.size())

func _process(dt: float) -> void:
	_t += dt
	if _t > .07 and not pour.is_empty():
		_t = 0
		var v: Vector3i = pour.pop_front()
		world.set_block(v, FRESH); wet[v] = DRY + randf() * 2
		Sfx.at("platsch", Vector3(v), .5)
	for v: Vector3i in wet.keys():
		wet[v] -= dt
		if wet[v] <= 0:
			wet.erase(v)
			if world.gv(v) == FRESH: world.set_block(v, BETON)
			if wet.is_empty() and pour.is_empty():
				Bus.toast.emit("Beton ist trocken. Schalung kann ab", "beton")
				Bus.quest_event.emit("beton", batch); batch = 0

## Beim Laden noch feuchten Beton wieder zum Trocknen anmelden
func game_ready() -> void:
	for k: Vector2i in world.edits:
		for i: int in world.edits[k]:
			if world.edits[k][i] == FRESH: wet[Vector3i(k.x * 32 + i / 3072, i % 96, k.y * 32 + ((i / 96) & 31))] = 5.0
