extends Node
## Alter Spielstand (Version 2) muss sich laden lassen. Gefallen und Tunnel zum Tresor gleich mit
func _ready() -> void:
	var g: Main = load("res://scenes/main.tscn").instantiate(); add_child(g); g.skip_intro = true
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	g.begin(); await get_tree().process_frame; g.save()
	var f := FileAccess.open_compressed(Main.SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE); var d: Dictionary = f.get_var(); f.close()
	for k in ["money", "feed", "outfit", "owned", "alarm_done", "spray", "third"]: d.erase(k)
	d.v = 2; d.q = 8
	f = FileAccess.open_compressed(Main.SAVE, FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE); f.store_var(d); f.close()
	f = FileAccess.open_compressed(Main.SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE); var v: Dictionary = f.get_var(); f.close()
	var r := g.upgrade(v); print("OK    " if r.v == 3 and r.q == 9 and r.money == 0 else "FEHLER ", "alter Stand übernommen, Auftrag ", r.q)
	g.saved = r; g._apply_save(); print("OK    geladen, Auftrag: ", g.quests.current().title); DirAccess.remove_absolute(Main.SAVE)
	var p := Person.make(g, g.player.pos() + Vector3(2, 0, 0), "Test", false); g.people.add_child(p); p.favour = People.FAVOURS[1]; g.player.inv.addk("ravioli"); g.people.talk(p)
	print("OK    " if p.favour.is_empty() else "FEHLER ", "Gefallen getan")
	# Freier Weg vom Hinterhof zum Tresor: nur Erde, Lehm und eine Lage Bunkerbeton
	g.world.update_center(Vector3(58, 41, 58))
	while g.world.pending() > 0: g.world.work(200000); await get_tree().process_frame
	var s := {}
	for i in range(0, 9): s[DB.blocks[g.world.gb(61, 40 - i, 61)].key if g.world.gb(61, 40 - i, 61) else "luft"] = 1
	for x in range(61, 54, -1): var id := g.world.gb(x, 32, 54); s[DB.blocks[id].key if id else "luft"] = 1
	print("Schichten bis zum Tresor: ", s.keys()); get_tree().quit()
