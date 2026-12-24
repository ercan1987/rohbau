extends Node
## Misst Rechenzeiten der teuren Teile
var g: Main
func us(f: Callable) -> int: var t := Time.get_ticks_usec(); f.call(); return Time.get_ticks_usec() - t
func stat(n: String, a: Array) -> void: a.sort(); print("%-22s n=%d  Mittel %.2f ms  Median %.2f  Max %.2f" % [n, a.size(), a.reduce(func(x: int, y: int) -> int: return x + y, 0) / 1000.0 / a.size(), a[a.size() / 2] / 1000.0, a[-1] / 1000.0])
func _ready() -> void:
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); g.skip_intro = true
	var w := g.world; w.set_process(false)
	var tb := []; var tl := []; var tj := []; var mi := []; var ms := []; var mb := []; var vs := 0; var worst := 0
	while not w._want_plots.is_empty():
		var k: Vector2i = w._want_plots.pop_back(); var p := Plot.new(); p.key = k
		tb.append(us(func() -> void: w.gen.build(p))); tl.append(us(func() -> void: Lighting.init_plot(p)))
		w.plots[k] = p; w._last_key = Vector2i(99999, 99999)
		tj.append(us(func() -> void: Lighting.join_neighbours(w, p))); Bus.plot_loaded.emit(k)
	while not w._want.is_empty():
		var k: Vector3i = w._want.pop_back(); var h: Array = [null]
		mi.append(us(func() -> void: h[0] = Mesher.new(w, k)))
		var worstcol := 0
		var t := Time.get_ticks_usec()
		while h[0].col < 256: h[0]._column(h[0].col >> 4, h[0].col & 15); h[0].col += 1
		ms.append(Time.get_ticks_usec() - t); w._job = h[0]
		for s in 3: vs += h[0]._v[s].size()
		mb.append(us(func() -> void: w._finish_job()))
	stat("Grundstueck bauen", tb); stat("Licht", tl); stat("Licht Nachbarn", tj); stat("Netz Kopie", mi); stat("Netz rechnen", ms); stat("Netz fertig", mb); print("Ecken gesamt ", vs)
	stat("Figur bauen", range(10).map(func(_i: int) -> int: return us(func() -> void: var p := Person.make(g, Vector3(17, 41, 5), "x", true); g.people.add_child(p); p.queue_free())))
	stat("Auto bauen", range(10).map(func(_i: int) -> int: return us(func() -> void: var v := Vehicle.new(); v.game = g; v.kind = "mischer"; v.body.pos = Vector3(17, 41, 5); g.traffic.add_child(v); v.queue_free())))
	g.begin(); for i in 240: await get_tree().process_frame
	print("Leute ", g.people.all().size(), " Autos ", g.traffic.cars().size())
	var tot := {}
	for r in 60:
		for n: Node in [g, g.player, g.hud, g.minimap, g.quests, g.people, g.traffic, g.police, g.jobs, g.machines, g.power, g.concrete, g.fx, g.sites]:
			if n.has_method("_process"): var k: String = n.get_script().get_global_name(); tot[k] = tot.get(k, 0) + us(func() -> void: n._process(.016))
		for p: Person in g.people.all(): tot["je Tick Figuren"] = tot.get("je Tick Figuren", 0) + us(func() -> void: p._tick(.016))
		for p: Vehicle in g.traffic.cars(): tot["je Tick Autos"] = tot.get("je Tick Autos", 0) + us(func() -> void: p._tick(.016))
		await get_tree().process_frame
		tot["Hud zeichnen"] = 0
	for k: String in tot: print("%-18s %.3f ms je Bild" % [k, tot[k] / 60000.0])
	print("Suche Stamm: ", us(func() -> void: g.world.nearest(DB.id("stamm"), g.player.pos(), 40)), " us, Sand ", us(func() -> void: g.world.nearest(DB.id("sand"), g.player.pos(), 40)))
	print("Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Objekte ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
