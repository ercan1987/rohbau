class_name Quests
extends Node
## Der rote Faden: fünf Etappen bis zum Fernsehturm. Jeder Schritt hat einen Wegweiser.
## Schritt: [Text, Ereignis, Anzahl, Ziel-Marke]. Ereignis "mat:x" zählt Material für den Bauplatz, "site" dessen Fortschritt.
const CHAPTERS: Array[String] = ["Ankommen", "Das erste Haus", "Strom für die Straße", "Der große Coup", "Die Bauleitung übernehmen"]
const LIST: Array[Dictionary] = [
	{"ch": 0, "title": "Schichtbeginn", "steps": [["Geh in den grünen Container und öffne die rote Kiste", "kiste", 1, "kiste"]],
		"say": "Hier Rita, hörst du mich? Du stehst vor deinem neuen Zuhause. In dem grünen Container steht eine rote Kiste. Mach sie auf!"},
	{"ch": 0, "title": "Fahr zu Rita", "steps": [["Steig in den roten Wagen: Rechtsklick", "einsteigen", 1, "auto"], ["Folge dem gelben Licht zu Rita", "bei_rita", 1, "rita"], ["Steig aus und sprich mit Rita: Rechtsklick", "rita", 1, "rita"]],
		"say": "Der Autoschlüssel gehört zu dem roten Wagen vor der Tür. Komm rüber, ich steh an meinem Haus. Fahr einfach dem gelben Licht nach."},
	{"ch": 0, "title": "Holz holen", "steps": [["Schlag Baumstämme ab: linke Maustaste halten", "ab_stamm", 5, "stamm"]],
		"say": "Siehst du den blauen Umriss im Osten? Das ist der Fernsehturm. Von dort kommt der Schichtplan für die Maschinen. Bau ihn fertig, dann hast du hier das Sagen! Aber erst mal brauchst du Werkzeug. Hol Holz."},
	{"ch": 0, "title": "Eigene Werkbank", "steps": [["Drück E und bau dort eine Werkbank", "bau_werkbank", 1, ""], ["Werkbank in die Hand nehmen (1 bis 9) und mit Rechtsklick aufstellen", "gesetzt_werkbank", 1, ""]], "craft": ["bretter", "werkbank"],
		"say": "Mit E holst du dein Handy raus. Da stehen alle Baupläne drin. Was du gerade brauchst, steht ganz oben."},
	{"ch": 0, "title": "Der Hammer", "steps": [["Bau einen Hammer (E)", "bau_hammer", 1, ""]], "craft": ["hammer"], "gift": {"altmetall": 4},
		"say": "Ohne Hammer kein Beton und kein Stahl. Altmetall lag in deiner Kiste."},
	{"ch": 0, "title": "Licht an", "steps": [["Stell den Generator auf", "gesetzt_generator", 1, ""], ["Benzinkanister in die Hand, Rechtsklick auf den Generator", "getankt", 1, "generator"], ["Setz einen Baustrahler direkt daneben oder verbinde ihn mit Kabel", "licht", 1, "generator"]], "gift": {"sand": 4, "dietrich": 4},
		"say": "Nachts kommen die Maschinen. Walzen und Bagger scheuen Licht, also bau dir welches. Wenn es dunkel wird: Im Container steht ein Feldbett, da kannst du die Nacht verschlafen."},
	{"ch": 0, "title": "Schnelles Geld", "steps": [["Handy (E), Jobs: nimm „Wagen auf Bestellung“ an", "job_wagen_start", 1, ""], ["Besorg einen Transporter: Schloss knacken oder Fahrer rauswerfen, beides mit Rechtsklick", "job_wagen", 1, ""], ["Falls dich jemand meldet: versteck dich, bis die Sterne weg sind", "job_sauber", 1, ""], ["In Mannis Werkstatt fahren und anhalten", "job_wagen_fertig", 1, ""]], "gift": {"benzin": 1},
		"say": "Unter uns: Geld gibt es hier nur auf krummen Wegen. Mein Kumpel Manni sucht Autos. Dietriche hast du jetzt. Aber pass auf: Die Leute rufen die Polizei, wenn sie dich sehen!"},
	{"ch": 1, "title": "Ritas Haus", "site": "haus", "steps": [["Schalbretter besorgen", "mat:bretter", 0, "stamm"], ["Fensterglas an der Werkbank aus Sand machen", "mat:glas", 0, "sand"], ["Am Bauschild einbauen: Rechtsklick", "site", 0, "schild"]], "craft": ["bretter", "glas"], "gift": {"schluessel_blau": 1, "platine": 1},
		"say": "Jetzt zu meinem Dach. Was fehlt, leuchtet blau. Bring das Material zum Bauschild, den Rest erledigen die Jungs."},
	{"ch": 2, "title": "Ausschlachten", "steps": [["Zerlege Kühlschränke oder Waschmaschinen", "zerlegt", 2, "waschmaschine"]], "gift": {"schrauben": 6},
		"say": "Endlich ein Dach! Der blaue Pritschenwagen gehört jetzt dir. Als Nächstes brauchen wir Strom in der Straße. Zerleg erst mal ein paar alte Geräte, darin stecken Motoren und Baupläne."},
	{"ch": 2, "title": "Beton mischen", "steps": [["Kies sammeln", "ab_kies", 6, "kies"], ["Sand sammeln", "ab_sand", 4, "sand"], ["Lehm sammeln", "ab_lehm", 2, "lehm"], ["An der Werkbank Fertigbeton mischen", "bau_betonsack", 4, "werkbank"], ["Beton in die gelbe Schalung am Container gießen", "gegossen", 8, "schalung"]], "craft": ["betonsack"], "gift": {"betonsack": 1, "altmetall": 6},
		"say": "Jetzt kommt das Beste: Beton! Kies, Sand und Lehm liegen haufenweise um deinen Container. Mischen, in die Form gießen, trocknen lassen."},
	{"ch": 2, "title": "Umspannwerk", "site": "werk", "steps": [["Beton besorgen (ein Sack zählt 8)", "mat:beton", 0, "kies"], ["Stahlträger besorgen", "mat:stahl", 0, "stahl"], ["Am Bauschild einbauen: Rechtsklick", "site", 0, "schild"]], "craft": ["betonsack", "stahl"], "gift": {"schluessel_gelb": 1, "platine": 1, "kupferdraht": 4},
		"say": "Das Umspannwerk ist halb fertig liegen geblieben. Mach es komplett, dann gehen in der ganzen Straße die Laternen an."},
	{"ch": 3, "title": "Der große Coup", "steps": [["Späh die Konzernbank aus", "bank_da", 1, "bank"], ["Presslufthammer besorgen: selbst bauen oder bei Manni kaufen (220 €)", "hat_press", 1, "manni"], ["Grab dich im Hinterhof nach unten bis zum Tresor", "tresor_da", 1, "hof"], ["Nimm Geldkoffer mit. Ab dem ersten läuft der Alarm!", "ab_beute", 8, "tresor"], ["Raus hier und die Polizei abhängen. Umziehen oder Umlackieren hilft", "coup_frei", 1, "manni"], ["Bring die Lohngelder zu Rita: Rechtsklick", "beute_rita", 1, "rita"]], "gift": {"platine": 1},
		"say": "Die Straße leuchtet! Und jetzt holen wir uns, was uns zusteht: Der Konzern hat hier nie Löhne gezahlt. Das Geld liegt im Tresor der Konzernbank. Vorne rein ist Wahnsinn, aber unter der Bank ist nur Erde. Du kannst doch graben!"},
	{"ch": 4, "title": "Feindliche Übernahme", "steps": [["Zerlege einen Kaffeeautomaten", "zerlegt_automat", 1, "automat"], ["Bau Hackmodule (E, an der Werkbank)", "bau_hackmodul", 1, "werkbank"], ["Hack eine Maschine: Rechtsklick mit dem Modul", "hack", 1, "maschine"]], "craft": ["hackmodul"], "gift": {"betonsack": 1},
		"say": "Die Leute feiern dich! Jeder hat seinen Lohn bekommen. Der gelbe Betonmischer am Umspannwerk gehört jetzt dir. Park ihn in deiner Nähe, dann spuckt er alle paar Sekunden einen Sack Beton aus. Und jetzt schnappen wir uns eine Maschine."},
	{"ch": 4, "title": "Turm: der Schaft", "site": "schaft", "steps": [["Beton besorgen (ein Sack zählt 8)", "mat:beton", 0, "mischer"], ["Am Bauschild einbauen: Rechtsklick", "site", 0, "schild"]], "craft": ["betonsack"], "gift": {"altmetall": 6},
		"say": "Jetzt gilt es: der Fernsehturm. Zuerst der Schaft, dafür brauchst du viel Beton. Nimm den Mischer mit!"},
	{"ch": 4, "title": "Turm: die Kanzel", "site": "kanzel", "steps": [["Stahlträger besorgen", "mat:stahl", 0, "stahl"], ["Fensterglas besorgen", "mat:glas", 0, "sand"], ["Am Bauschild einbauen: Rechtsklick", "site", 0, "schild"]], "craft": ["stahl", "glas"], "gift": {"laub": 6, "blume": 2},
		"say": "Man sieht ihn schon von überall! Als Nächstes die Kanzel mit Rundumblick: Stahl und Glas."},
	{"ch": 4, "title": "Turm: die Antenne", "site": "antenne", "steps": [["Stahlträger besorgen", "mat:stahl", 0, "stahl"], ["Baustrahler besorgen", "mat:strahler", 0, "werkbank"], ["Einen Richtkranz binden", "mat:richtkranz", 0, "blume"], ["Am Bauschild einbauen: Rechtsklick", "site", 0, "schild"]], "craft": ["stahl", "strahler", "richtkranz"],
		"say": "Letzter Abschnitt! Antenne drauf, Lichter dran, und oben der Richtkranz. Dann gehört die Stadt uns."}]
