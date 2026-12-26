class_name Versteck
extends Node3D
## Dein Hauptquartier unter dem Grundstück: Räume, Beutetresor, Geschütze, Fallen, Überfälle und Razzien.
const RAEUME := {
	"halle": {"name": "Versteck mit Halle", "preis": 1800, "ab": "", "text": "Einstieg, Planungstisch, erster Beutetresor, ein Bett", "k": "planungstisch"},
	"schlaf": {"name": "Schlafraum", "preis": 900, "ab": "halle", "text": "Vier Betten für deine Crew", "k": "bett"},
	"waffen": {"name": "Waffenkammer", "preis": 1500, "ab": "halle", "text": "Schrank füllt Munition und Weste auf", "k": "waffenschrank"},
	"wehr": {"name": "Verteidigung", "preis": 3500, "ab": "halle", "text": "Drei Geschütze, Stacheln, Sandsäcke", "k": "geschuetz"},
	"tunnel": {"name": "Fluchttunnel", "preis": 1200, "ab": "waffen", "text": "Geheimtür zum alten Kanal", "k": "geheimregal"},
	"tiefe": {"name": "Lager und Käseschmiede", "preis": 5200, "ab": "halle", "text": "Zweites Untergeschoss für den Schmuggel", "k": "fabrik"},
	"panzer": {"name": "Panzerkammer", "preis": 9000, "ab": "tiefe", "text": "Wände, die niemand einreißt. Hier ist Beute sicher", "k": "bunker"}}
const FUNK := {"beutetresor": 89, "waffenschrank": 90, "bett": 91, "planungstisch": 92, "geschuetz": 93, "stachel": 96, "lager": 97, "fabrik": 98, "tunneltor": 99, "generator": 100}
const SACK := 2000
var game: Main
var fertig: Dictionary = {}            # Raum -> true
var teile: Dictionary = {}             # Block-Schlüssel -> {Zelle: true}
var beute := 0                         # Wert im Tresor, wird nach und nach gewaschen
var verdacht := 0.0                    # 0..100, bei 100 kommt die Razzia
var naechster := 420.0                 # Sekunden bis zum nächsten Überfall
var raub: Dictionary = {}              # laufender Überfall
var feld: Wegfeld = null
var _feld2: Wegfeld = null            # wird im Hintergrund neu gerechnet, wenn Wände fallen
var gewonnen := 0
var _t := 0.0
var _w := 0.0
var _kuehl: Dictionary = {}            # Geschütz -> Abklingzeit
var _stich: Dictionary = {}
var _rest := 0.0
var _schaden: Array = []               # im Überfall zerstörte Blöcke, Bruno baut sie wieder auf
var _schrank := 0.0
var _neu := false

func _ready() -> void:
	for k: String in FUNK: teile[k] = {}
	Bus.block_changed.connect(_block)
func _block(v: Vector3i, alt: int, neu: int) -> void:
	for k: String in FUNK: if FUNK[k] == alt: teile[k].erase(v)
	for k: String in FUNK: if FUNK[k] == neu: teile[k][v] = true
	if raub.size():
		if alt != 0 and neu == 0 and game.world.placed.has(v): _schaden.append([v, alt])
		if absi(v.y - 20) < 14 and DB.solid[alt] != DB.solid[neu]: _neu = true
func da() -> bool: return teile.beutetresor.size() > 0
func mitte() -> Vector3: return Vector3(tresor()) + Vector3(.5, 0, .5) if da() else Karte.HEIM
func tresor() -> Vector3i:
	var b := Vector3i(0, -99, 0)
	for v: Vector3i in teile.beutetresor: if b.y < 0 or v.y < b.y: b = v
	return b
func platz() -> int: return 30000 + (120000 if fertig.has("panzer") else 0)
func staerke() -> int: return teile.geschuetz.size() * 3 + mini(teile.stachel.size(), 12) / 3 + game.crew.wachen() * 4 + (4 if fertig.has("panzer") else 0)

