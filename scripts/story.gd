class_name Story
extends Node
## Vom Niemand zum König der Stadt: Kapitel, Schritte, Wegweiser.
const KAPITEL: Array[String] = ["Niemand", "Straßenname", "Neonlicht", "Der große Coup", "Die Krone"]
## t Titel, s was zu tun ist, e Ereignis, n Anzahl, geld, ruhm, sag (Vega), ort (Name)
const L: Array[Dictionary] = [
	{"ch": 0, "t": "Heiße Karre", "s": "Steig in den roten Sportwagen vor deinem Grundstück", "e": "faehrt_sportwagen", "sag": "Willkommen in Loothattan! Ich bin Vega. Der rote Schlitten da vorn ist geklaut, der Käufer wartet nicht und die Polizei auch nicht. Rein da!"},
	{"ch": 0, "t": "Neuer Lack, neues Leben", "s": "Fahr in Mannis Werkstatt und halt drinnen an", "e": "lackiert", "geld": 1500, "ruhm": 20, "sag": "Da sind sie schon! Mannis Werkstatt ist eine Straße weiter südlich, das Tor steht offen. Drinnen lackiert er ihn um, dann erkennt dich keiner."},
	{"ch": 0, "t": "Dein erster Laden", "s": "Öffne das Handy (E), wähl unter Bauen den Imbiss und stell ihn auf dein Grundstück", "e": "betrieb", "geld": 300, "ruhm": 30, "sag": "1.500 auf die Hand! Aber Geld, das nur rumliegt, ist traurig. Das Grundstück mit dem Wohnwagen gehört dir. Stell einen Imbiss hin, der verdient ab dann von allein."},
	{"ch": 0, "t": "Knallgeld", "s": "Stell Dynamit vor einen Geldautomaten, zünde es (F) und geh weg", "e": "automat", "ruhm": 40, "gib": {"dynamit": 4}, "sag": "Der Laden läuft. Jetzt das schnelle Geld: vier Stangen Dynamit für dich. Automat, bumm, einsammeln. Und danach die Beine in die Hand nehmen."},
	{"ch": 0, "t": "Abhängen", "s": "Häng die Polizei ab: aus dem Blick bleiben, umziehen oder umlackieren", "e": "entkommen", "geld": 500, "ruhm": 30, "sag": "Ganze Stadt hat das gehört! Bleib aus ihrem Blick. Im Handy kannst du dich umziehen, das hilft."},
	{"ch": 0, "t": "Schutzgeld? Nein danke", "s": "Verteidige deinen Laden gegen die Kraken", "e": "aus_hafen", "n": 4, "geld": 2500, "ruhm": 80, "gib": {"pistole": 1, "munition": 60, "doener": 3}, "sag": "Die Kraken vom Zahnradkai stehen vor deinem Laden und wollen Schutzgeld. Hier, eine Pistole. Zeig ihnen, wem der Kiez gehört."},
	{"ch": 1, "t": "Unter der Erde", "s": "Bau dein Versteck: Handy, Bauen, oben „Versteck mit Halle“", "e": "plan_raum_halle", "ruhm": 60, "sag": "Der Kiez gehört dir. Aber wohin mit der Beute, wenn es mal richtig viel wird? Unter deinem Grundstück ist Platz. Bau dir ein Versteck."},
	{"ch": 1, "t": "Der Erste im Team", "s": "Sprich Bruno Brocken auf der Baustelle an und heuere ihn an (zweimal ansprechen)", "e": "crew", "ruhm": 60, "sag": "Schick da unten! Ein Bett ist auch schon drin. Bruno Brocken von der Baustelle sucht Arbeit. Mit ihm baust du billiger und er flickt alles wieder."},
	{"ch": 1, "t": "Wagen für Manni", "s": "Besorg Manni eine Limousine und bring sie in seine Werkstatt", "e": "job_wagen_fertig", "ruhm": 60, "sag": "Bruno passt aufs Versteck auf. Und Manni meldet sich: Er zahlt gut für bestimmte Autos. Im Krawattenviertel stehen genug davon."},
	{"ch": 1, "t": "Blendwerk", "s": "Plan den Coup beim Juwelier (Handy, Coups) und bring die Säcke in deinen Beutetresor", "e": "coup_juwelier", "geld": 1000, "ruhm": 150, "gib": {"dynamit": 4, "munition": 60}, "sag": "Zeit für was Großes. Der Juwelier Blendwerk hat drei Tresore im Hinterzimmer. Anschauen, Weg aussuchen, ausräumen."},
	{"ch": 1, "t": "Ungebetener Besuch", "s": "Verteidige den Beutetresor in deinem Versteck", "e": "raid_ok", "geld": 1500, "ruhm": 100, "gib": {"weste": 1, "verband": 2}, "sag": "Schlechte Nachricht: Die Kraken haben von den Säcken gehört. Sie sind schon unterwegs zu deinem Versteck. Mach die Türen zu!"},
	{"ch": 1, "t": "Letzte Runde", "s": "Bau eine Bar (Handy, Bauen)", "e": "betrieb_tresen", "geld": 1500, "ruhm": 80, "sag": "Von Pommes allein wird keiner König. Eine Bar bringt dreimal so viel. Jobs im Handy helfen, wenn dir noch Geld fehlt."},
	{"ch": 1, "t": "Kapitänin Krake", "s": "Stürm die Festung am Zahnradkai und schalt die Kapitänin aus", "e": "boss_hafen", "geld": 3000, "ruhm": 150, "gib": {"weste": 1, "munition": 120, "granate": 4, "verband": 2}, "sag": "Zeit für einen Besuch am Hafen. Nimm die Weste. Und denk dran: Du kannst auch durch die Wand kommen."},
	{"ch": 1, "t": "Flagge zeigen", "s": "Hiss deine Fahne am Mast auf dem Dach der Halle", "e": "viertel_hafen", "geld": 1000, "ruhm": 100, "sag": "Sie ist weg! Jetzt rauf aufs Dach, am Gerüst hoch, und häng deine Fahne hin. Dann zahlt der ganze Hafen an dich."},
	{"ch": 2, "t": "Stinkende Geschäfte", "s": "Bau unter deinem Versteck „Lager und Käseschmiede“ (Handy, Bauen)", "e": "plan_raum_tiefe", "ruhm": 80, "sag": "Der Zahnradkai gehört dir, und damit der Hafen. Weißt du, was hier nachts anlegt? Käse. Schwarzkäse. Total verboten, alle wollen ihn. Wir brauchen ein Lager und eine Käseschmiede."},
	{"ch": 2, "t": "Erste Lieferung", "s": "Liefere Trüffelkäse in ein Viertel (Handy, Handel)", "e": "lieferung", "geld": 1500, "ruhm": 150, "sag": "Die ersten Kisten reifen schon. Schau im Handy unter Handel, wo der Preis hoch ist, und fahr selbst oder schick jemanden."},
	{"ch": 2, "t": "Abflug", "s": "Spring mit Vollgas über eine Rampe (Bauplan oder gelbe Rampe an der Neonmeile)", "e": "sprung", "geld": 1500, "ruhm": 150, "sag": "Geld hast du, Macht auch ein bisschen. Jetzt Ruhm! Die Leute wollen Spektakel sehen. Mit Vollgas über eine Rampe, ich filme."},
	{"ch": 2, "t": "Dein Zeichen", "s": "Sprüh dein Zeichen an drei Wände (Dose in die Hand, F)", "e": "tag", "n": 3, "geld": 800, "ruhm": 150, "gib": {"spraydose": 8}, "sag": "Über zehntausend Aufrufe! Jetzt soll jeder deinen Namen lesen. Drei Wände, am besten in verschiedenen Ecken."},
	{"ch": 2, "t": "Straße für Straße", "s": "Übernimm zwei Straßenzüge: Zeichen auf fremdem Gebiet sprühen und die Straße halten", "e": "strasse", "n": 2, "geld": 2000, "ruhm": 200, "gib": {"spraydose": 4, "munition": 90}, "sag": "Auf der Karte siehst du, wem welche Straße gehört. Sprüh dein Zeichen auf fremdes Gebiet, dann kommen sie. Hältst du stand, gehört die Straße dir und das Hauptquartier hat weniger Wachen."},
	{"ch": 2, "t": "Lady Lametta", "s": "Räum den Club „Schnappatmung“ an der Neonmeile", "e": "boss_neon", "geld": 6000, "ruhm": 300, "gib": {"schrotflinte": 1, "schrot": 48, "weste": 1, "verband": 2}, "sag": "Lady Lametta lässt dich nicht rein? Dann eben ohne Gästeliste. Drinnen ist es eng, die Schrotflinte ist genau richtig."},
	{"ch": 2, "t": "Neue Hausherrin gesucht", "s": "Hiss deine Fahne auf dem Clubdach", "e": "viertel_neon", "geld": 2000, "ruhm": 150, "sag": "Was für ein Abgang! Hinten links führt ein Gerüst aufs Dach. Fahne hoch!"},
	{"ch": 2, "t": "Bassdrop", "s": "Bau deinen eigenen Club", "e": "betrieb_dj", "geld": 6000, "ruhm": 400, "sag": "Und jetzt dein eigener Club. Tanzfläche, DJ-Pult, die Schlange bis zur Ecke. Platz ist auf dem Nachbargrundstück, das Schild steht gleich vorn."},
	{"ch": 2, "t": "Weg mit dem Alten", "s": "Reiß auf einem deiner Grundstücke ein altes Haus ab (dort hingehen, Handy, Bauen)", "e": "abriss", "geld": 3000, "ruhm": 200, "sag": "Der Club ist voll! Jetzt formen wir die Gegend. Such dir in deinem Gebiet ein hässliches altes Haus, stell dich davor und lass es verschwinden."},
	{"ch": 2, "t": "Neue Nachbarn", "s": "Bau dort ein Mietshaus, ein Hotel oder einen Park", "e": "neubau", "geld": 4000, "ruhm": 300, "sag": "Was du baust, zieht Leute an. Clubs bringen Nachtschwärmer, Villen reiche Leute, Mietshäuser Familien. Und alle geben ihr Geld bei dir aus."},
	{"ch": 2, "t": "Zahltag", "s": "Überfall den Geldboten (Handy, Coups) und bring die Säcke heim", "e": "coup_bote", "geld": 3000, "ruhm": 300, "gib": {"dynamit": 4}, "sag": "Schöne Gegend hast du jetzt! Und gerade fährt ein Panzerwagen voller Bargeld durch die Stadt. Rammen, beschießen, Straße sperren, alles erlaubt."},
	{"ch": 3, "t": "Unter der Bank", "s": "Räum die Bank aus (Handy, Coups) und bring alles heim", "e": "coup_bank", "geld": 5000, "ruhm": 900, "gib": {"dynamit": 10, "verband": 2}, "sag": "Der ganz große Coup! Vorne ist die Bank aus Marmor und Kameras, hinten liegt nur Rasen, und die Panzerkammer ist zwölf Meter tief. Such dir deinen Weg."},
	{"ch": 3, "t": "Doktor Schnösel", "s": "Stürm das Anwesen im Speckgürtel", "e": "boss_villen", "geld": 12000, "ruhm": 600, "gib": {"mp": 1, "munition": 240, "weste": 2, "verband": 3}, "sag": "Doktor Schnösel hat dein Coup gar nicht gefallen, es war sein Geld. Er wohnt oben links auf der Karte, mit Hecke, Pool und Privatarmee."},
	{"ch": 3, "t": "Villa mit Aussicht", "s": "Hiss deine Fahne auf dem Dach der Villa", "e": "viertel_villen", "geld": 4000, "ruhm": 300, "sag": "Eine Villa mehr auf der Liste. Aufs Dach geht es über das Gerüst an der Seite."},
	{"ch": 4, "t": "Libelle", "s": "Schnapp dir den Hubschrauber am Flugplatz", "e": "faehrt_heli", "ruhm": 500, "sag": "Bleibt nur noch einer: Viktor Vandervault, ganz oben im höchsten Turm. Dafür brauchst du Flügel. Am Flugplatz steht eine Libelle."},
	{"ch": 4, "t": "Viktor Vandervault", "s": "Kämpf dich ins Penthouse auf dem goldenen Turm und schalt ihn aus", "e": "boss_bank", "geld": 40000, "ruhm": 3000, "gib": {"sturmgewehr": 1, "munition": 360, "weste": 3, "verband": 4}, "sag": "Du kannst auf dem Dach landen oder unten den Aufzug nehmen. Oben wartet er mit einem Raketenwerfer. Bleib in Bewegung!"},
	{"ch": 4, "t": "Ganz oben", "s": "Hiss deine Fahne auf dem Vandervault-Turm", "e": "viertel_bank", "geld": 10000, "ruhm": 2000, "sag": "Er ist weg. Die ganze Stadt schaut hoch. Häng deine Fahne auf!"},
	{"ch": 4, "t": "Dein Turm", "s": "Stapel fünf Turmetagen übereinander", "e": "etage", "n": 5, "geld": 12000, "ruhm": 1000, "sag": "Fremde Türme sind nett. Aber ein König baut sich seinen eigenen. Setz Etage auf Etage, so hoch du willst."},
	{"ch": 4, "t": "Die Krone", "s": "Setz deinem Turm die Spitze auf", "e": "plan_krone", "ruhm": 10000, "sag": "Jetzt die Spitze aus Goldglas. Die Leute stehen schon unten und filmen."}]
