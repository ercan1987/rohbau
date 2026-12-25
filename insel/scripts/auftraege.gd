class_name Auftraege
extends RefCounted
## Geschichte, Bewohner, Wünsche und Erfolge. nr zählt die Aufträge
var g: Spiel
var nr := 0
var rita: Kiesel
var ole: Kiesel
var asch: Kiesel
var bruno: Kiesel
var nuri: Kiesel
var trocken := false
var boot_t := -1.0
var fest := -1.0
var besucht := {}
var stand := {}                   # Erfolg -> Fortschritt
var _km := 0.0
var _red := 4.0
const FREI := 19
const NACHBARN := [["Kiri", "7fc7e8", "brille", .85, Vector2(-3.5, 9.5), Welt.GLAS, "Ich hätte gern ein Haus mit Glas zum Rausschauen."], ["Bo", "8fcf7a", "blume", .75, Vector2(-6.5, 3.5), Welt.MOOS, "Mein Haus soll grün und moosig sein!"], ["Mina", "e8a0d0", "zopf", .7, Vector2(6, -11.5), Welt.KERAMIK, "Ich will eine glänzende Kugel aus Keramik!"]]
const ERFOLGE := [["misch", "Mixmeister", "Entdecke alle 12 Mischungen", 12], ["hoch", "Flummi", "Spring 9 Meter hoch", 9], ["rutsch", "Rutschpartie", "Rutsch 15 Meter auf Seife", 15], ["tempo", "Bleifuß", "Fahr 60 km/h mit dem Mischer", 60], ["turm", "Himmelhoch", "Bau 18 Meter über dem Meer", 18], ["grab", "Maulwurf", "Saug 8000 Liter Erde auf", 8000], ["haus", "Gute Nachbarn", "Gib allen Bewohnern ein Haus", 6], ["insel", "Inselhüpfer", "Besuch alle 5 Inseln", 5], ["schaf", "Schäfer", "Sammle 10 Wolkenwatten", 10], ["deko", "Wohnzauber", "Stell 12 Möbel auf", 12]]
const REDEN := {"Rita": ["Ecken? Kenn ich nicht mehr.", "Früher war hier alles Beton und Papierkram.", "Der Mischer mag dich.", "Zwei Zutaten, eine Überraschung!"], "Ole": ["Die Möwen klauen mir die Fritten.", "Heute beißen sie. Also die Fische.", "Mein Kahn hat keine Bremse. Nur Hoffnung."], "Frau Asch": ["Warme Füße, gute Laune.", "Der Vulkan schnarcht. Hörst du?", "Keramik hält alles aus. Sogar mich."], "Bruno": ["Honig ist der bessere Kleber.", "Auf Turbolack schafft der Mischer sechzig Sachen!", "Psst, die Bienen schlafen."], "Nuri": ["Von hier oben sieht alles rund aus.", "Wolkenschafe zählen macht munter.", "Spring! Ist doch nur Luft."], "Kiri": ["Hast du schon unter Wasser geschaut?", "Glas ist langsamer Regen, sagt man."], "Bo": ["Ich gieße mein Haus.", "Moos muss man streicheln."], "Mina": ["Glänzt es? Es glänzt!", "Ich poliere bis zum Mond."]}