var idx := 0
var count: Dictionary = {}       # Ereignis -> Summe seit Spielbeginn
var game: Main
var mark := Vector3.INF
var _t := 0.0
var _said := -1

func _ready() -> void: Bus.quest_event.connect(func(k: String, n: int) -> void: count[k] = count.get(k, 0) + n)
func current() -> Dictionary: return LIST[idx] if idx < LIST.size() else {}
func finished() -> bool: return idx >= LIST.size()

## [erreicht, nötig] eines Schritts
func state(s: Array) -> Array[int]:
	var ev: String = s[1]
	if ev.begins_with("mat:"):
		var k := ev.substr(4); var l := game.sites.left(k)
		return [mini(game.sites.have(k), l), l]
	if ev == "site":
		var pc := int(game.sites.progress() * 100); return [pc, 100]
	return [mini(count.get(ev, 0), s[2]), s[2]]

func step_done(s: Array) -> bool:
	var st := state(s); return st[0] >= st[1]

## Der Schritt, der jetzt dran ist
func step() -> Array:
	var q := current()
	if q.is_empty(): return []
	if q.has("site"):
		var ready_n := 0
		for s: Array in q.steps: if s[1].begins_with("mat:") and not step_done(s): return s
		return q.steps[-1]
	for s: Array in q.steps: if not step_done(s): return s
	return []