var game: Main
var idx := 0
var n := 0
var mark := Vector3.INF
var _t := 0.0
var _wart := 0.0
var _gesagt := -1
var _auto := Vector3.INF

func _ready() -> void: Bus.quest_event.connect(_ereignis)
func jetzt() -> Dictionary: return L[idx] if idx < L.size() else {}
func soll() -> int: return int(jetzt().get("n", 1))
## Baupläne und Räume, die der laufende Schritt verlangt
func gesucht() -> Array:
	var e: String = jetzt().get("e", "")
	if e.begins_with("plan_raum_"): return [e.trim_prefix("plan_raum_")]
	return {"betrieb": ["imbiss"], "betrieb_tresen": ["bar"], "betrieb_dj": ["club"], "sprung": ["rampe"], "neubau": ["miet", "hotel", "park"], "etage": ["etage"], "plan_krone": ["krone"]}.get(e, [])
func schonzeit() -> bool: return idx == 0 or jetzt().get("e", "") == "betrieb"
func schritt(e: String) -> int:
	for j in L.size(): if L[j].e == e: return j
	return 999
const ALT: Array[String] = ["Heiße Karre", "Neuer Lack, neues Leben", "Dein erster Laden", "Knallgeld", "Abhängen", "Schutzgeld? Nein danke", "Wagen für Manni", "Letzte Runde", "Kapitänin Krake", "Flagge zeigen", "Abflug", "Dein Zeichen", "Lady Lametta", "Neue Hausherrin gesucht", "Bassdrop", "Unter der Bank", "Nichts wie weg", "Doktor Schnösel", "Villa mit Aussicht", "Libelle", "Viktor Vandervault", "Ganz oben", "Dein Turm", "Die Krone"]
var erledigt: Dictionary = {}
## Stände von vor dem großen Ausbau: Erledigtes bleibt erledigt, Neues kommt dazwischen
func laden(s: Dictionary) -> void:
	n = s.qn; erledigt = s.get("qe", {})
	if s.has("qt"):
		idx = L.size()
		for j in L.size(): if L[j].t == s.qt: idx = j
	else:
		for i in mini(s.q, ALT.size()): erledigt[ALT[i]] = true
		idx = 0; n = 0
		while idx < L.size() and erledigt.has(L[idx].t): idx += 1