func text() -> Dictionary:
	var h := g.hand(); var spr := "Sprühen" if h else "links"
	match nr:
		0: return _t("Rita", "Hallo! Saug mal Erde auf.", "Ziel auf den Boden, halt Saugen" if h else "Ziel auf den Boden, halt die rechte Maustaste", minf(1, g.roh() / 150.0))
		1: return _t("Rita", "Und jetzt sprüh sie wieder raus!", "Halt Sprühen und schau umher" if h else "Halt die linke Maustaste und schau umher", minf(1, g.gebaut / 60.0))
		2: return _t("Rita", "Der Betonmischer geht noch. Misch Sand und Stein!", "Lila Fels ist Stein, am Strand liegt Sand. Dann ab zum Mischer", -1.0, g.de.mischer.position + Vector3(0, 3.4, 0))
		3: return _t("Rita", "Ich hab kein Dach! Bau eine Kuppel um mich.", "Form Kuppel: Ziel auf Rita, halt %s, lass los" % spr, -1.0, _k(rita))
		4: return _t("Rita", "Hilfe, ich komm nicht mehr raus!", "Saug eine Tür in die Kuppel", -1.0, _k(rita))
		5: return _t("Rita", "Huch, dunkel. Mach mir Licht!", "Leuchtpilz und Stein mischen, dann bei Rita sprühen", minf(1, g.menge(rita.position, 6.0, Welt.LEUCHT) / 60.0), _k(rita))
		6: return _t("Ole", "He! Hier drüben! Bau eine Brücke zu mir!", "Form Brücke: Stell dich ans Ufer, halt %s, ziel hinüber, lass los" % spr, -1.0, _k(ole))
		7: return _t("Ole", "Hol die Antenne vom Pilzfelsen, dann funk ich ein Boot.", "Gummi aus Lehm und Blubberbeere federt dich hoch. Oder bau dir einen Weg", -1.0, g.de.antenne.position + Vector3(0, 1.5, 0))
		8: return _t("Ole", "Boot ist unterwegs! Schau aufs Meer.", "Neue Nachbarn kommen", -1.0, g.de.boot.position + Vector3(0, 3, 0))
		9: return _t("Rita", "Der Mischer kann sogar fahren! Wo ist bloß der Schlüssel?", "Er liegt in der Höhle im Berg", -1.0, g.de.schluessel.position + Vector3(0, .8, 0))
		10: return _t("Rita", "Steig ein und dreh eine Runde!", "Die Werkstatt fährt mit. Bau dir ruhig eine Rampe" if g.sp.faehrt else "Geh zum Mischer und %s" % ("tipp auf Einsteigen" if h else "drück F"), minf(1, _km / 70.0), null if g.sp.faehrt else g.de.mischer.position + Vector3(0, 3.4, 0))
		11: return _wunsch()
		12: return _t(_wer_hat().name_, "So schön hier! Nur so leer. Stell mir zwei Möbel rein.", "Form Möbel: noch mal antippen wechselt das Möbelstück" if h else "Form Möbel (Taste 5): noch mal drücken wechselt das Möbelstück", minf(1, _moebel(_wer_hat().position) / 2.0), _k(_wer_hat()))
		13: return _t("Ole", "SOS von der Vulkaninsel! Nimm meinen Kahn.", "Der Kahn liegt an Oles Insel. Einsteigen und losfahren", -1.0, _k(asch) if g.sp.faehrt == g.de.kahn or besucht.has(1) else g.de.kahn.position + Vector3(0, 2, 0))
		14: return _t("Frau Asch", "Der Vulkan leckt! Stopf das Loch, schnell!", "Nur Keramik hält der Hitze stand: Lehm und Glutstein. Glut wächst hier überall", minf(1, g.menge(g.de.leck, 1.6, Welt.KERAMIK) / 32.0), g.de.leck + Vector3(0, 1.5, 0))
		15: return _t("Bruno", "Ich seh vor lauter Pilzen nichts. Bau mir einen Turm!", "Bruno wohnt auf der Pilzinsel. Form Turm: halten, bis er hoch genug ist", minf(1, _turm(bruno.position) / 6.0), _k(bruno))
		16: return _t("Nuri", "Hallooo! Hier oben! Besucht mich mal jemand?", "Kletterhonig (Honig, Lehm) macht Wände zu Leitern. Wolkenwatte (Watte, Beere) lässt dich schweben", -1.0, _k(nuri))
		17: return _t("Nuri", "Sprüh mir einen Regenbogen, dann finden alle zum Fest!", "Regenbogen: Wolkenwatte vom Schaf und Leuchtpilz mischen", minf(1, g.menge(nuri.position, 7.0, Welt.REGEN) / 60.0), _k(nuri))
		18: return _t("Rita", "Das große Fest! Alle warten auf dich!", "Komm zu Rita auf die Hauptinsel", -1.0, _k(rita))
	for x in g.leute: if x.wunsch and not x.hat_haus: return _wunsch()
	var o: Array = []; for e: Array in ERFOLGE: if stand.get(e[0], 0) < e[3]: o = e; break
	if o: return _t("Rita", "Erfolg: " + str(o[1]), str(o[2]) + " (%d von %d)" % [stand.get(o[0], 0), o[3]], minf(1, float(stand.get(o[0], 0)) / o[3]))
	return _t("Rita", "Alles geschafft! Die Welt gehört dir.", "Bau, was du willst", -1.0)
