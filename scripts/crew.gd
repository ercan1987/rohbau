class_name Crew
extends Node
## Deine Leute: Namen, Rollen, Macken, Laune. Sie wohnen im Versteck, halten Wache oder kommen mit.
const LEUTE := {
	"bau": {"name": "Bruno Brocken", "rolle": "Baumeister", "kann": "Räume und Baupläne 20 % billiger, flickt nach Überfällen alles", "preis": 500, "ruhm": 0, "ort": "F", "gun": "schrotflinte", "hp": 150, "wunsch": "lampe", "macke": "Hasst dunkle Ecken. Will viele Lampen", "look": {"skin": "f2c9a0", "shirt": "ff8a1f", "pants": "2f3e55", "hat": "ffc533", "extra": "bart", "hair": "6b4326", "weste": "ffc533"},
		"hallo": "Rohbau hier, Rohbau da, nie wird was fertig. Hast du was Richtiges zu bauen?"},
	"fahrer": {"name": "Kalle Kolben", "rolle": "Fahrer", "kann": "Deine Autos fahren 8 % schneller, nach Coups steht ein Fluchtwagen bereit", "preis": 900, "ruhm": 60, "ort": "G", "gun": "pistole", "hp": 110, "wunsch": "cont_rot", "macke": "Riecht gern Benzin. Mag rotes Blech an der Wand", "look": {"skin": "e0a878", "shirt": "d8332a", "pants": "24272e", "hat": "f4f4f0", "hair": "2c2320", "extra": "brille"},
		"hallo": "Von null auf weg in drei Sekunden. Und du so?"},
	"dieb": {"name": "Selma Samtpfote", "rolle": "Tresorknackerin", "kann": "Ihr öffnet Tresore leise von Hand, ohne Dynamit", "preis": 1600, "ruhm": 150, "ort": "J", "gun": "pistole", "hp": 95, "wunsch": "vitrine", "macke": "Braucht etwas Glitzerndes in Sichtweite", "look": {"skin": "b97a4e", "shirt": "17191f", "pants": "17191f", "hat": "17191f", "extra": "maske", "hair": "17171c", "frisur": 1},
		"hallo": "Schöner Laden, oder? Ich guck nur. Heute."},
	"hack": {"name": "Birgit Bitfehler", "rolle": "Hackerin", "kann": "Kameras sind blind für dich, der Alarm kommt 30 Sekunden später", "preis": 2200, "ruhm": 400, "ort": "O", "gun": "mp", "hp": 90, "wunsch": "server", "macke": "Wohnt praktisch im Serverraum", "look": {"skin": "f5d7b8", "shirt": "7c4dd6", "pants": "2f3e55", "hair": "17b6b0", "extra": "brille", "frisur": 1},
		"hallo": "Dein Passwort ist übrigens dein Geburtstag. Ändere das."},
	"bumm": {"name": "Dyna Mieter", "rolle": "Sprengmeisterin", "kann": "Deine Explosionen sind ein Drittel größer, Dynamit gibt es doppelt", "preis": 1800, "ruhm": 300, "ort": "K", "gun": "schrotflinte", "hp": 130, "wunsch": "sandsack", "macke": "Schläft nur hinter Sandsäcken ruhig", "look": {"skin": "f2c9a0", "shirt": "5d6b3a", "pants": "3a4049", "hair": "ff6a2b", "frisur": 2},
		"hallo": "WAS? Sprich lauter! Ich hör links nichts mehr."},
	"doc": {"name": "Doc Pflaster", "rolle": "Sanitäter", "kann": "Du heilst bis ganz oben, und einmal alle fünf Minuten holt er dich zurück", "preis": 2600, "ruhm": 700, "ort": "Y", "gun": "pistole", "hp": 120, "wunsch": "marmor", "macke": "Es muss sauber sein. Weißer Marmor beruhigt ihn", "look": {"skin": "8a5534", "shirt": "f4f4f0", "pants": "5d6670", "hair": "8c8f94", "extra": "brille", "frisur": 0},
		"hallo": "Tut es weh, wenn ich hier drücke? Nein? Dann haben Sie noch Geld."},
	"wand": {"name": "Beton-Toni", "rolle": "Türsteher", "kann": "Hält unglaublich viel aus und zieht das Feuer auf sich", "preis": 3200, "ruhm": 1200, "ort": "N", "gun": "sturmgewehr", "hp": 380, "wunsch": "blume", "macke": "Liebt Blumen. Bitte nicht lachen", "look": {"skin": "6b4128", "shirt": "24272e", "pants": "24272e", "hair": "17171c", "extra": "boss", "frisur": 0},
		"hallo": "Du kommst hier nicht rein. Außer du suchst wen."},
	"schuss": {"name": "Lotte Weitblick", "rolle": "Scharfschützin", "kann": "Trifft aus hundert Metern", "preis": 4200, "ruhm": 2500, "ort": "P", "gun": "scharfschuetze", "hp": 110, "wunsch": "farn", "macke": "Naturfreundin. Braucht Farn um sich", "look": {"skin": "e0a878", "shirt": "2c5a2a", "pants": "4b4038", "hat": "5d6b3a", "hair": "c98f45", "frisur": 1},
		"hallo": "Pst. Siehst du die Taube da hinten? Ich schon seit einer Stunde."},
	"hehler": {"name": "Onkel Schwund", "rolle": "Hehler", "kann": "Wäscht deine Beute doppelt so schnell und zahlt mehr beim Verkauf", "preis": 3000, "ruhm": 1500, "ort": "C", "gun": "pistole", "hp": 100, "wunsch": "gold", "macke": "Gold beruhigt die Nerven", "look": {"skin": "f2c9a0", "shirt": "e8b62a", "pants": "f7f5ee", "hat": "f7f5ee", "extra": "brille", "hair": "c9ced4"},
		"hallo": "Alles legal. Also, die Lampe da. Die Lampe ist legal."}}