func beginne(neu := true) -> void:
	var s := jetzt()
	if s.is_empty(): return
	Bus.quest_changed.emit(); _auto = Vector3.INF
	if neu:
		n = 0
		for k: String in s.get("gib", {}): game.give(DB.id(k), s.gib[k])
	_wart = 1.4 if neu else .6; _gesagt = -1

func _los() -> void:
	var s := jetzt(); _gesagt = idx
	if s.is_empty(): return
	Bus.say.emit("Vega", UI.t(s.sag), People.VEGA)
	match str(s.e):
		"lackiert":
			if game.player.riding: game.police.report("Heiße Ware auf vier Rädern", 1); game.police._spawn_t = 4
		"entkommen": if game.police.stars == 0: game.police.report("Automat gesprengt", 1)
		"aus_hafen": _kraken()
		"job_wagen_fertig": if game.jobs.cur == "": game.jobs.start("wagen")
		"boss_hafen", "boss_neon", "boss_villen", "boss_bank": if game.gangs.frei.has(_v(s.e)) or game.reich.meins(_v(s.e)): fertig()
		"viertel_hafen", "viertel_neon", "viertel_villen", "viertel_bank": if game.reich.meins(_v(s.e)): fertig()
		"raid_ok": game.versteck.ueberfall("hafen", 40)
		"crew": if game.crew.da.size(): fertig()
		"plan_raum_tiefe": if game.versteck.fertig.has("tiefe"): fertig()
		"lieferung": game.schmuggel.trueffel += 12
		"plan_raum_halle": if game.versteck.fertig.has("halle"): fertig()
		"betrieb_tresen", "betrieb_dj", "betrieb": if game.reich.betriebe.values().any(func(b: Dictionary) -> bool: return s.e == "betrieb" or s.e == "betrieb_" + str(b.k)): fertig()
		"plan_krone": if game.plan.tuerme.any(func(t: Dictionary) -> bool: return t.get("fertig", false)): fertig()