func _t(wer: String, t: String, tipp: String, k: float, ort: Variant = null) -> Dictionary:
	var o := {"wer": wer, "t": t, "tipp": tipp, "k": k}
	if ort != null: o.ort = ort
	return o
func _k(x: Kiesel) -> Vector3: return x.position + Vector3(0, 2, 0)
func _wer_hat() -> Kiesel:
	for x in g.leute: if x.hat_haus and x.wunsch: return x
	return rita
func _wunsch() -> Dictionary:
	var o: Kiesel = null
	for x in g.leute: if not x.hat_haus and x.wunsch and (o == null or x.position.distance_to(g.sp.position) < o.position.distance_to(g.sp.position)): o = x
	if o == null: return _t("Rita", "Alle haben ein Haus!", "", -1.0)
	var rez := {Welt.GLAS: "Sand und Glutstein", Welt.MOOS: "Lehm und Leuchtpilz", Welt.KERAMIK: "Lehm und Glutstein"}
	return _t(o.name_, o.wunsch.t, "Kuppel mit Tür, dazu %s (%s)" % [Welt.NAME[o.wunsch.m], rez.get(o.wunsch.m, "")], minf(1, g.menge(o.position, 5.5, o.wunsch.m) / 50.0) * .5 + (.5 if g.haus(o.position).gut else 0.0), _k(o))
func _moebel(p: Vector3) -> int: return g.de.moebel.filter(func(m: Dictionary) -> bool: return m.p.distance_to(p) < 6.0).size()
## Höchster selbst gebauter Punkt über dem Boden in der Nähe
func _turm(p: Vector3) -> float:
	var h := 0.0
	for x in range(-8, 9): for z in range(-8, 9):
		var q := p + Vector3(x, 0, z); var y := g.w.boden(q.x, q.z)
		if y - p.y > h and not g.w.stoff(Vector3(q.x, y - .1, q.z)) in [Welt.PILZROT, Welt.PILZHELL, Welt.MOOR, Welt.LEHM, Welt.STEIN, Welt.SAND]: h = y - p.y
	return h

