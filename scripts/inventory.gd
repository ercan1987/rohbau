class_name Inventory
extends RefCounted
## 9 Schnellplätze + 27 Fächer. Ein Fach ist [id, anzahl], leer ist [0, 0].
const N := 36
var slots: Array = []
var known: Dictionary = {}

func _init() -> void:
	for i in N: slots.append([0, 0])

func add(id: int, n := 1) -> int:
	if id <= 0 or n <= 0: return 0
	var mx: int = int(DB.items[id].get("stack", 99))
	for s: Array in slots:
		if n > 0 and s[0] == id and s[1] < mx:
			var k := mini(n, mx - s[1]); s[1] += k; n -= k
	for s: Array in slots:
		if n > 0 and s[0] == 0:
			var k := mini(n, mx); s[0] = id; s[1] = k; n -= k
	Bus.inventory_changed.emit()
	return n

func addk(key: String, n := 1) -> int: return add(DB.id(key), n)

func count(id: int) -> int:
	var c := 0
	for s: Array in slots:
		if s[0] == id: c += s[1]
	return c

func take(id: int, n := 1) -> bool:
	if count(id) < n: return false
	for i in range(N - 1, -1, -1):
		var s: Array = slots[i]
		if s[0] == id and n > 0:
			var k := mini(n, s[1]); s[1] -= k; n -= k
			if s[1] == 0: s[0] = 0
	Bus.inventory_changed.emit()
	return true

func take_slot(i: int, n := 1) -> void:
	slots[i][1] -= n
	if slots[i][1] <= 0: slots[i][0] = 0; slots[i][1] = 0
	Bus.inventory_changed.emit()

func can_craft(r: Dictionary, bench: bool) -> bool:
	if r.bench and not bench or not is_known(r): return false
	for k: String in r.inp:
		if count(DB.id(k)) < int(r.inp[k]): return false
	return true

func is_known(r: Dictionary) -> bool: return r.unlock == "" or known.has(r.unlock)

func craft(r: Dictionary) -> void:
	for k: String in r.inp: take(DB.id(k), int(r.inp[k]))
	addk(r.out, int(r.n))
	Bus.quest_event.emit("bau_" + str(r.out), int(r.n))
