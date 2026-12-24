extends "res://tests/bruch.gd"
## Ohne Schummeln: Ist ein Bruch zu schaffen? Einmal laut, einmal leise
func warte_frei(p: Vector3, r: float, s := 40.0) -> void:
	var e := g.clock + s
	while g.clock < e and g.state == "spiel":
		if g.guards.all(func(x: Guard) -> bool: return x.position.distance_to(p) > r): return
		await get_tree().process_frame
func ab() -> void:
	for j in 3:
		if g.state != "spiel": return
		await hin(Vector3(9.5, 0, 20.2), 20); await wait(1.8)
		if g.trunk > 0: await tu("auto"); break
	while g.state == "flucht": await get_tree().process_frame
func bilanz(n: String) -> void: print("%s: %s  Beute %d  Alarm %s  Zeit %d s  Wellen %d" % [n, "geschafft" if g.flags.get("sieg", false) else "erwischt" if g.state == "ende" else "offen", g.trunk, g.alarm, g.clock, g.waves])
func _ready() -> void:
	get_window().size = Vector2i(320, 180); await wait(.1)
	for runde in 2:
		await neu(); g.start(); await hin(Vector3(27, 0, 27.5)); await warte_frei(Vector3(31, 0, 9), 13); await hin(Vector3(31.5, 0, 13)); g.job = {"id": "setzen", "tool": "dyn", "stand": Vector3(30.6, 0, 9), "far": 3.0, "time": 0.0}; g._walk_to(Vector3(30.8, 0, 10)); await wait(1.5); await hin(Vector3(32, 0, 5)); await wait(1.6)
		for l in g.loot: if not l.has("mine") and g.bag.size() < 3 + runde * 2: await hin(l.at, 5)
		g._finish({"id": "setzen", "tool": "wand", "stand": Vector3(31.8, 0, 13)}); await hin(Vector3(31.5, 0, 4)); await hin(Vector3(12.5, 0, 4)); await ab(); bilanz("Laut %d" % (runde + 1))
	for runde in 2:
		await neu(); g.start(); await hin(Vector3(12.5, 0, 12)); await hin(Vector3(20.5, 0, 4)); await warte_frei(Vector3(21.3, 0, 8), 6.5); await tu("tuer"); await warte_frei(Vector3(21.3, 0, 8), 6.5); await tu("schalter"); await warte_frei(Vector3(21.3, 0, 8), 6.5); await tu("tresor")
		for l in g.loot: if not l.has("mine") and g.bag.size() < 6 and l.at.x < 27.5: await hin(l.at, 5)
		await warte_frei(Vector3(21.3, 0, 8), 6.5); await hin(Vector3(21.2, 0, 4)); await hin(Vector3(12.5, 0, 6)); await warte_frei(Vector3(12, 0, 20), 9); await ab(); bilanz("Leise %d" % (runde + 1))
	get_tree().quit()
