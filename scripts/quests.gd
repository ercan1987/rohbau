class_name Quests
extends Node
## Bauaufträge, führen durch die ersten Tage
const LIST: Array[Dictionary] = [
	{"title": "Schichtbeginn", "text": "Öffne die rote Werkzeugkiste in deinem Baucontainer.", "ev": "kiste", "n": 1, "gift": {}},
	{"title": "Erst mal Holz", "text": "Schlag Bäume. Linke Maustaste gedrückt halten.", "ev": "ab_stamm", "n": 4, "gift": {}},
	{"title": "Eigene Werkbank", "text": "Öffne mit E das Handy, baue Schalbretter und dann eine Werkbank.", "ev": "bau_werkbank", "n": 1, "gift": {"altmetall": 3}},
	{"title": "Zuschlagen", "text": "Bau einen Hammer. Damit gehen Beton und Stahl kaputt.", "ev": "bau_hammer", "n": 1, "gift": {"benzin": 1}},
	{"title": "Licht an!", "text": "Generator aufstellen, betanken und mit Kabeln an Baustrahler anschließen.", "ev": "licht", "n": 2, "gift": {"kabel": 8}},
	{"title": "Ausschlachten", "text": "Zerlege ein Gerät. Kühlschränke und Waschmaschinen stehen in Häusern.", "ev": "zerlegt", "n": 1, "gift": {"schrauben": 6}},
	{"title": "Aus einem Guss", "text": "Misch Fertigbeton und gieß ihn in die gelbe Schalung neben dem Container.", "ev": "beton", "n": 16, "gift": {"platine": 1, "ravioli": 1}},
	{"title": "Nachtbetrieb", "text": "Übersteh eine Nacht. Bodenmaschinen meiden Lampenlicht, Drohnen nicht.", "ev": "nacht", "n": 1, "gift": {"platine": 1, "kaffee": 2}},
	{"title": "Feindliche Übernahme", "text": "Bau Hackmodule und hack eine Maschine. Tagsüber schlafen sie.", "ev": "hack", "n": 1, "gift": {"platine": 2}},
	{"title": "Serienfertigung", "text": "Speichere einen Bau mit dem Fertigteil-Scanner und setze ihn neu.", "ev": "modul_gesetzt", "n": 1, "gift": {"platine": 2, "motor": 1}},
	{"title": "Richtfest", "text": "Häng einen Richtkranz mindestens 12 Meter über der Straße auf.", "ev": "richtfest", "n": 1, "gift": {"kaffee": 5}}]
var idx := 0
var progress := 0
var game: Main

func _ready() -> void: Bus.quest_event.connect(_on)
func current() -> Dictionary: return LIST[idx] if idx < LIST.size() else {}

func _on(kind: String, n: int) -> void:
	var q := current()
	if q.is_empty() or q.ev != kind: return
	progress += n
	if progress >= q.n:
		for k: String in q.gift: game.player.inv.addk(k, q.gift[k])
		Sfx.play("auftrag")
		var g: Array = q.gift.keys().map(func(k: String) -> String: return "%d × %s" % [q.gift[k], DB.item_name(DB.id(k))])
		Bus.toast.emit("%s erledigt%s" % [q.title, ". Prämie: " + ", ".join(g) if g.size() else ""], "richtkranz")
		idx += 1; progress = 0
		Bus.quest_changed.emit()
