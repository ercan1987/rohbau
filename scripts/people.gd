class_name People
extends Node3D
## Passanten, Ladenleute, Clubgäste und die festen Figuren der Geschichte.
const NAMES: Array[String] = ["Mehmet", "Olga", "Jonas", "Aylin", "Kofi", "Frau Pohl", "Herr Brandt", "Samira", "Luca", "Tante Hilde", "Deniz", "Marek", "Yuki", "Ben", "Chantal", "Rüdiger", "Leyla", "Pepe"]
const COP_LOOK := {"shirt": "24509c", "pants": "1b2740", "hat": "1b2f55", "schuh": "15171c"}
const SWAT_LOOK := {"shirt": "2b3038", "pants": "20242b", "hat": "17191f", "extra": "maske", "weste": "3a414b", "schuh": "15171c"}
const VEGA := {"skin": "b97a4e", "hair": "17171c", "shirt": "ff2f92", "pants": "1f2329", "hat": "", "frisur": 1, "extra": "brille"}
const MANNI := {"skin": "f2c9a0", "hair": "8c8f94", "shirt": "2a73c4", "pants": "27313c", "hat": "", "frisur": 0, "extra": "bart"}
const TALK: Array[String] = ["Geldautomaten halten viel aus. Aber kein Dynamit.", "Mein Onkel hat sein Haus Stein für Stein geklaut. Merkt keiner, wenn man langsam macht.", "Unter der Stadt läuft ein alter Kanal. Die Polizei geht da nicht gern runter.",
	"Die Krake am Hafen verlangt Miete für den Gehweg. Für den Gehweg!", "Lady Lametta lässt nur Leute rein, die berühmt sind. Oder bewaffnet.", "Doktor Schnösel hat eine Fahne auf dem Dach. Häng doch deine hin.", "Vandervault wohnt ganz oben. Der Aufzug fährt jeden hoch. Runter ist eine andere Frage.",
	"Im Aufzug einfach Rechtsklick, dann bist du auf dem Dach.", "Wer umgezogen ist, den erkennt die Polizei nicht.", "Die Bank hat vorne Marmor und hinten nur Rasen. Denk mal drüber nach.", "Am Flugplatz steht ein Hubschrauber. Nur so."]
var game: Main
var vega: Person
var manni: Person
var _t := 1.0
var _list: Array = []
var _list_f := -1
var _list_n := -1
func all() -> Array:
	if _list_f != Engine.get_process_frames() or _list_n != get_child_count(): _list_f = Engine.get_process_frames(); _list_n = get_child_count(); _list = get_children().filter(func(m: Node) -> bool: return not m.is_queued_for_deletion())
	return _list

func target_count() -> int:
	var v := Karte.viertel_bei(game.player.pos()); var na := game.stadt.w(v, "nacht"); return roundi(((7 + na * .1) if game.sky.is_night else 15 + game.stadt.w(v, "wohnen") * .05) * (1.0 - game.stadt.w(v, "chaos") * .006) * game.quality.folk)

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_t -= dt
	if _t > 0: return
	_t = .5; var pp := game.player.pos()
	vega = _fest(vega, Karte.HEIM + Vector3(4.5, 0, 5.5), "Vega", VEGA); manni = _fest(manni, Vector3(26.5, 25.02, 52), "Manni", MANNI)
	var n := 0
	for p: Person in all():
		if p.job in ["gehen", "stehen", "laden", "tanz"] and p != vega and p != manni:
			if p.body.pos.distance_to(pp) > 74: p.queue_free()
			elif p.job == "gehen": n += 1
		elif p.job == "gang" and p.body.pos.distance_to(pp) > 110: p.queue_free()
	if n < target_count() and pp.y < 60: _spawn(pp)
	_laeden(pp)

func _fest(p: Variant, at: Vector3, n: String, l: Dictionary) -> Person:
	if is_instance_valid(p) and p.tot < 0: return p
	if not game.world.is_loaded(floori(at.x), floori(at.z)) or game.player.pos().distance_to(at) > 60: return null
	if game.world.box_hits(at, Person.HW, Person.H): return null
	var m := Person.make(game, at, n, l); m.job = "stehen"; m.hp = 9999; add_child(m); return m