# ---------- Räume ----------
var _b: Array = []
func _f(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, k: String) -> void:
	var id := DB.id(k) if k != "" else 0
	for y in range(y0, y1 + 1): for x in range(x0, x1 + 1): for z in range(z0, z1 + 1): _b.append([Vector3i(x, y, z), id])
## Raum mit Schale: außen Wand, innen Luft
func _r(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, wand: String, boden: String) -> void: _f(x0, y0, z0, x1, y1, z1, wand); _f(x0 + 1, y0, z0 + 1, x1 - 1, y0, z1 - 1, boden); _f(x0 + 1, y0 + 1, z0 + 1, x1 - 1, y1 - 1, z1 - 1, "")
func _p(x: int, y: int, z: int, k: String) -> void: _b.append([Vector3i(x, y, z), DB.id(k) if k != "" else 0])
func raum_bauen(k: String) -> void:
	var e: Dictionary = RAEUME[k]
	if fertig.has(k): return
	if e.ab != "" and not fertig.has(e.ab) or game.plan.bau.size(): Bus.toast.emit("Der letzte Bau läuft noch" if game.plan.bau.size() else "Bau zuerst: %s" % RAEUME[e.ab].name, "werkbank"); return
	if not game.zahle(preis(k), e.name): return
	_b = []
	match k:
		"halle":
			_r(12, 15, 12, 30, 20, 20, "ziegel", "beton"); _f(13, 20, 13, 29, 20, 19, "beton"); _f(13, 16, 12, 29, 16, 12, "holz"); _f(12, 16, 13, 12, 16, 19, "holz"); _f(27, 15, 21, 29, 19, 26, "beton_dunkel"); _f(28, 16, 20, 28, 18, 24, ""); _f(28, 15, 20, 28, 15, 24, "beton")
			_f(28, 19, 24, 28, 25, 24, ""); _f(28, 16, 25, 28, 26, 25, "geruest"); _f(26, 24, 22, 30, 24, 26, "beton"); _f(28, 24, 24, 28, 24, 24, ""); _f(26, 25, 22, 30, 27, 26, "wellblech"); _f(27, 25, 23, 29, 27, 24, ""); _f(28, 25, 22, 28, 26, 22, ""); _f(26, 28, 22, 30, 28, 26, "wellblech"); _p(28, 27, 22, "neon_gelb"); _p(27, 28, 23, "lampe")
			_f(28, 16, 20, 28, 17, 20, "stahltuer"); _p(20, 16, 16, "planungstisch"); _p(21, 16, 16, "planungstisch"); _p(13, 16, 13, "beutetresor"); _p(13, 16, 19, "bett"); _p(29, 16, 13, "werkbank"); _f(23, 16, 13, 26, 16, 13, "polster"); _f(12, 18, 14, 12, 18, 18, "neon_pink"); _f(16, 15, 15, 24, 15, 17, "teppich")
			for q: Array in [[14, 14], [14, 18], [18, 16], [22, 16], [26, 14], [26, 18], [28, 22]]: _p(q[0], 20 if q[1] < 20 else 19, q[1], "lampe")
		"schlaf": _r(12, 15, 21, 20, 20, 29, "ziegel", "parkett"); _f(13, 20, 22, 19, 20, 28, "beton"); _f(16, 16, 20, 16, 17, 21, ""); for z in [23, 25, 27]: _p(13, 16, z, "bett"); _p(19, 16, 27, "bett"); _p(16, 20, 23, "lampe"); _p(16, 20, 27, "lampe"); _p(13, 20, 25, "lampe"); _f(15, 16, 28, 17, 16, 28, "polster"); _p(13, 18, 28, "neon_cyan"); _f(18, 16, 28, 18, 17, 28, "holz")
		"waffen": _r(21, 15, 21, 26, 20, 27, "beton_dunkel", "stahl"); _f(23, 16, 20, 23, 17, 21, ""); _p(22, 16, 26, "waffenschrank"); _p(23, 16, 26, "waffenschrank"); _p(25, 16, 24, "werkbank"); _p(23, 20, 23, "lampe"); _p(24, 20, 25, "lampe"); _f(25, 16, 22, 25, 16, 22, "sandsack")
		"wehr": _p(28, 29, 24, "geschuetz"); _p(13, 25, 30, "sandsack"); _p(24, 25, 13, "sandsack"); _p(24, 26, 13, "geschuetz"); _p(23, 16, 18, "sandsack") ; _p(23, 17, 18, "geschuetz"); _f(28, 16, 21, 28, 16, 22, "stachel"); for x in [25, 26, 30]: _p(x, 25, 20, "sandsack"); _f(27, 25, 21, 29, 25, 21, "stachel")
		"tunnel": _f(23, 15, 27, 25, 20, 35, "beton_dunkel"); _f(24, 16, 27, 24, 18, 31, ""); _f(24, 17, 32, 24, 19, 36, ""); _f(24, 16, 32, 24, 16, 36, "beton"); _f(24, 16, 27, 24, 17, 27, "geheimregal"); _p(24, 19, 30, "lampe"); _p(24, 20, 34, "neon_gelb")
		"tiefe": _r(12, 8, 12, 30, 13, 20, "beton_dunkel", "beton"); _f(25, 13, 18, 25, 15, 18, ""); _f(26, 9, 18, 26, 15, 18, "geruest"); _f(24, 15, 18, 24, 15, 18, "beton"); _f(14, 9, 13, 17, 9, 13, "lager"); _p(14, 10, 13, "ware"); _p(16, 10, 13, "ware"); _p(20, 9, 13, "fabrik"); _p(22, 9, 13, "fabrik"); _p(28, 9, 14, "tunneltor"); for x in [14, 18, 22, 26, 29]: _p(x, 13, 16, "lampe"); _f(13, 9, 20, 24, 9, 20, "wellblech")
		"panzer": _r(12, 8, 21, 22, 13, 29, "bunker", "marmor_schwarz"); _f(17, 9, 20, 17, 10, 21, "stahltuer"); _p(17, 9, 28, "beutetresor"); _p(14, 9, 26, "sandsack"); _p(14, 10, 26, "geschuetz"); _p(15, 13, 25, "lampe"); _p(19, 13, 25, "lampe"); for x in [13, 21]: _p(x, 9, 28, "gold"); _f(17, 9, 22, 17, 9, 22, "stachel")
	fertig[k] = true; game.plan.bau.append_array(_b); game.plan._fertig = {"k": "raum_" + k, "kern": Vector3i(0, -99, 0), "mitte": Vector3(20, 18, 18)}; Bus.toast.emit("%s wird unter deinem Grundstück gebaut" % e.name, e.k); Sfx.play("kiste"); game.reich.ruhm(25, "")
