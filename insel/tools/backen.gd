extends SceneTree
## Rechnet alle Netze und die groben Netze für die Ferne neu, die Insel selbst bleibt unverändert.
## godot --headless --path . -s tools/backen.gd && python3 tools/packen.py
func _init() -> void:
	var w := Welt.new(); w.laden("res://assets/welt/insel.bin"); w.fern = {}; w.backen = true; w._block.fill(null); w.alles(); w.rechne(1000000000); w.fern = {}
	for i in w._netz.size(): w._setze(i)
	w.sichern("/tmp/insel_roh.bin"); print("Säulen mit Fernmodell: %d" % w.fern.size()); quit()