func _seen(p: Vector3) -> bool: return game.player.look().dot((p - game.player.eye()).normalized()) > .5
func _spawn(pp: Vector3) -> void:
	for i in 10:
		var a := randf() * TAU; var r := randf_range(18, 52); var q := pp + Vector3(cos(a), 0, sin(a)) * r
		if r < 34 and _seen(q): continue
		var k := Karte.bei(q)
		if not Karte.stadt(k): continue
		var p := Vector3(k.x * 32 + 9.5, Karte.Y, clampf(q.z, k.y * 32 + 11, k.y * 32 + 30)) if randf() < .5 else Vector3(clampf(q.x, k.x * 32 + 11, k.x * 32 + 30), Karte.Y, k.y * 32 + 9.5)
		if absf(p.distance_to(pp) - 40) > 26 or game.world.box_hits(p, Person.HW, Person.H) or not game.world.solid(floori(p.x), 24, floori(p.z)): continue
		var v := Karte.viertel(k); var st := {}
		match v:
			"bank": if randf() < .7: st = {"shirt": ["24272e", "3a414b", "2b3c55"].pick_random(), "pants": "24272e", "extra": ["", "brille", "boss"].pick_random(), "schuh": "15171c"}
			"hafen": if randf() < .6: st = {"shirt": "ff8a1f", "hat": ["ffc533", "f7f5ee"].pick_random(), "weste": "ff8a1f"}
			"neon": st = {"shirt": ["ff6b9d", "12c8ff", "ffc533", "3dffb0", "f7f5ee"].pick_random(), "pants": ["f7f5ee", "49b0b0", "c9b48c"].pick_random(), "extra": "brille" if randf() < .5 else ""}
		var gl := game.stadt.w(v, "glanz"); var na := game.stadt.w(v, "nacht")
		if randf() * 130 < na and (game.sky.is_night or randf() < .3): st = {"shirt": ["ff4f9a", "12c8ff", "7c4dd6", "3dffb0", "f4b41a"].pick_random(), "pants": ["17171c", "f7f5ee"].pick_random(), "extra": "brille", "schuh": "ff2f92"}
		elif randf() * 130 < gl: st = {"shirt": ["f7f5ee", "17171c", "7a1f14", "2b3c55"].pick_random(), "pants": ["17171c", "c9b48c"].pick_random(), "extra": ["boss", "brille"].pick_random(), "schuh": "15171c"}
		var m := Person.make(game, p, NAMES.pick_random(), st); m.corner = k; m.set_meta("reich", gl > 45 and st.get("extra", "") == "boss")
		if randf() < .16 and not game.sky.is_night: m.favour = GEFALLEN.pick_random()
		add_child(m); return

const GEFALLEN: Array[Dictionary] = [
	{"want": {"doener": 1}, "geld": 60, "ruhm": 15, "ask": "Ich hab nichts gegessen seit gestern. Ein Döner und ich erzähl jedem, wie großzügig du bist.", "thx": "Mit scharf! Du bist ein Star."},
	{"want": {"blume": 3}, "geld": 90, "ruhm": 25, "ask": "Heute ist Hochzeitstag. Drei Blumen, bitte, sonst schlaf ich auf dem Balkon!", "thx": "Du rettest meine Ehe."},
	{"want": {"holz": 8}, "geld": 120, "ruhm": 10, "ask": "Mein Regal ist zusammengekracht. Acht Holzbohlen?", "thx": "Steht wieder. Danke, Boss."},
	{"want": {"spraydose": 1}, "geld": 70, "ruhm": 40, "ask": "Ich sprüh ein Bild von dir an die Wand, wenn du mir eine Dose gibst.", "thx": "Warte, bis du das siehst!"}]