func preis(k: String) -> int: return int(RAEUME[k].preis * (.8 if game.crew.hat("bau") else 1.0))

# ---------- Beute ----------
func abliefern() -> void:
	var n := game.player.inv.count(DB.id("beutesack")); var s := game.player.inv.count(DB.id("schmuck"))
	if n + s == 0: Bus.toast.emit("%s $ liegen im Tresor. Der Hehler wäscht davon laufend etwas" % Hud.tsd(beute), "beutetresor"); return
	game.player.inv.take(DB.id("beutesack"), n); game.player.inv.take(DB.id("schmuck"), s); var g := mini(n * SACK + s * 450, maxi(0, platz() - beute)); beute += g; Sfx.play("kasse"); game.hud.plus("+%s $ Beute im Tresor" % Hud.tsd(g), Color("ffd35a")); Bus.quest_event.emit("beute", maxi(1, n)); game.coups.abgeliefert(n)
	if g < n * SACK + s * 450: Bus.toast.emit("Der Tresor ist voll. Eine Panzerkammer fasst viel mehr", "beutetresor")
func schrank() -> void:
	if _schrank > 0: Bus.toast.emit("Der Schrank wird aufgefüllt: noch %d s" % ceili(_schrank), "waffenschrank"); return
	_schrank = 90; game.player.panzer = 100; game.give(DB.id("munition"), 60); game.give(DB.id("schrot"), 12); game.give(DB.id("granate"), 1); Sfx.play("nachladen")