func begin() -> void: _announce()

func _announce() -> void:
	var q := current()
	game.sites.show_site(q.get("site", _preview()))
	if _said != idx and not q.is_empty(): _said = idx; Bus.say.emit("Rita", q.say, People.RITA_LOOK)
	Bus.quest_changed.emit()

## Solange kein Bauplatz dran ist, zeigt der blaue Plan das große Ziel
func _preview() -> String: return "" if finished() else "schaft"

func rita_talk() -> void:
	var q := current()
	if count.get("rita", 0) == 0: return
	var n := game.player.inv.count(DB.id("beute"))
	if n > 0 and count.get("coup_frei", 0) > 0:
		game.player.inv.take(DB.id("beute"), n); game.earn(500 + n * 50, "Dein Anteil"); Bus.quest_event.emit("beute_rita", 1); game.fx.confetti(game.player.pos())
		game.post("Rita", "Löhne sind da! Alle! Fragt nicht, woher."); game.post("Olga", "Drei Jahre gewartet. Heute gibt es Kuchen für alle.")
		for p: Person in game.people.all(): p.shout("Danke!", 5)
		return
	Bus.say.emit("Rita", q.say if not q.is_empty() else "Schau dir das an! Ohne dich stünde hier noch alles leer. Bau weiter, was dir Spaß macht.", People.RITA_LOOK)