## Verkäufer, Barleute und Tänzer erscheinen, wo ihr Block steht
var _belegt: Dictionary = {}
func _laeden(pp: Vector3) -> void:
	for k: Vector3i in _belegt.keys():
		if not is_instance_valid(_belegt[k]) or _belegt[k].is_queued_for_deletion(): if Vector3(k).distance_to(pp) > 80: _belegt.erase(k)
	if all().size() > 34: return
	var c := Karte.bei(pp)
	for dx in range(-1, 2): for dz in range(-1, 2):
		var q := c + Vector2i(dx, dz); var p: Plot = game.world.plots.get(q)
		if not p: continue
		for id: int in [66, 65]:
			var i := p.blocks.find(id)
			while i >= 0:
				var z := Vector3i(q.x * 32 + i / 3072, i % 96, q.y * 32 + ((i / 96) & 31))
				if not _belegt.has(z) and Vector3(z).distance_to(pp) < 46 and z.y > 22 and z.y < 60:
					var frei := Vector3.INF
					for d: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
						var at := Vector3(z) + d + Vector3(.5, .02, .5)
						if frei == Vector3.INF and not game.world.box_hits(at, Person.HW, Person.H) and game.world.solid(floori(at.x), z.y - 1, floori(at.z)): frei = at
					if frei != Vector3.INF:
						var m := Person.make(game, frei, NAMES.pick_random(), {"shirt": "f7f5ee" if id == 66 else "ff2f92"}); m.job = "laden" if id == 66 else "tanz"; m.yaw = PI if frei.z < z.z else 0.0; add_child(m); _belegt[z] = m
						if id == 65 and (game.sky.is_night or q == Karte.finde("n")):
							for j in roundi(6 * game.quality.folk):
								var t := frei + Vector3(randf_range(-4, 4), 0, randf_range(-8, -3))
								if not game.world.box_hits(t, Person.HW, Person.H): var g := Person.make(game, t, NAMES.pick_random()); g.job = "tanz"; g.yaw = randf() * TAU; add_child(g)
					else: _belegt[z] = m_leer
				i = p.blocks.find(id, i + 1)
var m_leer := Node3D.new()
func _exit_tree() -> void: m_leer.free()

func _pt(k: Vector2i) -> Vector3: return Vector3(k.x * 32 + 9.5, Karte.Y, k.y * 32 + 9.5)
func next_goal(p: Person) -> Vector3:
	var q: Vector3 = p.body.pos; var k := Karte.bei(q); var lx := fposmod(q.x, 32.0) - 9.5; var lz := fposmod(q.z, 32.0) - 9.5; var ax := absf(lx) <= .9; var az := absf(lz) <= .9
	# Abseits vom Gehweg: erst auf kürzestem Weg zurück
	if not ax and not az: p.dir = -1; return q - (Vector3(lx, 0, 0) if absf(lx) < absf(lz) else Vector3(0, 0, lz))
	if not (ax and az):
		if p.dir < 0:
			var plus := randf() < .5; var e := Vector2i(1, 0) if az else Vector2i(0, 1); var l := lx if az else lz; p.dir = (0 if az else 2) + (0 if plus else 1); p.corner = k + (e if plus and l > 0 else -e if not plus and l < 0 else Vector2i.ZERO)
			if not Karte.stadt(p.corner): p.corner = k
		return _pt(p.corner)
	if p.dir < 0: p.corner = k
	var opt: Array[int] = []
	for d in 4: if Karte.stadt(p.corner + Karte.DV[d]) and (p.dir < 0 or d != (p.dir ^ 1)): opt.append(d)
	p.dir = opt.pick_random() if opt.size() else maxi(p.dir, 0) ^ 1; p.corner += Karte.DV[p.dir]; return _pt(p.corner)

func hit(from: Vector3, dir: Vector3, reach: float) -> Person:
	var best: Person = null
	for m: Person in all():
		if m.tot >= 0: continue
		var h: Variant = AABB(m.body.pos - Vector3(.38, 0, .38), Vector3(.76, 1.9, .76)).intersects_segment(from, from + dir * reach)
		if h != null: reach = from.distance_to(h); best = m
	return best