func schmieren() -> void: if game.zahle(schmiergeld(), "Kommissar"): verdacht = maxf(0, verdacht - 60); Bus.toast.emit("Der Kommissar hat plötzlich gar nichts mehr gesehen", "bargeld")
func schmiergeld() -> int: return 600 + int(verdacht * 25)

# ---------- Türen ----------
func tuer(v: Vector3i) -> void:
	# Fremde Stahltüren sind abgeschlossen: Dienstausweis, Hackerin oder Dietrich
	if not game.world.placed.has(v) and game.world.gv(v) == 94 and v.y > 0:
		var pl := game.player
		if game.coups.weg == "verkleidung" and pl.outfit == 7: Bus.toast.emit("Der Dienstausweis passt", "schluessel")
		elif game.crew.hat("hack"): Bus.toast.emit("Birgit hat die Tür für dich geöffnet", "server")
		elif pl.inv.take(DB.id("dietrich"), 1): Bus.toast.emit("Der Dietrich hat geklickt", "dietrich"); game.coups.krach_leise()
		else: Bus.toast.emit("Abgeschlossen. Ein Dietrich hilft, oder etwas Lautes", "dietrich"); Sfx.play("klick"); return
	var id := game.world.gv(v); var neu: int = {94: 95, 95: 94, 101: 102, 102: 101}[id]
	for d in [0, 1, -1]: if game.world.gv(v + Vector3i(0, d, 0)) == id: game.world.set_block(v + Vector3i(0, d, 0), neu, true, true)
	Sfx.at("klick" if id < 100 else "setz_holz", Vector3(v), 1); _offen[v] = 4.0 if neu in [95, 102] else 0.0
var _offen: Dictionary = {}

# ---------- Takt ----------
func _process(dt: float) -> void:
	if not game.laeuft(): return
	_schrank -= dt
	for v: Vector3i in _offen.keys():
		_offen[v] -= dt
		if _offen[v] <= 0:
			var frei := (Vector3(v) + Vector3(.5, 0, .5)).distance_to(game.player.pos()) > 1.6 and not game.people.all().any(func(m: Person) -> bool: return m.body.pos.distance_to(Vector3(v) + Vector3(.5, 0, .5)) < 1.3)
			if frei: var id := game.world.gv(v); _offen.erase(v); if id in [95, 102]: tuer(v); _offen.erase(v)
	var us := 2500 if not game.touch.on else 1500
	if feld and not feld.fertig: feld.rechne(us)
	elif _feld2 and _feld2.rechne(us): feld = _feld2; _feld2 = null
	_geschuetze(dt); _w += dt
	if _w > 5:
		# Waschen: ein Zwölftel der Rate je fünf Sekunden
		var g := mini(beute, int(waschrate() / 12.0 + _rest)); _w = 0
		if g > 0: beute -= g; game.money += g; game.reich.seit += g; game.hud.zufluss(g)
		var q := 0.0; for b: Dictionary in game.reich.betriebe.values(): if b.k == "drucker": q += .5
		verdacht = clampf(verdacht + q + (.25 if fertig.has("tiefe") and game.schmuggel_aktiv() else 0.0) - .12, 0, 100)
	_t -= dt
	if _t > 0: return
	_t = .3; _stacheln()
	if raub.size(): _raub_lauf(.3); return
	if not da() or game.story.idx < game.story.schritt("raid_ok"): return
	if game.coups.phase > 1 or game.police.stars > 2: return
	if verdacht >= 100: verdacht = 20; ueberfall("polizei", 45); return
	if beute > 3000: naechster -= .3 * (1.0 + beute / 60000.0)
	if naechster <= 0: var g: Array = Gangs.WER.keys().filter(func(v: String) -> bool: return not game.krieg_freund(v)); naechster = randf_range(420, 660); if g.size(): ueberfall(g.pick_random(), 35)
