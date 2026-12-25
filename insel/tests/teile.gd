extends Node
## Wer verursacht wie viele Zeichenaufrufe? Blendet Gruppen einzeln aus.  tests/lauf.sh teile --touch 390x700
var g: Spiel
func warte(n: int) -> void: for i in n: await get_tree().process_frame
func rufe() -> int: await warte(5); return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): var t := x.split("x"); if t.size() == 2 and t[0].is_valid_int(): get_window().size = Vector2i(int(t[0]), int(t[1]))
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await warte(6); g.los(); g.au.nachbarn(); g.auftrag = 13; g.formen_frei = 8; g.lager = {5: 100, 6: 100, 7: 100, 8: 100}; await warte(30)
	for ort: Array in [["Start", Vector3(7, 0, 11.8), .28], ["Berg", Vector3(-3, 0, -1), .9], ["Pilzinsel", Vector3(30, 0, 36), 0.4]]:
		g.sp.position = Vector3(ort[1].x, g.w.boden(ort[1].x, ort[1].z) + .1, ort[1].z); g.sp.dreh = ort[2]; g.sp.neig = -.05; await warte(20); var alles: int = await rufe(); var o := "Info %s gesamt %d:" % [ort[0], alles]
		for e: Array in [["Anzeige", [g.hud]], ["Leute", g.leute], ["Boden", [g.w]], ["Tiere", g.de.schafe.map(func(s: Dictionary) -> Node: return s.n) + g.de.voegel.map(func(s: Dictionary) -> Node: return s.n)], ["Deko", [g.de]], ["Mischer", [g.de.mischer]], ["Pistole", [g.sp.geraet]]]:
			for n in e[1]: n.visible = false
			var r: int = await rufe(); for n in e[1]: n.visible = true
			o += " %s %d" % [e[0], alles - r]
		print(o)
	get_tree().quit()