const LOHN := 40          # je Kopf und Minute
var game: Main
var da: Dictionary = {}   # Kennung -> {laune, xp, job, weh}
var knoten: Dictionary = {}
var zaehl: Dictionary = {}
var _t := 0.0
var _min := 0.0
var _rett := 0.0
var _imauto: Array = []

func hat(k: String) -> bool: return da.has(k) and da[k].weh <= 0
func wachen() -> int: return da.values().filter(func(e: Dictionary) -> bool: return e.job == "wache" and e.weh <= 0).size()
func betten() -> int: return game.versteck.teile.bett.size()
func mit() -> Array: return da.keys().filter(func(k: String) -> bool: return da[k].job == "mit")
func ort(k: String) -> Vector3:
	var p := Karte.finde(LEUTE[k].ort) if LEUTE[k].ort != "O" else Vector2i(1, -2)
	if k == "schuss": p = Vector2i(-4, 0)
	return Vector3(p.x * 32 + 10.6, Karte.Y, p.y * 32 + 18.5)
func frei(k: String) -> bool: return not da.has(k) and game.reich.follower >= LEUTE[k].ruhm and game.versteck.fertig.has("halle")

func _ready() -> void: Bus.block_changed.connect(_block)
func _block(v: Vector3i, alt: int, neu: int) -> void:
	if absf(v.x - 20) > 14 or absf(v.z - 20) > 18: return
	if alt: zaehl[alt] = maxi(0, zaehl.get(alt, 0) - 1)
	if neu and game.world.placed.has(v): zaehl[neu] = zaehl.get(neu, 0) + 1
func wunsch(k: String) -> int: return zaehl.get(DB.id(LEUTE[k].wunsch), 0)
func braucht(k: String) -> int: return {"lampe": 6, "cont_rot": 6, "sandsack": 6, "marmor": 9, "blume": 4, "farn": 4}.get(LEUTE[k].wunsch, 1)