func naechster_feind(p: Person, r: float) -> Person:
	var b: Person = null
	for m: Person in all():
		if m.feindlich() and m.body.pos.distance_to(p.body.pos) < r: r = m.body.pos.distance_to(p.body.pos); b = m
	return b

func naechster_freund(p: Person, r: float) -> Person:
	var b: Person = null
	for m: Person in all(): if m.job == "freund" and m.tot < 0 and m.body.pos.distance_to(p.body.pos) < r and absf(m.body.pos.y - p.body.pos.y) < 3: r = m.body.pos.distance_to(p.body.pos); b = m
	return b

func spruch(p: Person) -> String:
	var r: float = game.reich.follower
	if p.has_meta("crew"): return Crew.LEUTE[p.get_meta("crew")].name + "?" if not game.crew.da.has(p.get_meta("crew")) else ["Boss.", "Alles klar hier unten.", "Was steht an?"].pick_random()
	if p.job == "laden": return ["Hereinspaziert!", "Nur gucken kostet auch.", "Bar oder mit Karte?"].pick_random()
	if game.reich.meins(Karte.viertel_bei(p.body.pos)) and randf() < .5: return ["Boss.", "Alles ruhig im Viertel, Boss.", "Schön, dass hier wieder jemand aufräumt."].pick_random()
	if r > 5000 and randf() < .6: return ["Oh mein Gott, du bist es!", "Ein Foto, bitte!", "Ich folge dir seit dem ersten Tag!"].pick_random()
	return ["Moin!", "Kenn ich dich?", "Schickes Outfit.", "Pass auf dein Portemonnaie auf.", "Diese Mieten, unglaublich.", "Na, neu in der Stadt?"].pick_random()

func talk(p: Person) -> void:
	Sfx.play("hallo", .6, randf_range(.8, 1.3))
	if p.has_meta("crew"): game.crew.reden(p); return
	if p.has_meta("gesch"): game.leben.reden(p); return
	if p == vega or p == manni: game.story.reden(p); return
	if p.calling > 0:
		if game.money < 50: Bus.say.emit(p.who, "Ohne 50 $ leg ich nicht auf!", p.look); return
		game.money -= 50; p.calling = -1; Sfx.play("kasse"); Bus.say.emit(p.who, "Welches Auto? Ich hab gar nichts gesehen.", p.look); return
	match p.job:
		"cop": Bus.say.emit("Polizei", "Weitergehen. Hier gibt es nichts zu klauen.", p.look); return
		"gang": Bus.say.emit(p.who, "Falsches Viertel, Kleiner. Zieh Leine.", p.look); return
		"freund": p.home = p.body.pos if p.home == Vector3.ZERO else Vector3.ZERO; Bus.say.emit(p.who, "Ich halte hier die Stellung." if p.home != Vector3.ZERO else "Ich komm mit.", p.look); return
		"laden": game.open_phone("markt"); return
	if p.favour.is_empty(): Bus.say.emit(p.who, TALK.pick_random(), p.look); return
	var f := p.favour; var inv := game.player.inv
	for k: String in f.want: if inv.count(DB.id(k)) < f.want[k]: Bus.say.emit(p.who, f.ask, p.look); return
	for k: String in f.want: inv.take(DB.id(k), f.want[k])
	p.favour = {}; Bus.say.emit(p.who, f.thx, p.look); game.earn(f.geld, "Trinkgeld"); game.reich.ruhm(f.ruhm, "Netter Mensch"); p.sagt("Danke!", 3)

## Überfall: Waffe auf den Verkäufer richten
func ueberfall(p: Person) -> void:
	if p.job != "laden" or p.angst > 0 and p.get_meta("leer", false): return
	p.set_meta("leer", true); p.angst = 25; p.sagt("Nimm alles! Nur nicht die Kaffeekasse!", 4); game.fx.geld(p.body.pos + Vector3(0, 1, 0), randi_range(140, 320), 6); Bus.quest_event.emit("ueberfall", 1); game.reich.ruhm(12, ""); p.call_police("Raubüberfall", 2, 6)