func _v(e: String) -> String: return e.get_slice("_", 1)

func _kraken() -> void:
	var z := _laden(); var da := 0
	for i in 30:
		if da >= maxi(1, 4 - n): break
		var a := randf() * TAU; var at := Vector3(z.x + cos(a) * randf_range(9, 13), Karte.Y, z.z + sin(a) * randf_range(9, 13))
		if not game.world.is_loaded(floori(at.x), floori(at.z)) or game.world.box_hits(at, Person.HW, Person.H) or not game.world.solid(floori(at.x), 24, floori(at.z)) or at.distance_to(game.player.pos()) < 7: continue
		var m := game.gangs.neu("hafen", at); m.hp = 36; m.ruesten("schlaeger" if da < 2 else "pistole") if m.is_node_ready() else null; m.wut = 400; m.set_meta("story", true); if da == 0: m.sagt("Schöner Laden. Wär schade drum!", 4)
		da += 1
func _laden() -> Vector3: return Vector3(game.reich.betriebe.keys()[0]) if game.reich.betriebe.size() else Karte.HEIM

func _ereignis(k: String, m: int) -> void:
	var s := jetzt()
	if s.is_empty() or not game.active: return
	if k != s.e: return
	n += m if k != "bargeld" else 0
	if n >= soll(): fertig()
	else: Bus.quest_changed.emit()