func anheuern(k: String) -> bool:
	if da.has(k): return false
	if da.size() >= betten(): Bus.toast.emit("Kein Bett frei. Bau den Schlafraum oder stell Betten ins Versteck", "bett"); return false
	if not game.zahle(LEUTE[k].preis, LEUTE[k].name): return false
	da[k] = {"laune": 65.0, "xp": 0, "job": "wache", "weh": 0.0}; if is_instance_valid(knoten.get(k)): knoten[k].queue_free()
	knoten.erase(k); Sfx.play("fanfare", .6); game.hud.kapitel(LEUTE[k].name, "%s ist jetzt in deiner Crew" % LEUTE[k].rolle); Bus.quest_event.emit("crew", 1); game.reich.ruhm(40, ""); return true
func rauswurf(k: String) -> void:
	da.erase(k)
	if is_instance_valid(knoten.get(k)): knoten[k].queue_free()
func stimmung(n: float) -> void: for k: String in da: da[k].laune = clampf(da[k].laune + n, 0, 100)
func wechsel(k: String) -> void:
	var e: Dictionary = da[k]
	if e.job == "tour": Bus.toast.emit("Ist gerade mit einer Lieferung unterwegs", "transporter"); return
	if e.job == "mit": e.job = "wache"
	elif mit().size() >= 2: Bus.toast.emit("Höchstens zwei kommen mit, sonst fällt ihr auf", "weste"); return
	else: e.job = "mit"
	if is_instance_valid(knoten.get(k)): knoten[k].queue_free(); knoten.erase(k)
	Sfx.play("hallo")

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_t -= dt; _min += dt; _rett -= dt
	for k: String in da: if da[k].weh > 0: da[k].weh -= dt; if da[k].weh <= 0: Bus.toast.emit("%s ist wieder auf den Beinen" % LEUTE[k].name, "verband")
	if _min > 60: _min = 0; _minute()
	if _t > 0: return
	_t = .6; var pp := game.player.pos()
	for k: String in LEUTE:
		var n: Variant = knoten.get(k)
		if n != null and (not is_instance_valid(n) or n.is_queued_for_deletion()): knoten.erase(k); n = null
		if n and n.tot >= 0:
			knoten.erase(k)
			if da.has(k): da[k].weh = 120.0; da[k].laune -= 8; Bus.toast.emit("%s ist verletzt und fällt zwei Minuten aus" % LEUTE[k].name, "verband")
			continue
		var soll := Vector3.INF; var e: Dictionary = da.get(k, {})
		if e.is_empty(): soll = ort(k) if frei(k) else Vector3.INF
		elif e.weh > 0 or e.job == "tour": soll = Vector3.INF
		elif e.job == "mit": soll = pp if game.player.riding == null else Vector3.INF
		else: soll = platz(k)
		if n:
			if soll == Vector3.INF or e.get("job", "") != "mit" and n.body.pos.distance_to(pp) > 75: n.queue_free(); knoten.erase(k)
			elif e.get("job", "") == "mit" and n.body.pos.distance_to(pp) > 34: _hin(n, pp)
			continue
		if soll == Vector3.INF or soll.distance_to(pp) > 62 or not game.world.is_loaded(floori(soll.x), floori(soll.z)): continue
		var at := soll
		if e.get("job", "") == "mit": at = _neben(pp)
		elif game.world.box_hits(at, Person.HW, Person.H): at = _neben(at)
		if at == Vector3.INF: continue
		var m := Person.make(game, at, LEUTE[k].name, LEUTE[k].look); m.set_meta("crew", k); m.hp = LEUTE[k].hp; m.maxhp = m.hp; m.gun = LEUTE[k].gun if da.has(k) else ""; m.figur_nr = LEUTE.keys().find(k) % 3
		m.job = "freund" if da.has(k) else "stehen"; m.home = at if e.get("job", "") != "mit" else Vector3.ZERO; game.people.add_child(m); knoten[k] = m
