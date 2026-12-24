extends Node
## Speichern und Laden. Aufruf: tests/lauf.sh sichern schnell --sichern
func _ready() -> void:
	DirAccess.remove_absolute("user://insel.dat"); var f := 0; var g: Spiel = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; g.los()
	g.lager = {Welt.BETON: 800, Welt.LEHM: 5}; g.mat = Welt.BETON; g.auftrag = 9; g.formen_frei = 4; g.entdeckt = {Welt.BETON: true, -1: true}; g.taschen.glut = 2; g.jobs.append(g._job("kuppel", Vector3(5, 7, 4), Vector3(5, 7, 4), .37, 3.0))
	for i in 60: await get_tree().process_frame
	var n := g.menge(Vector3(5, 7, 4), 5, Welt.BETON); g._sichere(); var t := FileAccess.get_file_as_bytes("user://insel.dat").size(); g.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var z := Time.get_ticks_msec(); g = load("res://scenes/main.tscn").instantiate(); add_child(g); print("Info Laden %d ms, Datei %d KB" % [Time.get_ticks_msec() - z, t / 1024]); await get_tree().process_frame
	var m := g.menge(Vector3(5, 7, 4), 5, Welt.BETON)
	for e: Array in [["Kuppel wieder da (%d von %d)" % [m, n], m == n and n > 100], ["Auftrag und Formen", g.auftrag == 9 and g.formen_frei == 4], ["Vorrat", g.taschen.glut == 2 and g.entdeckt.has(-1) and g.lager[Welt.BETON] < 800], ["Nachbarn da", g.leute.size() == 5], ["Titel bietet Weiter an", g.hud.alt]]: print(("OK " if e[1] else "FEHLER ") + e[0]); if not e[1]: f += 1
	DirAccess.remove_absolute("user://insel.dat"); DirAccess.remove_absolute("user://insel.cfg"); print("Fehler: %d" % f); get_tree().quit()
