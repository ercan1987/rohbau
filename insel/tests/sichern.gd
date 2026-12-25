extends Node
## Speichern und Laden. Aufruf: tests/lauf.sh sichern schnell --sichern
func _ready() -> void:
	DirAccess.remove_absolute("user://insel2.dat"); var f := 0; var g: Spiel = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; g.los()
	g.lager = {Welt.BETON: 800, Welt.LEHM: 5}; g.mat = Welt.BETON; g.auftrag = 11; g._stelle("lampe", 7, Vector3(4, 7, 3), 0); g.formen_frei = 8; g.entdeckt = {Welt.BETON: true, -1: true}; g.taschen.glut = 2; g.jobs.append(g._job("kuppel", Vector3(5, 7, 4), Vector3(5, 7, 4), .37, 3.0))
	for i in 60: await get_tree().process_frame
	var n := g.menge(Vector3(5, 7, 4), 5, Welt.BETON); g._sichere(); var t := FileAccess.get_file_as_bytes("user://insel2.dat").size(); g.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var z := Time.get_ticks_msec(); g = load("res://scenes/main.tscn").instantiate(); add_child(g); print("Info Laden %d ms, Datei %d KB" % [Time.get_ticks_msec() - z, t / 1024]); await get_tree().process_frame
	var m := g.menge(Vector3(5, 7, 4), 5, Welt.BETON)
	for e: Array in [["Kuppel wieder da (%d von %d)" % [m, n], m == n and n > 100], ["Auftrag und Formen", g.auftrag == 11 and g.formen_frei == 8], ["Vorrat", g.taschen.glut == 2 and g.entdeckt.has(-1) and g.lager[Welt.BETON] < 800], ["Nachbarn da", g.leute.size() == 8], ["Möbel da", g.de.moebel.size() == 1], ["Titel bietet Weiter an", g.hud.alt]]: print(("OK " if e[1] else "FEHLER ") + e[0]); if not e[1]: f += 1
	# Besuch darf den eigenen Stand nie anfassen, ein kaputter Link lädt die eigene Insel
	g.vorlagen.append(g.w.kopiere(Vector3(5, 8, 4), 4.0)); g.vorlagen[0].erase("netz"); g._sichere(); var link := Teilen.packen(g.w, g.beschreibung()); var vorher := FileAccess.get_file_as_string("user://insel2.cfg")
	for l: Array in [["AAAAAAAAAAAAAAAAAAAA", "Kaputter Link lädt eigene Insel"], [link, "Besuch lässt eigenen Stand in Ruhe"], ["", "Eigene Insel danach unverändert, Vorlage da"]]:
		g.queue_free(); await get_tree().process_frame; await get_tree().process_frame; Spiel.test_link = l[0]; g = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; await get_tree().process_frame; var ok := g.menge(Vector3(5, 7, 4), 5, Welt.BETON) > n * .95
		if l[0] == link: g.los(); g.lager[Welt.BETON] = 5; g._sichere(); ok = ok and g.besuch != "" and g.auftrag == 19 and g.de.moebel.size() == 1 and FileAccess.get_file_as_string("user://insel2.cfg") == vorher
		else: ok = ok and g.besuch == "" and g.hud.alt and g.auftrag == 11 and g.vorlagen.size() == 1 and g.vorlagen[0].n.get(Welt.BETON, 0) > 30
		print(("OK " if ok else "FEHLER ") + str(l[1])); if not ok: f += 1
	# Stand vom 25.12. morgens: alte Reihenfolge der Aufträge
	var k := ConfigFile.new(); k.load("user://insel2.cfg"); k.erase_section_key("s", "ord"); k.set_value("s", "auftrag", 10); k.set_value("s", "frei", 4); k.save("user://insel2.cfg"); g.queue_free(); await get_tree().process_frame; await get_tree().process_frame; g = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame
	print(("OK " if g.auftrag == 11 and g.formen_frei == 8 else "FEHLER ") + "Alte Auftragsreihenfolge übernommen"); if g.auftrag != 11 or g.formen_frei != 8: f += 1
	DirAccess.remove_absolute("user://insel2.dat"); DirAccess.remove_absolute("user://insel2.cfg")
	# Alter Spielstand der kleinen Insel (Datei per --alt=Pfad)
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--alt="): continue
		g.queue_free(); await get_tree().process_frame; await get_tree().process_frame; var r := FileAccess.open_compressed(a.substr(6), FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var S := r.get_buffer(1048576); var M := r.get_buffer(1048576)
		for y in range(18, 24): for q in range(60, 66): for x in range(60, 66): S[x + q * 128 + y * 16384] = 10; M[x + q * 128 + y * 16384] = 5
		var o := FileAccess.open_compressed("user://insel.dat", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); o.store_buffer(S); o.store_buffer(M); o.close(); var c := ConfigFile.new(); c.set_value("s", "auftrag", 6); c.set_value("s", "pos", Vector3(3, 7, 8)); c.save("user://insel.cfg")
		z = Time.get_ticks_msec(); g = load("res://scenes/main.tscn").instantiate(); add_child(g); await get_tree().process_frame; print("Info alter Stand geladen in %d ms, geänderte Teile %d" % [Time.get_ticks_msec() - z, g.w._offen.size()]); var gut: bool = g.auftrag == 6 and g.menge(Vector3(-.4, 8, -.4), 2.5, Welt.BETON) >= 200 and g.w._offen.size() < 30
		print(("OK " if gut else "FEHLER ") + "Alter Spielstand übernommen"); if not gut: f += 1
		DirAccess.remove_absolute("user://insel.dat"); DirAccess.remove_absolute("user://insel.cfg")
	print("Fehler: %d" % f); get_tree().quit()