func fertig() -> void:
	var s := jetzt(); if s.is_empty(): return
	if int(s.get("geld", 0)) > 0: game.earn(s.geld, s.t)
	game.reich.ruhm(int(s.get("ruhm", 0)), ""); Sfx.play("auftrag"); game.hud.geschafft(s.t)
	if s.e == "aus_hafen": game.reich.erobern("kiez")
	erledigt[s.t] = true; idx += 1; mark = Vector3.INF
	while idx < L.size() and erledigt.has(L[idx].t): idx += 1
	if idx >= L.size(): _finale(); return
	if L[idx].ch != s.ch: get_tree().create_timer(4.5).timeout.connect(func() -> void: if idx < L.size(): game.hud.kapitel("Kapitel %d" % (L[idx].ch + 1), KAPITEL[L[idx].ch]))
	beginne(); _wart = 2.6 if L[idx].ch == s.ch else 8.0

func _finale() -> void:
	game.hud.kapitel("König von Loothattan", "Geld, Macht und Ruhm: alles deins"); game.post("Stadtfunk", "Die Stadt hat einen neuen König. Er hat mit einem Imbiss angefangen.")
	for i in 8:
		game.fx.confetti(game.player.pos() + Vector3(randf_range(-8, 8), 3 + i * .5, randf_range(-8, 8))); Sfx.play("fanfare" if i % 3 == 0 else "menge"); await get_tree().create_timer(.6).timeout
	Bus.say.emit("Vega", "Weißt du noch, der rote Wagen? Und jetzt das. Die Stadt gehört dir. Bau sie um, wie du willst, die Einnahmen laufen weiter.", People.VEGA)