func _hin(n: Person, p: Vector3) -> void: var q := _neben(p); if q != Vector3.INF: n.body.pos = q; n.body.vel = Vector3.ZERO
func _neben(p: Vector3) -> Vector3:
	for i in 14: var a := randf() * TAU; var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(1.6, 3.4) + Vector3(0, .05, 0); if not game.world.box_hits(q, Person.HW, Person.H) and game.world.solid(floori(q.x), floori(q.y - .3), floori(q.z)): return q
	return Vector3.INF
## Zwei stehen oben am Eingang, der Rest wohnt unten
func platz(k: String) -> Vector3:
	var i := da.keys().find(k); var a: Array[Vector3] = [Vector3(28.5, 25.02, 20.4), Vector3(18.5, 16.02, 18.5), Vector3(22.5, 16.02, 14.6), Vector3(16.5, 16.02, 13.6), Vector3(26.5, 16.02, 17.5), Vector3(24.5, 25.02, 18.5), Vector3(14.6, 16.02, 17.5), Vector3(20.5, 16.02, 14.5), Vector3(24.5, 16.02, 15.5)]; return a[i % a.size()]

func _minute() -> void:
	if da.is_empty(): return
	var l := da.size() * LOHN; var ok := game.money >= l
	if ok: game.money -= l
	else: Bus.toast.emit("Du kannst deine Crew nicht bezahlen. Die Laune sinkt", "bargeld")
	for k: String in da.keys():
		var e: Dictionary = da[k]; var z := 45.0 + (25.0 if wunsch(k) >= braucht(k) else -12.0) + (10.0 if ok else -40.0) + (15.0 if da.keys().find(k) < betten() else -30.0) + (6.0 if game.versteck.fertig.has("schlaf") else 0.0); e.laune = move_toward(e.laune, clampf(z, 0, 100), 7); e.xp += 1
		if e.laune < 22 and e.laune >= 15: Bus.toast.emit("%s ist sauer: %s" % [LEUTE[k].name, LEUTE[k].macke], "bett")
		elif e.laune < 8:
			rauswurf(k); game.hud.kapitel("%s ist weg" % LEUTE[k].name, "Kein Bett, kein Lohn oder schlechte Stimmung"); game.post(LEUTE[k].name, "Ich packe aus. Fragt mich, wo der Tresor steht.")
			if randf() < .6: game.versteck.naechster = minf(game.versteck.naechster, 25); game.versteck.gewonnen += 1

## Rettung statt Klinik
func rettet() -> bool:
	if not hat("doc") or _rett > 0: return false
	_rett = 300; Bus.toast.emit("Doc Pflaster holt dich zurück", "verband"); Sfx.play("auftrag"); return true
func einsteigen() -> void: for k: String in mit(): if is_instance_valid(knoten.get(k)): knoten[k].queue_free(); knoten.erase(k)

func reden(m: Person) -> void:
	var k: String = m.get_meta("crew"); var e: Dictionary = LEUTE[k]
	if not da.has(k):
		if m.get_meta("gefragt", false):
			if anheuern(k): Bus.say.emit(e.name, "Na dann. Wo ist mein Bett?", e.look)
			return
		m.set_meta("gefragt", true); Bus.say.emit(e.name, "%s  (Nochmal ansprechen: anheuern für %s $. %s: %s)" % [e.hallo, Hud.tsd(e.preis), e.rolle, e.kann], e.look); return
	var l: float = da[k].laune; Bus.say.emit(e.name, ("Läuft, Boss. Läuft richtig gut." if l > 70 else "Ganz okay hier. " + e.macke + "." if l > 35 else "Ich überleg mir das noch mal. " + e.macke + "."), e.look)
func save() -> Dictionary: return {"da": da, "z": zaehl}
func laden(d: Dictionary) -> void:
	da = d.da; zaehl = d.z
	for e: Dictionary in da.values(): if e.job == "tour": e.job = "wache"