func waschrate() -> int: return 900 + (900 if game.crew.hat("hehler") else 0) + game.reich.betriebe.size() * 150

func ueberfall(wer: String, vorlauf: float) -> void:
	if not da(): return
	var pd := game.player.pos().distance_to(mitte()); var stufe := 1 + gewonnen + beute / 15000; var n := clampi(3 + stufe, 4, 9 if game.quality.folk > .6 else 6)
	if pd > 190:
		# Zu weit weg: Deine Leute regeln das, je nach Verteidigung
		var ab := staerke() * randf_range(.7, 1.3) >= n * 1.5; var weg := 0 if ab else int(beute * .25); beute -= weg; Bus.toast.emit("Deine Leute haben einen Überfall auf das Versteck abgewehrt" if ab else "Überfall auf dein Versteck: %s $ Beute weg. Mehr Geschütze und Wachen helfen" % Hud.tsd(weg), "beutetresor"); if ab: gewonnen += 1; game.reich.ruhm(40, "")
		return
	for v: String in game.krieg.bund: if v != wer and pd < 60: for m: Person in game.krieg._truppe(v, Vector3(20, 25, 20), 2, 6, 12): m.job = "freund"; m.home = m.body.pos; m.sagt("Wir sind auf deiner Seite!", 4)
	raub = {"wer": wer, "n": n, "vor": vorlauf, "leute": [], "getan": 0.0, "weg": 0, "zeit": 0.0, "wellen": 2 if stufe > 3 else 1}; _schaden.clear(); feld = Wegfeld.new(game.world, tresor()); Sfx.play("alarm", .7)
	game.hud.kapitel("Razzia!" if wer == "polizei" else "%s kommen!" % name_von(wer), "Zurück zum Versteck und den Beutetresor schützen")
func name_von(w: String) -> String: return "Die Polizei" if w == "polizei" else str(Gangs.WER[w].name)

func _raub_lauf(dt: float) -> void:
	var r := raub; r.vor -= dt
	if r.vor > 0: return
	if _neu and feld.fertig and _feld2 == null: _neu = false; _feld2 = Wegfeld.new(game.world, tresor())
	if r.leute.is_empty() or r.wellen > 1 and r.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0).size() < 2:
		if r.leute.size(): r.wellen -= 1; Bus.toast.emit("Zweite Welle!", "kamera")
		for i in r.n:
			for j in 14:
				var a := randf() * TAU; var at := Vector3(20 + cos(a) * randf_range(17, 27), Karte.Y, 18 + sin(a) * randf_range(17, 27))
				if not game.world.is_loaded(floori(at.x), floori(at.z)) or game.world.box_hits(at, Person.HW, Person.H) or not game.world.solid(floori(at.x), 24, floori(at.z)) or feld.fertig and feld.wert(Vector3i(at.floor())) >= Wegfeld.VOLL: continue
				var m: Person
				if r.wer == "polizei": m = Person.make(game, at, "Razzia", People.SWAT_LOOK); m.job = "gang"; m.gang = "polizei"; m.gun = ["pistole", "mp"].pick_random(); m.hp = 80; m.maxhp = 80; game.people.add_child(m)
				else: m = game.gangs.neu(r.wer, at); if m.gun == "raketenwerfer": m.ruesten("mp")
				m.wut = 999; m.raub = true; m.hp *= 1.0 + gewonnen * .06; m.maxhp = m.hp; r.leute.append(m); break
	r.zeit += dt; var lebt: Array = r.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0)
	if lebt.is_empty() and r.wellen <= 1: _raub_ende(true); return
	var dran := 0
	for m: Person in lebt: if m.body.pos.distance_to(mitte()) < 2.4: dran += 1; m._zielt = .4
	if dran: r.getan += dt * (.8 + dran * .2)
	else: r.getan = maxf(0, r.getan - dt * .5)
	if r.getan > 9:
		r.getan = 0; var n := int(minf(beute, maxf(beute * .3, 2500))); beute -= n; r.weg += n; Bus.toast.emit("Sie haben %s $ aus dem Tresor geholt!" % Hud.tsd(n), "beutetresor"); Sfx.play("kasse")
		if beute <= 0 or r.weg > 0 and r.zeit > 60: _raub_ende(false); return
	if r.zeit > 170: _raub_ende(r.weg == 0)

