extends Node
## Sucht Ruckler: längste Bilder beim Sprühen, Saugen, Bauen, Fahren.  tests/lauf.sh ruckler schnell
var g: Spiel
var L: Array[float] = []
var _t := 0
func _process(_d: float) -> void: var n := Time.get_ticks_usec(); L.append((n - _t) / 1000.0); _t = n
func warte(s: float) -> void: var z := g.t + s; while g.t < z: await get_tree().process_frame
func mess(n: String) -> void:
	L.sort(); var m := 0.0; for x in L: m += x
	print("Info %-22s Mittel %.2f  95%% %.2f  längstes %.2f ms (%d Bilder)" % [n, m / L.size(), L[int(L.size() * .95)], L[-1], L.size()]); L.clear()
func _ready() -> void:
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); for i in 4: await get_tree().process_frame
	g.los(); g.au.nachbarn(); g.auftrag = 13; g.formen_frei = 9; for x in g.leute: x.hat_haus = true
	for m in range(5, 16): g.lager[m] = 9000
	g.mat = Welt.GUMMI; g.sp.position = Vector3(-10, g.w.boden(-10, 5) + .1, 5); g.sp.neig = -.4; await warte(1); L.clear(); await warte(3); mess("Stehen")
	g.spruehen = true; for i in 60: g.sp.dreh += .05; await warte(.05)
	g.spruehen = false; mess("Sprühen"); g.saugen = true; for i in 60: g.sp.dreh -= .05; await warte(.05)
	g.saugen = false; mess("Saugen")
	for e: Array in [["Kuppel", 1, 1.6], ["Turm", 5, 2.0], ["Vorlage kopieren", 7, 1.2], ["Vorlage stellen", 7, .2], ["Fahrzeug", 8, .9]]:
		if e[0] == "Fahrzeug": g.form = 0; g.sp.dreh += 1.5; g.sp.neig = -.6; g.spruehen = true; await warte(.6); g.spruehen = false; await warte(.6); g.sp.dreh -= .9
		g.form = e[1]; g.sp.neig = -.45; g.sp.dreh += .9; await warte(.3); L.clear(); g.spruehen = true; await warte(e[2]); g.spruehen = false; await warte(2.0); mess(e[0])
	if g.eigene: g._nah_f = g.eigene[0]; g.steig(); g.stick = Vector2(.3, 1); await warte(4); g.stick = Vector2.ZERO; mess("Fahren")
	g.wetter.schauer(true); await warte(5); mess("Regen"); g._sichere(); await warte(.3); var t := Time.get_ticks_usec(); g.w.stand_sichern("/tmp/x.dat"); print("Info Sichern %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0)); get_tree().quit()