func pruefe() -> void:
	match nr:
		0: if g.roh() >= 150: weiter("Lecker! Der Tank ist voll.")
		1: if g.gebaut >= 60: weiter("Ha! Eine Wurst! Sehr gut.")
		2: if g.entdeckt.has(Welt.BETON): frei(2, 1); g.mat = Welt.BETON; weiter("Beton! Jetzt kannst du auch Kuppeln.")
		3: var h := g.haus(rita.position); if h.dach and h.zu >= 42: weiter("Ooh. Gemütlich. Und sehr rund.")
		4: var h := g.haus(rita.position); if h.gut: rita.hat_haus = true; g.nacht_soll = 1; frei(3, -1); weiter("Frische Luft! Mein erstes Haus ohne Ecken!"); g.feier(rita.position)
		5: if g.menge(rita.position, 6.0, Welt.LEUCHT) >= 60: g.morgen = 9; frei(4, 3); weiter("Wie schön das leuchtet!"); g.feier(rita.position)
		6:
			if g.sp.steht and Vector2(g.sp.position.x - ole.position.x, g.sp.position.z - ole.position.z).length() > 8.5: trocken = true
			if g.sp.schwimmt: trocken = false
			if trocken and g.sp.position.distance_to(ole.position) < 4.5: weiter("Endlich Besuch mit trockenen Füßen!"); g.feier(ole.position)
		7: if g.sp.position.distance_to(g.de.antenne.position) < 2.0: g.de.antenne.visible = false; weiter("Ich hab die Antenne!"); g.feier(g.sp.position); boot_t = 0; g.de.boot.visible = true
		9: g.de.schluessel.visible = true; if g.sp.position.distance_to(g.de.schluessel.position - Vector3(0, .6, 0)) < 1.9: g.de.schluessel.visible = false; weiter("Der Schlüssel! Ab hinters Steuer."); Sfx.play("schluessel")
		10: if _km > 70: weiter("Du fährst ja wie ich. Super!")
		12: if _moebel(_wer_hat().position) >= 2: weiter("Jetzt ist es ein Zuhause!"); g.feier(_wer_hat().position); frei(6, -1)
		13: if g.sp.position.distance_to(asch.position) < 9: weiter("Gut, dass du da bist!")
		14:
			var k := g.menge(g.de.leck, 1.6, Welt.KERAMIK)
			if k >= 32: weiter("Dicht! Du hast die Insel gerettet!"); g.feier(asch.position); frei(7, -1)
			elif g.w.abstand(g.de.leck) < -.15 and k < 20: g.w.saug(g.de.leck, 1.3); g.hud.sage("Das schmilzt weg! Nimm Keramik."); Sfx.play("zisch"); for i in 20: g.funke(g.de.leck, Vector3(randf_range(-2, 2), randf_range(1, 4), randf_range(-2, 2)), Welt.TURBO, .9)
		15: if _turm(bruno.position) >= 6: weiter("Was für eine Aussicht! Da oben winkt ja jemand!"); g.feier(bruno.position)
		16: if g.sp.position.distance_to(nuri.position) < 6 and g.sp.position.y > 17: weiter("Besuch! Der erste seit drei Jahren!"); g.feier(nuri.position)
		17: if g.menge(nuri.position, 7.0, Welt.REGEN) >= 60: g.de.bogen.visible = true; g.nacht_soll = 0; weiter("Schau mal zum Himmel!"); g.feier(nuri.position); _zum_fest()
		18: if fest < 0 and g.sp.position.distance_to(rita.position) < 9: fest = 0; g.nacht_soll = 1; g.hud.sage("Auf die runde Welt! Hoch die Schaufeln!"); Sfx.song("fest" if g.einst.musik else "")
	if nr >= 11:
		for x in g.leute:
			if x.wunsch and not x.hat_haus and x.weg.is_empty() and g.haus(x.position).gut and g.menge(x.position, 5.5, x.wunsch.m) >= 50:
				x.hat_haus = true; g.feier(x.position); g.hud.sage(x.name_ + ": Genau so hab ich es mir gewünscht!")
				if nr == 11: frei(5, 4); weiter(x.name_ + ": Genau so hab ich es mir gewünscht!")
	# Fremde Häuser zählen auch
	for x: Kiesel in [ole, asch, bruno]: if not x.hat_haus and x.position.distance_to(g.sp.position) < 14 and g.haus(x.position).gut: x.hat_haus = true; g.feier(x.position); g.hud.sage(x.name_ + ": Für mich? Du bist ja rührend!")
	var i := g.de.insel(g.sp.position); if (g.sp.steht and Vector2(g.sp.position.x, g.sp.position.z).distance_to(Deko.INSELN[i]) < 19) and not besucht.has(i): besucht[i] = true
	erfolg("insel", besucht.size()); erfolg("haus", g.leute.filter(func(x: Kiesel) -> bool: return x.hat_haus and x != nuri).size()); erfolg("misch", g.entdeckt.size()); erfolg("deko", g.de.moebel.size())
func frei(n: int, form: int) -> void:
	if g.formen_frei >= n: return
	g.formen_frei = n; g.hud.neu_form = 4.0
	if form >= 0: g.form = form