func reden(p: Person) -> void:
	if p == game.people.manni: Bus.say.emit("Manni", ["Autos rein, Autos raus. Fahr einfach in die Halle.", "Frischer Lack hat noch niemandem geschadet.", "Brauchst du Werkzeug? Ich mach dir das Handy auf."].pick_random(), People.MANNI); game.open_phone("markt"); return
	Bus.say.emit("Vega", UI.t(jetzt().get("sag", "Die Stadt gehört dir. Was baust du als Nächstes?")), People.VEGA)

func _process(dt: float) -> void:
	if not game.laeuft(): return
	if _wart > 0: _wart -= dt; if _wart <= 0 and _gesagt != idx: _los()
	_t -= dt
	if _t > 0: return
	_t = .4; var s := jetzt(); var pp := game.player.pos()
	if s.is_empty(): mark = Vector3.INF; return
	mark = _ort(s)
	if s.e == "aus_hafen": for m: Person in game.people.all(): if m.has_meta("story"): m.wut = 60
	if s.e == "aus_hafen" and _gesagt == idx and _wart <= 0 and n < 4 and not game.people.all().any(func(m: Person) -> bool: return m.has_meta("story") and m.tot < 0) and game.player.pos().distance_to(_laden()) < 60: _kraken()
	if s.e == "job_wagen_fertig" and _gesagt == idx and game.jobs.cur == "" and game.player.riding == null and game.player.pos().distance_to(Karte.WERKSTATT) < 14: game.jobs.start("wagen")
	if s.e == "raid_ok" and _gesagt == idx and _wart <= 0 and game.versteck.raub.is_empty() and pp.distance_to(game.versteck.mitte()) < 120: game.versteck.ueberfall("hafen", 25)
	if str(s.e).begins_with("boss_") and _gesagt == idx and game.gangs.frei.has(_v(s.e)): fertig(); return
	if s.e == "entkommen" and _gesagt == idx and game.police.stars == 0 and _wart <= 0: fertig()

func _ort(s: Dictionary) -> Vector3:
	var g := game.gangs; var pp := game.player.pos()
	match str(s.e):
		"faehrt_sportwagen": return (game.traffic.recs["heiss"].pos as Vector3) + Vector3(0, 2.4, 0) if game.traffic.recs.has("heiss") else Vector3.INF
		"lackiert": return Karte.WERKSTATT + Vector3(0, 1.6, 5)
		"betrieb", "betrieb_tresen": return Vector3(16, 27, 22) if not game.plan.aktiv() else Vector3.INF
		"betrieb_dj", "etage": return Vector3.INF
		"automat":
			var a := game.world.nearest(DB.id("automat"), pp, 22)
			if a != Vector3.INF: _auto = a
			return _auto + Vector3(0, 1.6, 0) if _auto != Vector3.INF else Vector3(-32 + 20, 26.5, 12)
		"aus_hafen":
			for m: Person in game.people.all(): if m.has_meta("story") and m.tot < 0: return m.body.pos + Vector3(0, 2.3, 0)
			return _laden() + Vector3(0, 3, 0)
		"boss_hafen", "boss_neon", "boss_villen": return g.ort(_v(s.e), Gangs.WER[_v(s.e)].bossort) + Vector3(0, 2.4, 0)
		"boss_bank": return g.ort("bank", Gangs.WER.bank.bossort) + Vector3(0, 2.4, 0)
		"viertel_hafen", "viertel_neon", "viertel_villen", "viertel_bank": return Vector3(g.mast(_v(s.e))) + Vector3(.5, 1.6, .5)
		"sprung": return Vector3(RAMPE) + Vector3(2, 3, 0) if pp.distance_to(Vector3(RAMPE)) > 12 else Vector3.INF
		"crew": return game.crew.ort("bau") + Vector3(0, 2.2, 0)
		"faehrt_heli": return Karte.FLUGPLATZ + Vector3(0, 3.6, 0)
	return Vector3.INF
## Steht fest an der Strandstraße
const RAMPE := Vector3i(13, 25, 163)