func _raub_ende(sieg: bool) -> void:
	var r := raub; raub = {}; feld = null; _feld2 = null
	for m: Variant in r.leute: if is_instance_valid(m) and m.tot < 0: m.raub = false; m.wut = 0; m.home = m.body.pos + Vector3(40, 0, 0); m.flieht = true
	if sieg: gewonnen += 1; game.earn(600 + gewonnen * 250, "Versteck verteidigt"); game.reich.ruhm(80, "Versteck verteidigt"); Sfx.play("fanfare"); Bus.quest_event.emit("raid_ok", 1); game.crew.stimmung(6)
	else: game.hud.kapitel("Überfall vorbei", "%s $ Beute verloren" % Hud.tsd(r.weg)); game.crew.stimmung(-8); Bus.quest_event.emit("raid_ok", 1)
	if _schaden.size() and game.crew.hat("bau"):
		for e: Array in _schaden: if game.world.gv(e[0]) == 0: game.plan.bau.append(e)
		game.plan._fertig = {"k": "raum_reparatur", "kern": Vector3i(0, -99, 0), "mitte": mitte()}; Bus.toast.emit("Bruno flickt alles wieder zusammen", "vorschlag")
	_schaden.clear()

## Weg eines Angreifers: an Wänden hämmert er, bis sie fallen
func raeuber(m: Person, dt: float) -> Vector3:
	var p: Vector3 = m.body.pos; m.steig = 0.0
	if p.distance_to(mitte()) < 2.0: return Vector3.ZERO
	if not feld or not feld.fertig: return m._geh(Vector3(28.5, 25, 18), 4.0, dt, 8)
	var n := feld.naechste(p)
	if n == Vector3i.MAX:
		# Sitzt in einem Hof fest: ungesehen an einer Stelle neu anfangen, von der es einen Weg gibt
		m.fest_t += dt
		if m.fest_t > 6 and p.distance_to(game.player.pos()) > 12:
			for j in 20:
				var a := randf() * TAU; var at := Vector3(20 + cos(a) * 20, Karte.Y, 18 + sin(a) * 20)
				if feld.wert(Vector3i(at.floor())) < Wegfeld.VOLL and not game.world.box_hits(at, Person.HW, Person.H) and at.distance_to(game.player.pos()) > 12: m.fest_t = 0; m.body.pos = at; m.body.vel = Vector3.ZERO; return Vector3.ZERO
		return m._geh(Vector3(28.5, 25, 18), 4.0, dt, 2)
	var z := Vector3(n) + Vector3(.5, 0, .5); var to := z - p; to.y = 0
	for h in [0, 1]:
		var c := n + Vector3i(0, h, 0); var id := game.world.gv(c)
		if DB.solid[id] == 1:
			m._dreh(z, dt); m._zielt = .3; m.hacken += dt * (1.6 if raub.get("wer", "") == "polizei" else 1.0)
			if fmod(m.hacken, .6) < dt: Sfx.at("hieb_" + str(DB.blocks[id].snd), Vector3(c), .8); game.fx.chips(Vector3(c) + Vector3.ONE * .5, id, 3)
			if m.hacken > 1.0 + DB.hard[id] * .9: m.hacken = 0; game.world.set_block(c, 0, false); game.fx.chips(Vector3(c) + Vector3.ONE * .5, id, 12); Sfx.at("weg_" + str(DB.blocks[id].snd), Vector3(c), 1)
			return Vector3.ZERO
	# Hängt jemand an einer Ecke: erst zur Mitte der eigenen Zelle, notfalls einen Schritt weiterhelfen
	if p.distance_to(m.fest_ort) > .25: m.fest_ort = p; m.fest_t = 0.0
	else: m.fest_t += dt
	if m.fest_t > 3.0:
		m.fest_t = 0.0; var q := z + Vector3(0, .05, 0)
		if not game.world.box_hits(q, Person.HW, Person.H): m.body.pos = q; m.body.vel = Vector3.ZERO; return Vector3.ZERO
	elif m.fest_t > .7: var mi := Vector3(floorf(p.x) + .5, p.y, floorf(p.z) + .5) - p; if mi.length() > .06: return mi.normalized() * 1.6
	if n.x == floori(p.x) and n.z == floori(p.z): m.steig = 3.2 if n.y > p.y else -3.4; return to.limit_length(1) * 3
	if n.y > p.y + .4 and feld.leiter(Vector3i(p.floor())): m.steig = 3.2
	m._dreh(z, dt); return to.normalized() * 4.0

