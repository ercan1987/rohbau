extends SceneTree
## Rechnet nur die groben Netze für die Ferne neu, die Insel selbst bleibt unverändert.  godot --headless --path . -s tools/backen.gd
func _init() -> void:
	var f := FileAccess.open_compressed("res://assets/welt/insel.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var w := Welt.new(); w.S = f.get_buffer(Welt.NN * Welt.NY); w.M = f.get_buffer(Welt.NN * Welt.NY); w._block = f.get_var(); f = null; w.fern = {}; w.backen = true
	for i in w._netz.size(): w._setze(i)
	w.sichern("res://assets/welt/insel.bin", true); print("Säulen mit Fernmodell: %d" % w.fern.size()); quit()
