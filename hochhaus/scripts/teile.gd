class_name Teile
extends RefCounted
## Alle Fundstücke: Umriss (gegen den Uhrzeigersinn, Meter), Gewicht, Bewohner und Vorlieben.
## Neues Teil: Eintrag in D, Einrichtung in _einrichten, Nachbarschaft in REGELN
static func P(a: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in range(0, a.size(), 2): o.append(Vector2(a[i], a[i + 1]))
	return o

static var _d := {}
static func D(id: String) -> Dictionary:
	if _d.is_empty(): _fill()
	return _d[id]
static func alle() -> Array:
	if _d.is_empty(): _fill()
	return _d.keys().filter(func(k: String) -> bool: return k != "pfeiler")

static func _fill() -> void:
	var dom := PackedVector2Array([Vector2(-2.1, -1.5), Vector2(2.1, -1.5)]); for e in Bau.kreis(2.1, 2.1, 11, 0, PI): dom.append(e + Vector2(0, -.5))
	var fass := PackedVector2Array(); for i in 15: var w := lerpf(-PI * .5 + .62, PI * 1.5 - .62, i / 14.0); fass.append(Vector2(cos(w), sin(w)) * 1.75)
	_d = {
		"ubahn": {"name": "U-Bahn-Wagen", "wer": "Schaffner Uwe", "m": 5.0, "p": P([-3.7, -1.35, 3.7, -1.35, 4.0, -1.0, 4.0, .8, 3.5, 1.35, -3.5, 1.35, -4.0, .8, -4.0, -1.0]), "mag": "ganz unten stehen", "nein": "", "da": "Zurückbleiben bitte!", "look": ["2c4a8c", "schaffner", "c98d62"]},
		"halle": {"name": "Halbe Turnhalle", "wer": "Frau Klotz", "m": 5.0, "p": P([-3, -1.9, 3, -1.9, 3, .7, -3, 1.9]), "mag": "Schwimmbad, Imbiss", "nein": "", "da": "Zwanzig Liegestütze zum Einzug!", "look": ["d8432f", "stirnband", "f0c09a"]},
		"bad": {"name": "Schwimmbad", "wer": "Bademeister Horst", "m": 7.0, "p": P([-3.2, -1.3, 3.2, -1.3, 3.2, 1.3, -3.2, 1.3]), "h": [P([-3.2, -1.3, 3.2, -1.3, 3.2, -.95, -3.2, -.95]), P([-3.2, -1.3, -2.75, -1.3, -2.75, 1.3, -3.2, 1.3]), P([2.75, -1.3, 3.2, -1.3, 3.2, 1.3, 2.75, 1.3])], "mag": "Sauna, Gewächshaus", "nein": "", "da": "Nicht vom Beckenrand springen!", "look": ["f4f1e6", "glatze", "c47c50"]},
		"kirche": {"name": "Kirchturm", "wer": "Glöckner Quirin", "m": 3.6, "p": P([-1.45, -2.6, 1.45, -2.6, 1.45, .9, 0, 2.7, -1.45, .9]), "mag": "freie Spitze, Proberaum", "nein": "etwas auf der Spitze", "da": "Ding! Dong! Bin zu Hause!", "look": ["5a3f72", "zipfel", "eab98e"]},
		"baecker": {"name": "Bäckerei", "wer": "Bäcker Bruno", "m": 3.4, "p": P([-2.1, -1.4, 2.1, -1.4, 1.85, 1.4, -2.1, 1.4]), "mag": "Sauna unter sich", "nein": "", "da": "Um vier Uhr früh wird geknetet!", "look": ["f6f3ea", "koch", "f0c09a"]},
		"sauna": {"name": "Saunafass", "wer": "Pekka", "m": 2.6, "p": fass, "mag": "Schwimmbad", "nein": "", "da": "Neunzig Grad. Gemütlich.", "look": ["f2ede0", "handtuch", "ea9a80"]},
		"oma": {"name": "Omas Stube", "wer": "Oma Hilde", "m": 3.4, "p": P([-2.2, -1.35, 2.2, -1.35, 2.2, 1.35, -2.2, 1.35]), "mag": "Ruhe, Bäckerei, Kirche", "nein": "Krach", "da": "Hier riecht es nach Baustelle.", "look": ["8a5a9c", "dutt", "f2cdb0"]},
		"probe": {"name": "Proberaum", "wer": "Schlagzeuger Kalle", "m": 3.6, "p": P([-2.5, -1.25, 2.5, -1.25, 2.5, 1.25, -2.5, 1.25]), "mag": "Schieflage, Kirchturm", "nein": "", "da": "Eins, zwei, eins zwei drei vier!", "look": ["24262e", "mähne", "eab98e"]},
		"camper": {"name": "Wohnwagen", "wer": "Camper Conny", "m": 2.2, "p": P([-2.1, -1.2, 2.2, -1.2, 2.45, -.1, 1.8, 1.25, -1.9, 1.25, -2.4, .1]), "mag": "Aussicht ab 7 Metern", "nein": "", "da": "Erst mal die Markise raus.", "look": ["f0b43c", "hut", "d99c72"]},
		"imbiss": {"name": "Imbissbude", "wer": "Fritten-Fatma", "m": 2.6, "p": P([-1.4, -1.3, 1.4, -1.3, 1.8, 1.3, -1.8, 1.3]), "mag": "Turnhalle, Wohnwagen", "nein": "", "da": "Einmal Pommes Baustelle?", "look": ["e0662c", "haube", "c98d62"]},
		"garten": {"name": "Gewächshaus", "wer": "Gärtner Ansgar", "m": 1.8, "p": P([-2.1, -1.5, 2.1, -1.5, 2.1, .4, 0, 1.6, -2.1, .4]), "mag": "Sonne, Schwimmbad", "nein": "etwas auf dem Dach", "da": "Die Tomaten sind schon aufgeregt.", "look": ["4f8a4a", "stroh", "eab98e"]},
		"flugzeug": {"name": "Stück Flugzeug", "wer": "Pilotin Petra", "m": 3.2, "p": P([-2.7, -1.2, 2.7, -1.5, 3.1, -.5, 3.0, .8, 2.3, 1.5, -2.4, 1.15, -2.95, .6, -3.0, -.5]), "mag": "Höhe ab 10 Metern", "nein": "am Boden stehen", "da": "Hier spricht Ihre Kapitänin.", "look": ["26365c", "pilot", "8a5a3c"]},
		"stern": {"name": "Sternwarte", "wer": "Professor Nebel", "m": 2.8, "p": dom, "mag": "ganz oben", "nein": "etwas auf der Kuppel, Imbiss", "da": "Ich sehe was, was du nicht siehst.", "look": ["3a6f82", "professor", "f0c09a"]},
		"buch": {"name": "Bibliothek", "wer": "Frau Leise", "m": 5.4, "p": P([-2.3, -1.6, 2.3, -1.6, 2.3, 1.6, -2.3, 1.6]), "mag": "Ruhe, Oma", "nein": "Krach, Wasser von oben", "da": "Pssst.", "look": ["6d7f3e", "brille", "f0c09a"]},
		"pfeiler": {"name": "Betonpfeiler", "wer": "", "m": 2.4, "p": P([-.65, -1.35, .65, -1.35, .65, 1.35, -.65, 1.35]), "mag": "", "nein": "", "da": "", "look": []}}

## [wer spricht, Nachbar, Lage des Nachbarn (unter, über, egal), Wert, Satz]
const REGELN := [
	["baecker", "sauna", "unter", 2, "Der Teig geht von allein auf!"], ["sauna", "baecker", "über", 1, "Es riecht nach Brötchen."],
	["oma", "baecker", "egal", 1, "Kuchen gleich nebenan!"], ["oma", "probe", "egal", -2, "Dieser Krach! Ich rufe an!"], ["oma", "halle", "egal", -2, "Den ganzen Tag Bälle an der Wand!"], ["oma", "kirche", "egal", 1, "Drei Schritte zur Messe."], ["oma", "buch", "egal", 1, "Krimis bis unters Dach!"],
	["buch", "probe", "egal", -2, "PSSSST!!"], ["buch", "halle", "egal", -2, "Hier wird nicht gepfiffen!"], ["buch", "bad", "über", -2, "Es tropft auf die Bücher!"], ["buch", "oma", "egal", 1, "Endlich jemand, der liest."],
	["garten", "bad", "egal", 2, "Gießwasser vom Nachbarn!"], ["bad", "garten", "egal", 1, "Palmen am Becken. Schick!"],
	["bad", "sauna", "egal", 2, "Erst schwitzen, dann platsch!"], ["sauna", "bad", "egal", 2, "Abkühlung gleich nebenan!"],
	["halle", "bad", "egal", 1, "Jetzt gibt es auch Seepferdchen."], ["halle", "imbiss", "egal", 1, "Nach dem Turnen: Pommes."], ["imbiss", "halle", "egal", 2, "Turner haben immer Hunger!"], ["imbiss", "camper", "egal", 1, "Stammkundschaft!"], ["camper", "imbiss", "egal", 1, "Camping mit Fritten. Ein Traum."], ["imbiss", "garten", "egal", 1, "Endlich frischer Salat."],
	["probe", "kirche", "egal", 2, "Die Glocke spielt jetzt mit!"], ["kirche", "probe", "egal", 1, "Endlich mal was mit Schmackes."],
	["stern", "imbiss", "egal", -1, "Fettfilm auf der Linse!"], ["stern", "probe", "egal", -1, "Das Fernrohr wackelt im Takt!"],
	["ubahn", "flugzeug", "egal", 1, "Umsteigen ohne Koffer."], ["flugzeug", "ubahn", "egal", 1, "Mit der Bahn zum Flug!"]]

static func hüllen(id: String) -> Array: var d := D(id); return d.get("h", [d.p])
static func maß(id: String) -> Rect2:
	var r := Rect2(D(id).p[0], Vector2.ZERO)
	for e: Vector2 in D(id).p: r = r.expand(e)
	return r

static var _netz := {}
static var glas: StandardMaterial3D
static var wasser: StandardMaterial3D
## [festes Netz, durchsichtiges Netz oder null, Lampe]
static func netze(id: String) -> Array:
	if not _netz.has(id): _netz[id] = _baue(id)
	return _netz[id]

static func _baue(id: String) -> Array:
	var k := Bau.new(); var z := Bau.new(); var p: PackedVector2Array = D(id).p; var r := maß(id); var f := r.position.y + .17; var o := r.end.y; var B := func(x: float, y: float, w: float, a: float, b: float, c: float, h: String, rr := .04) -> void: k.box(Vector3(x, y, w), Vector3(a, b, c), Bau.innen(h), rr)
	var L := Vector3(0, o - .2, .2)
	match id:
		"ubahn":
			k.raum(p, "f2c230", "e9e6da", "8fa0a8", "5b6068")
			for i in 5: k.fenster(-3.0 + i * 1.5, .3, 1.1, .95)
			for i in 3: B.call(-2.6 + i * 2.0, f + .25, -1.35, 1.5, .5, .7, "2f6db0", .1); B.call(-2.6 + i * 2.0, f + .8, -1.62, 1.5, .75, .18, "2f6db0", .08)
			for x in [-1.6, .4, 2.4]: k.cyl(Vector3(x, f, .3), .04, 2.3, Bau.innen("f2c230"), 8)
			k.box(Vector3(0, .55, -2.03), Vector3(7.2, .5, .06), Color("27305a")); k.box(Vector3(-4.02, .1, 0), Vector3(.1, 1.1, 2.6), Color("27305a"), .04); k.box(Vector3(4.02, .1, 0), Vector3(.1, 1.1, 2.6), Color("27305a"), .04)
			for x in [-2.6, 2.6]: k.box(Vector3(x, -1.35, 0), Vector3(1.6, .14, 3.4), Color("30343f"), .03)
		"halle":
			k.raum(p, "b85a3c", "f1d9a8", "c9a062", "c98b4a")
			for i in 4: k.fenster(-2.1 + i * 1.3, .55 - i * .2, .9, .7)
			for i in 6: B.call(-2.72, f + .4 + i * .38, .1, .1, .07, 2.6, "8a5a30", .02)
			B.call(-2.72, f + 1.3, -1.2, .14, 2.6, .1, "8a5a30"); B.call(-2.72, f + 1.3, 1.4, .14, 2.6, .1, "8a5a30")
			B.call(.1, f + .55, -.9, 1.3, .8, .6, "c98b4a", .05); B.call(.1, f + 1.02, -.9, 1.35, .2, .62, "e8dcc4", .08)
			B.call(1.9, f + .12, -.6, 1.7, .22, 1.5, "2f7fb8", .08)
			k.ball(Vector3(1.3, f + .28, .9), Vector3.ONE * .26, Bau.innen("e8763a")); k.ball(Vector3(2.4, f + .5, -.7), Vector3.ONE * .24, Bau.innen("f4f1e6"))
			B.call(2.45, .1, -1.0, .1, 1.0, 1.5, "f7f2e6"); k.lathe(Vector3(2.15, -.2, -1.0), [[.3, 0], [.34, .04], [.3, .08]], Bau.innen("e0482f"), 12)
			L = Vector3(-.4, 1.15, .1)
		"bad":
			var q := P([-3.2, 1.3, -3.2, -1.3, 3.2, -1.3, 3.2, 1.3, 2.75, 1.3, 2.75, -.95, -2.75, -.95, -2.75, 1.3]); var h := Color("3aa6b9")
			k.band(q, -2, 2, h); k.platte(P([-3.2, -1.3, 3.2, -1.3, 3.2, 1.3, -3.2, 1.3]), -2, h, false); k.platte(q, 2.0, Bau.SCHNITT)
			k.box(Vector3(0, 0, -1.9), Vector3(6.3, 2.6, .2), Bau.innen("d9f2f2"), .02)
			for i in 11: B.call(-2.5 + i * .5, .1, -1.78, .04, 2.2, .03, "8fd0d6", .01)
			for i in 4: B.call(0, -.7 + i * .5, -1.78, 5.5, .04, .03, "8fd0d6", .01)
			var kante := P([-3.27, 1.37, -3.27, -1.37, 3.27, -1.37, 3.27, 1.37, 2.68, 1.37, 2.68, -.88, -2.68, -.88, -2.68, 1.37]); k.platte(kante, 1.98, Bau.TINTE)
			z.platte(P([-2.75, -.95, 2.75, -.95, 2.75, .55, -2.75, .55]), 1.9, Color(.16, .62, .78, .62)); z.box(Vector3(0, .55, .05), Vector3(5.5, .04, 3.7), Color(.62, .92, .95, .75), .01)
			for i in 9: k.ball(Vector3(-2.4 + i * .6, .6, 1.2), Vector3.ONE * .1, Bau.innen("e8482f" if i % 2 else "f7f2e6"), 8)
			k.lathe(Vector3(-1.5, .56, .3), [[.28, 0], [.45, .1], [.28, .2]], Bau.innen("f2c230"), 14)
			k.cyl(Vector3(2.35, .1, 0), .04, 1.5, Bau.innen("cfd6da"), 8); L = Vector3(0, 1.1, -1.4)
		"kirche":
			var q := k.raum(p, "d9d2c0", "cfc4b0", "9c8d78", "7d6a55"); k.platte(P([-1.6, .85, 1.6, .85, 0, 2.85]), -2.03, Color("3f6f62"), false)
			for s in [-1.0, 1.0]: k.box(Vector3(s * .78, 1.88, 0), Vector3(2.45, .14, 4.1), Color("3f6f62"), .03, 1, Basis(Vector3.BACK, -s * .893))
			k.box(Vector3(0, .85, -.2), Vector3(2.6, .14, .2), Bau.innen("6b4526")); k.lathe(Vector3(0, -.15, -.2), [[.62, 0], [.52, .1], [.4, .5], [.28, .8], [0, .92]], Bau.innen("e0a52e"), 16); k.ball(Vector3(0, -.2, -.2), Vector3.ONE * .13, Bau.innen("8a5a20"))
			k.cyl(Vector3(.75, f, .2), .035, 2.7, Bau.innen("c9a062"), 6); k.fenster(-.6, -1.0, .4, 1.1, "f0b43c"); k.fenster(.35, -1.0, .4, 1.1, "d8564a")
			k.box(Vector3(0, 2.95, 1.0), Vector3(.1, .7, .1), Color("e0a52e"), .02); k.box(Vector3(0, 3.05, 1.0), Vector3(.42, .1, .1), Color("e0a52e"), .02); L = Vector3(-.5, .75, .6)
		"baecker":
			k.raum(p, "e7b98a", "f6dcb4", "d98a4f", "a9643a"); k.fenster(-1.2, .35, .8, .8)
			B.call(1.0, f + .85, -1.2, 1.4, 1.7, .9, "8f3f30", .06); k.box(Vector3(1.0, f + .7, -.72), Vector3(.9, .5, .06), Bau.lampe("ff9a3a"), .04); B.call(1.0, f + 1.25, -.72, 1.0, .1, .08, "2b2f38")
			B.call(-.7, f + .5, .2, 1.9, 1.0, .7, "f7f2e6", .05); B.call(-.7, f + 1.03, .2, 2.0, .08, .8, "8a5a30", .03)
			for i in 4: k.ball(Vector3(-1.3 + i * .4, f + 1.17, .2), Vector3(.17, .13, .24), Bau.innen("c8803a"), 10)
			for i in 3: k.ball(Vector3(-.4 + i * .3, .55, -1.6), Vector3(.13, .3, .12), Bau.innen("d9954c"), 8)
			k.box(Vector3(-2.3, .5, .6), Vector3(.5, .1, 1.9), Color("e8482f"), .04, 1, Basis(Vector3.BACK, .4))
		"sauna":
			k.raum(p, "9a5f34", "d79a5c", "c08246", "a86c38")
			for i in 7: B.call(-1.2 + i * .4, .2, -1.8, .03, 2.7, .03, "a8703c", .01)
			B.call(-.55, f + .3, -.8, 1.5, .1, 1.2, "e6b37a", .03); B.call(-.7, f + .75, -1.3, 1.5, .1, .8, "e6b37a", .03)
			k.box(Vector3(.75, f + .35, -.6), Vector3(.6, .7, .7), Bau.innen("3a3f4a"), .05); k.box(Vector3(.75, f + .3, -.23), Vector3(.35, .25, .04), Bau.lampe("ff7a2a"), .02)
			for i in 6: k.ball(Vector3(.58 + (i % 3) * .17, f + .76 + (i / 3) * .1, -.6 + (i % 2) * .2), Vector3.ONE * .12, Bau.innen("7d8288"), 7)
			for s in [-1.4, 1.4]: k.lathe(Vector3(0, 0, s), [[1.79, -.1], [1.79, .1]], Color("3a3f4a"), 28, Basis(Vector3.RIGHT, PI / 2))
		"oma":
			k.raum(p, "c9785e", "8fb8a4", "f2ead8", "8a5230")
			for i in 8: for j in 3: k.box(Vector3(-1.8 + i * .52, .1 + j * .42, -1.8), Vector3(.12, .12, .02), Bau.innen("f0c9b8"), .02, 1, Basis(Vector3.BACK, .78))
			k.fenster(1.15, .3, .9, .9); B.call(.62, .3, -1.68, .22, 1.2, .1, "d8564a", .05); B.call(1.68, .3, -1.68, .22, 1.2, .1, "d8564a", .05)
			B.call(-1.15, f + .35, -.6, 1.2, .5, 1.0, "b0467a", .16); B.call(-1.15, f + .85, -1.05, 1.2, .9, .3, "b0467a", .14); B.call(-1.72, f + .55, -.6, .24, .55, .95, "9c3a6a", .1); B.call(-.58, f + .55, -.6, .24, .55, .95, "9c3a6a", .1)
			B.call(.9, f + .3, -1.0, 1.0, .6, .5, "6b4526", .04); B.call(.9, f + .95, -1.0, .85, .65, .4, "8a5230", .06); k.box(Vector3(.85, f + .97, -.79), Vector3(.55, .45, .03), Bau.lampe("9ad4e6"), .05)
			B.call(-.15, .75, -1.75, .5, .4, .05, "e0a52e"); B.call(-.15, .75, -1.72, .38, .28, .05, "3a6f82")
			k.box(Vector3(2.32, -.35, .7), Vector3(.35, .25, 1.3), Color("6b4526"), .03); for i in 4: k.ball(Vector3(2.35, -.12, .25 + i * .3), Vector3.ONE * .16, Color("e8482f" if i % 2 else "f0b43c"), 8)
		"probe":
			k.raum(p, "2f7fb8", "4a4458", "332f42", "8a3b3b")
			for i in 9: k.box(Vector3(-2.2 + i * .55, 0, -2.04), Vector3(.2, 2.3, .1), Color("256a9c"), .02)
			for i in 6: for j in 2: B.call(-2.0 + i * .5, .15 + j * .55, -1.76, .4, .42, .1, "5e5670", .05)
			var t := Bau.innen("e8482f"); var w := Bau.innen("f4f1e6")
			k.cyl(Vector3(.3, f + .5, .05), .45, .6, t, 16, Basis(Vector3.RIGHT, -PI / 2)); k.cyl(Vector3(.3, f + .5, .1), .4, .56, w, 16, Basis(Vector3.RIGHT, -PI / 2))
			k.cyl(Vector3(-.4, f + .5, -.1), .26, .3, t, 14); k.cyl(Vector3(1.0, f + .4, -.1), .3, .45, t, 14); k.cyl(Vector3(-.4, f + .78, -.1), .24, .04, w, 14); k.cyl(Vector3(1.0, f + .83, -.1), .28, .04, w, 14)
			for x in [-.85, 1.5]: k.cyl(Vector3(x, f, -.3), .025, 1.25, Bau.innen("cfd6da"), 6); k.lathe(Vector3(x, f + 1.22, -.3), [[.38, 0], [.05, .07]], Bau.innen("e0a52e"), 14, Basis(Vector3.BACK, .25 if x > 0 else -.25))
			B.call(-1.85, f + .6, -1.1, .9, 1.2, .6, "22242c", .05); B.call(-1.85, f + .65, -.78, .7, .8, .04, "5a5f6b", .03); B.call(2.05, f + .45, -1.1, .6, .9, .6, "22242c", .05)
			k.box(Vector3(.2, .85, -1.7), Vector3(1.3, .3, .05), Bau.lampe("ff5fa0"), .05)
		"camper":
			k.raum(p, "f7f0de", "f5e3b8", "8fc4b0", "b5794a"); k.box(Vector3(0, -.55, -2.03), Vector3(4.4, .5, .05), Color("2fa39a"), .02)
			k.box(Vector3(-2.3, -.45, 0), Vector3(.14, .4, 3.6), Color("2fa39a"), .04); k.box(Vector3(2.35, -.45, 0), Vector3(.14, .4, 3.6), Color("2fa39a"), .04)
			k.fenster(-.9, .3, 1.1, .7); k.fenster(.9, .3, .9, .7); B.call(1.45, f + .3, -.7, 1.1, .55, 1.4, "e8763a", .1); B.call(1.6, f + .66, -1.0, .7, .2, .6, "f7f2e6", .08)
			B.call(-1.3, f + .45, -1.2, 1.2, .9, .6, "f7f2e6", .04); k.cyl(Vector3(-1.5, f + .9, -1.2), .14, .2, Bau.innen("e8482f"), 10)
			for i in 7: k.ball(Vector3(-1.6 + i * .53, 1.0 - absf(i - 3) * .02, 1.7), Vector3.ONE * .08, Bau.lampe(["ffd24a", "ff6a5a", "7ad0e0"][i % 3]), 7)
		"imbiss":
			k.raum(p, "e8482f", "ffd98a", "f7f2e6", "7d6a55")
			for i in 5: k.box(Vector3(-1.45 + i * .72, 1.42, .2), Vector3(.36, .12, 4.1), Color("f7f2e6"), .03)
			B.call(.1, f + .5, .3, 1.9, 1.0, .6, "f7f2e6", .04); B.call(.1, f + 1.03, .3, 2.1, .08, .75, "4a4f5a", .02)
			k.cyl(Vector3(.8, f + 1.07, .2), .16, .3, Bau.innen("e8482f"), 10); k.cyl(Vector3(.45, f + 1.07, .2), .07, .28, Bau.innen("ffd24a"), 8); k.cyl(Vector3(.25, f + 1.07, .2), .07, .28, Bau.innen("d8332a"), 8)
			for i in 6: B.call(.72 + (i % 3) * .08, f + 1.42 + (i % 2) * .05, .15 + (i / 3) * .1, .05, .28, .05, "ffd24a", .01)
			B.call(-.6, f + .5, -1.3, 1.2, 1.0, .7, "aab2b8", .04); k.box(Vector3(-.1, .55, -1.72), Vector3(1.6, .5, .05), Bau.lampe("fff0c0"), .03); L = Vector3(-.5, 1.1, .4)
		"garten":
			k.band(p, -2, 2, Color("e9f2ea")); var q := Bau.ein(p, .12); k.ring(p, q, 2.0, Bau.SCHNITT); k.ring(Bau.ein(p, -.075), p, 1.98, Bau.TINTE); k.band(q, -2, 2, Bau.innen("dff0e0"), false, Bau.innen("8a6a42"))
			k.box(Vector3(0, -1.0, -1.96), Vector3(4.2, .9, .08), Color("e9f2ea"), .02)
			for i in 5: k.box(Vector3(-2.05 + i * 1.02, -.1, -1.96), Vector3(.07, 2.1 if i % 4 else 1.0, .07), Color("f7f7f0"), .02)
			z.platte(q, -1.94, Color(.72, .93, .90, .35))
			for i in 4: k.cyl(Vector3(-1.5 + i * 1.0, f, -1.1 + (i % 2) * .4), .22, .36, Bau.innen("c8643a"), 10); k.ball(Vector3(-1.5 + i * 1.0, f + .85, -1.1 + (i % 2) * .4), Vector3(.34, .55 + (i % 3) * .1, .3), Bau.innen(["4f9a4a", "6db04a", "3f8a58"][i % 3]), 9)
			for i in 5: k.ball(Vector3(-1.62 + i * .5, f + .8 + (i % 3) * .2, -.8), Vector3.ONE * .1, Bau.innen("e8482f"), 7)
			B.call(1.45, f + .25, .7, .9, .5, .6, "8a5a30", .03); for i in 3: k.ball(Vector3(1.2 + i * .25, f + .62, .7), Vector3(.14, .22, .14), Bau.innen("7cc04a"), 7)
			L = Vector3(0, 1.2, .1)
		"flugzeug":
			k.raum(p, "eef2f4", "dfe6ea", "9fb4c4", "3f4f6b")
			for i in 5: k.ball(Vector3(-2.0 + i * 1.0, .3 , -1.86), Vector3(.24, .32, .1), Bau.innen("f7f7f2"), 12); k.ball(Vector3(-2.0 + i * 1.0, .3, -1.82), Vector3(.17, .25, .1), Bau.lampe("bfe3ee"), 12)
			for i in 3: B.call(-1.8 + i * 1.3, f + .5, -1.1, .6, .2, 1.0, "c23a3a", .07); B.call(-2.1 + i * 1.3, f + .95, -1.1, .2, 1.0, 1.0, "c23a3a", .08)
			B.call(.2, .95, -1.4, 4.4, .35, .8, "c3ced6", .08); k.box(Vector3(0, -.1, -2.05), Vector3(5.6, .3, .06), Color("c23a3a"), .02, 1, Basis(Vector3.BACK, .02))
			k.box(Vector3(.4, -.95, -2.7), Vector3(1.9, .16, 1.6), Color("d5dde2"), .05); B.call(2.25, f + .75, -.6, .5, .9, 1.2, "4a5568", .08); L = Vector3(0, 1.0, .5)
		"stern":
			k.raum(p, "e7e4dc", "2b3a6b", "1f2a50", "6b5a48"); k.lathe(Vector3(0, -.5, 0), [[0, 0]], Color("aaaaaa"), 3)
			for i in 14: k.box(Vector3(sin(i * 2.4) * 1.5, .1 + fposmod(i * .37, 1.2), -1.79), Vector3.ONE * (.05 + (i % 3) * .02), Bau.lampe("fff0c0"), .01)
			var b := Basis(Vector3.BACK, -.75); k.cyl(Vector3(-.15, f + 1.0, -.2), .24, 1.7, Bau.innen("e0a52e"), 14, b); k.cyl(Vector3(-.15, f + 1.0, -.2) + b * Vector3(0, 1.6, 0), .32, .4, Bau.innen("b5792a"), 14, b); k.cyl(Vector3(-.15, f + 1.0, -.2) + b * Vector3(0, -.3, 0), .13, .35, Bau.innen("3a3f4a"), 10, b)
			for s in [-.35, .35]: k.cyl(Vector3(.1 + s, f, -.2), .05, 1.4, Bau.innen("6b4526"), 6, Basis(Vector3.BACK, s * .6))
			B.call(-1.4, f + .45, -1.2, .9, .9, .6, "6b4526", .04); k.ball(Vector3(-1.4, f + 1.2, -1.2), Vector3.ONE * .26, Bau.innen("3a8fb0")); L = Vector3(-.9, .9, .3)
		"buch":
			k.raum(p, "7a4a3a", "e6d3b0", "6b4526", "8a5a30")
			for s in [-1.25, 1.25]:
				B.call(s, f + 1.3, -1.45, 1.9, 2.6, .5, "5a3820", .03)
				for j in 5:
					B.call(s, f + .2 + j * .5, -1.18, 1.8, .05, .1, "8a5a30", .01); var x: float = s - .82
					while x < s + .8: var bw := .09 + fposmod(x * 7.7 + j * .31, .08); var bh := .28 + fposmod(x * 5.3 + j * .7, .12); B.call(x + bw * .5, f + .23 + j * .5 + bh * .5, -1.2, bw * .9, bh, .2, ["b03a34", "2f6db0", "e0a52e", "4f8a4a", "f0e6d0", "6a4a8c"][int(absf(x * 23 + j * 7)) % 6], .01); x += bw + .01
			B.call(.9, f + .42, .5, 1.3, .1, .8, "6b4526", .03); B.call(.4, f + .2, .5, .1, .4, .6, "6b4526", .02); B.call(1.4, f + .2, .5, .1, .4, .6, "6b4526", .02); k.cyl(Vector3(1.25, f + .47, .4), .05, .35, Bau.innen("e0a52e"), 8); k.lathe(Vector3(1.25, f + .8, .4), [[.2, 0], [.1, .2]], Bau.lampe("9ade9a"), 12)
		"pfeiler":
			k.box(Vector3.ZERO, Vector3(1.3, 2.7, 4.0), Color("b9bcc0"), .05); k.platte(p, 2.01, Bau.SCHNITT); k.platte(Bau.ein(p, -.075), 1.96, Bau.TINTE)
			for i in 4: k.cyl(Vector3(-.45 + i * .3, -1.45, 1.2), .05, 2.95, Color("a0522d"), 6)
	if id != "pfeiler": k.cyl(L + Vector3(0, .1, 0), .03, .1, Bau.innen("3a3f4a"), 6)
	return [k.mesh(), z.mesh() if z.v.size() else null, L]

static func lampennetz() -> ArrayMesh:
	if not _netz.has("L"): var k := Bau.new(); k.box(Vector3(0, -.22, 0), Vector3(.025, .45, .025), Bau.innen("3a3f4a"), .01); k.lathe(Vector3(0, -.62, 0), [[.24, 0], [.2, .08], [.06, .2]], Bau.innen("e8482f"), 12); k.ball(Vector3(0, -.62, 0), Vector3.ONE * .11, Bau.lampe("fff0c0"), 8); _netz["L"] = k.mesh()
	return _netz["L"]

static func durchsichtig() -> StandardMaterial3D:
	if not glas: glas = StandardMaterial3D.new(); glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glas.vertex_color_use_as_albedo = true; glas.vertex_color_is_srgb = true
	return glas