# ---------- Geschütze und Fallen ----------
func _geschuetze(dt: float) -> void:
	for v: Vector3i in teile.geschuetz:
		_kuehl[v] = _kuehl.get(v, 0.0) - dt
		if _kuehl[v] > 0: continue
		_kuehl[v] = .5; var from := Vector3(v) + Vector3(.5, .9, .5); var best: Person = null; var bd := 18.0
		if from.distance_to(game.player.pos()) > 90: continue
		for m: Person in game.people.all():
			if m.tot >= 0 or m.job == "freund" or not m.feindlich(): continue
			var d: float = m.body.pos.distance_to(from); if d < bd and game.world.sees(from + (m.body.pos + Vector3(0, 1, 0) - from as Vector3).normalized() * .8, m.body.pos + Vector3(0, 1.1, 0)): bd = d; best = m
		if best: _kuehl[v] = .16; var z := (best.body.pos + Vector3(0, 1.05, 0) - from as Vector3).normalized(); game.kampf.schuss(from + z * .8, z, DB.items[DB.id("mp")].gun, self, .03, .8)
func _stacheln() -> void:
	if teile.stachel.is_empty(): return
	for m: Person in game.people.all():
		if m.tot >= 0 or not m.feindlich(): continue
		var c := Vector3i((m.body.pos + Vector3(0, .2, 0)).floor())
		if teile.stachel.has(c): m.treffer(9, m.body.pos + Vector3(0, -1, 0), self, 0); m.body.vel *= .2; _stich[c] = _stich.get(c, 0) + 1; if _stich[c] > 14: _stich.erase(c); game.world.set_block(c, 0, false)

func zeile() -> String:
	if raub.is_empty(): return ""
	if raub.vor > 0: return "%s in %d s an deinem Versteck" % [name_von(raub.wer), ceili(raub.vor)]
	var n: int = raub.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0).size(); return "Überfall: noch %d Angreifer" % n + (", sie sind am Tresor!" if raub.getan > .5 else "")
func save() -> Dictionary: return {"f": fertig, "t": teile, "b": beute, "v": verdacht, "n": naechster, "g": gewonnen}
func laden(d: Dictionary) -> void:
	fertig = d.f; beute = d.b; verdacht = d.v; naechster = d.n; gewonnen = d.g
	for k: String in d.t: if teile.has(k): teile[k] = d.t[k]