func _process(dt: float) -> void:
	if not game.active or game.paused or game.intro > 0: return
	_t -= dt
	if _t > 0: return
	_t = .3
	if finished(): mark = Vector3.INF; return
	if current().title == "Der große Coup": _coup()
	if game.player.pos().distance_to(Vector3(14.5, 41, 40.3)) < 11 and idx >= 1: count["bei_rita"] = 1
	if current().has("site"):
		if game.sites.done.has(current().site): _complete()
	elif step().is_empty(): _complete()
	_find()

func _complete() -> void:
	var q := current(); var g: Dictionary = q.get("gift", {})
	for k: String in g: game.give(DB.id(k), g[k])
	idx += 1
	Sfx.play("auftrag")
	Bus.toast.emit("%s erledigt!" % q.title, "richtkranz")
	if not finished() and current().ch != q.ch: game.hud.chapter("Etappe %d von 5" % (current().ch + 1), CHAPTERS[current().ch])
	if finished(): game.finale()
	else: _announce()

func _coup() -> void:
	var pp := game.player.pos()
	if pp.distance_to(Vector3(50.5, 41, 50)) < 24: count["bank_da"] = 1
	if game.player.inv.count(DB.id("presslufthammer")) > 0: count["hat_press"] = 1
	if AABB(Vector3(47.5, 30.5, 47.5), Vector3(8, 5, 8)).has_point(pp): count["tresor_da"] = 1
	if count.get("ab_beute", 0) >= 8 and game.police.stars == 0 and game.police.alarm < 0 and game.police.alarm_done and pp.y > 38: count["coup_frei"] = 1

func _find() -> void:
	var s := step(); mark = Vector3.INF
	if s.is_empty(): return
	var pp := game.player.pos(); var w := game.world
	match s[3]:
		"": pass
		"kiste": mark = Vector3(20.5, 41.8, 18.5)
		"auto": mark = _car("home")
		"mischer": mark = _car("werk") if game.player.pos().distance_to(_car("werk")) > 14 else Vector3(Sites.SIGNS.turm) + Vector3(.5, 1, .5)
		"rita": mark = Vector3(14.5, 42.6, 40.3)
		"schild": mark = Vector3(Sites.SIGNS[Sites.SIGN_OF[current().site]]) + Vector3(.5, 1.5, .5)
		"bank": mark = Vector3(50.5, 46, 41)
		"hof": mark = Vector3(61.5, 42.5, 61.5) if pp.y > 38 else Vector3(51.5, 33, 51.5)
		"tresor": mark = Vector3(51.5, 32.5, 51.5)
		"manni": mark = Vector3(-7.5, 43, -20)
		"schalung": mark = Vector3(18, 44, 26.5)
		"maschine": mark = game.machines.nearest_prey(pp)
		"stamm", "sand", "kies", "lehm", "stahl", "blume", "werkbank", "generator", "automat", "waschmaschine":
			# Haufen am Container bevorzugen, sie liegen sichtbar an der Oberfläche
			mark = w.nearest(DB.id(s[3]), pp, 40)
			if s[3] == "waschmaschine":
				var k := w.nearest(DB.id("kuehlschrank"), pp, 34)
				if k != Vector3.INF and (mark == Vector3.INF or k.distance_to(pp) < mark.distance_to(pp)): mark = k
			if mark == Vector3.INF: mark = w.nearest(DB.id(s[3]), pp)
			if mark == Vector3.INF and s[3] in ["sand", "kies", "lehm"]: mark = {"sand": Vector3(27, 42, 18), "kies": Vector3(5, 42, 16), "lehm": Vector3(10, 42, 27)}[s[3]]

func _car(id: String) -> Vector3:
	var n: Variant = game.traffic.nodes.get(id)
	return (n.body.pos if n != null and is_instance_valid(n) else game.traffic.recs[id].pos) + Vector3(0, 1.9, 0)