func weiter(s: String) -> void:
	nr += 1; g.txt_t = 0; g.hud.sage(s); g.hud.neu_t = 0; Sfx.play("auftrag", -3); g.sich = 99
	for x in g.leute: if x.position.distance_to(g.sp.position) < 12: x.redet = 2.5
func erfolg(id: String, wert: float) -> void:
	if wert <= stand.get(id, 0): return
	for e: Array in ERFOLGE:
		if e[0] != id: continue
		var alt: float = stand.get(id, 0); stand[id] = minf(e[3], wert)
		if alt < e[3] and wert >= e[3]: g.hud.pokal(e[1]); Sfx.play("sieg", -5); g.sich = 99
func _zum_fest() -> void:
	var i := 0
	for x in g.leute:
		if x == rita: continue
		var a := TAU * i / 7.0 + .3; i += 1; var p := Vector2(rita.position.x + cos(a) * 3.2, rita.position.z + 5.5 + sin(a) * 2.4); x.position = Vector3(p.x, g.w.boden(p.x, p.y, rita.position.y + 6), p.y); x.heim = p; x.weg = []

func schritt(dt: float) -> void:
	if g.sp.faehrt == g.de.mischer: _km += absf(g.de.mischer.tempo) * dt; erfolg("tempo", absf(g.de.mischer.tempo) * 3.6)
	erfolg("hoch", g.sp.hoehe - g.sp.sprung_ab if g.sp.schwebe <= 0 else 0.0); erfolg("rutsch", g.sp.rutsch)
	# Plaudern
	_red -= dt
	if _red < 0:
		_red = randf_range(6, 11); var o: Kiesel = null
		for x in g.leute: if x.position.distance_to(g.sp.position) < 7 and (o == null or randf() < .5): o = x
		if o and REDEN.has(o.name_): o.satz = REDEN[o.name_].pick_random(); o.satz_t = 4.2; o.redet = 2; Sfx.play("plapper", -14, 1.5 - o.scale.x * .5)
	if boot_t >= 0:
		boot_t += dt; var k := minf(1, boot_t / 9.0); k = 1 - pow(1 - k, 2); g.de.boot.position = Vector3(lerpf(22, 5, k), g.de.boot.position.y, lerpf(64, 17.6, k)); g.de.boot.rotation.y = PI + .3
		if boot_t > 9.5: boot_t = -1; nachbarn(); nr = 9; g.hud.neu_t = 0; g.hud.sage("Drei neue Nachbarn sind da!"); Sfx.play("sieg", -4); g.sich = 99
	if fest >= 0:
		var alt := int(fest * 2.2); fest += dt
		if int(fest * 2.2) != alt:
			var p := rita.position + Vector3(randf_range(-9, 9), randf_range(9, 15), randf_range(-9, 9)); var m: int = [Welt.GUMMI, Welt.LEUCHT, Welt.KERAMIK, Welt.SEIFE, Welt.TURBO, Welt.WOLKE].pick_random(); Sfx.play("rakete", -8, randf_range(.8, 1.3))
			for i in 26: var d := Vector3(randf() - .5, randf() - .5, randf() - .5).normalized(); g.funke(p, d * randf_range(5, 7), m, 1.5)
			for x in g.leute: x.jubel = maxf(x.jubel, 1.0)
		if fest > 22: fest = -1; nr = FREI; g.nacht_soll = 0; g.txt_t = 0; g.hud.neu_t = 0; g.hud.sage("Danke fürs Bauen! Ab jetzt ist alles erlaubt."); Sfx.song("insel" if g.einst.musik else ""); g.sich = 99
func nachbarn() -> void:
	for i in 3: var e: Array = NACHBARN[i]; var x := g.mensch(e[0], e[1], e[2], e[3], Vector2(3.5 + i * 1.2, 13.2)); x.position.y = 8; x.jubel = 2; x.wunsch = {"m": e[5], "t": e[6]}; x.heim = e[4]; x.weg = [Vector2(2 + i, 11), e[4]]
