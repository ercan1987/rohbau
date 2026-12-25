extends Node
## Prüft auf vielen Bildschirmgrößen, ob sich Knöpfe überdecken. tests/lauf.sh knoepfe [--touch] 390x700 360x640 ...
var g: Spiel
func warte(n: int) -> void: for i in n: await get_tree().process_frame
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); g = load("res://scenes/main.tscn").instantiate(); add_child(g); await warte(8); g.los(); await warte(20); var fehler := 0
	g.formen_frei = 7; g.w.rueck.append({}); for m in 14: g.lager[m] = 200
	for x in a:
		var t := x.split("x"); if t.size() != 2 or not t[0].is_valid_int(): continue
		get_window().size = Vector2i(int(t[0]), int(t[1]))
		for fall in ["spruehen", "moebel", "mischer"]:
			g.form = 4 if fall == "moebel" else 0; g.sp.position = g.de.mischer.position + (Vector3(2.8, 0, 2.2) if fall == "mischer" else Vector3(9, 1, 4)); await warte(40)
			g.hud.sage("Was für eine Aussicht! Da oben winkt ja jemand!"); await warte(12); var k: Dictionary = g.hud._kn; var l := k.keys(); var schlecht := []
			for i in l.size():
				for j in range(i + 1, l.size()):
					var p: Rect2 = k[l[i]]; var q: Rect2 = k[l[j]]; var s := p.intersection(q).get_area() / minf(p.get_area(), q.get_area())
					if s > .3: schlecht.append("%s/%s %.0f%%" % [l[i], l[j], s * 100])
				if not Rect2(Vector2.ZERO, g.hud.size).grow(4).encloses(k[l[i]].grow(-6)): schlecht.append("%s ragt raus" % l[i])
			if schlecht.size(): fehler += 1
			print(("FEHLER " if schlecht.size() else "OK "), x, " ", fall, " ", l.size(), " Knöpfe ", schlecht)
			if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/in_k_%s_%s.png" % [x, fall])
	print("Fehler: ", fehler); get_tree().quit()
