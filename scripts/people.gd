class_name People
extends Node3D
## Bevölkerung: je weiter die Stadt ist, desto mehr Leute sind unterwegs.
const NAMES: Array[String] = ["Mehmet", "Olga", "Jonas", "Aylin", "Kofi", "Frau Pohl", "Herr Brandt", "Samira", "Luca", "Tante Hilde", "Deniz", "Marek", "Yuki", "Ben"]
const HELLO: Array[String] = ["Moin!", "Na, wie läuft der Bau?", "Schönes Wetter zum Bauen", "Du bist die neue Bauleitung?", "Endlich passiert hier mal was", "Tag auch!"]
const TALK: Array[String] = ["Den Fernsehturm haben sie einfach stehen lassen. Von da oben kommt der Schichtplan für die Maschinen.",
	"Metallnester stecken überall im Boden. Einfach irgendwo nach unten graben.", "Kabelsalat im Boden? Reines Kupfer. Daraus werden Kabel.",
	"Walzen und Bagger scheuen Lampenlicht. Drohnen leider nicht.", "Kaffeeautomaten zerlegen! Da steckt eine Platine drin.",
	"Unter der Stadt fährt keine Bahn, aber es liegen gute Sachen herum. Such die Treppen am Gehweg.", "Ein Sack Fertigbeton ergibt acht Blöcke. Du brauchst Kies, Sand und Lehm.",
	"Auf der Autobahn da oben endet die Straße im Nichts. Typisch.", "Tagsüber schlafen die Maschinen. Dann kann man sie in Ruhe hacken.", "Mit dem Presslufthammer kommst du auch durch Fels.",
	"Mein Auto? Ohne Schlüssel fährt hier gar nichts."]
## want -> give, mit Bitte und Dank
const FAVOURS: Array[Dictionary] = [
	{"want": {"bretter": 6}, "give": {"schluessel_blau": 1}, "ask": "Mein Regal ist zusammengekracht. Bringst du mir 6 Schalbretter? Du kriegst den Schlüssel für einen blauen Wagen.", "thx": "Perfekt! Hier, der blaue Schlüssel. Fahr vorsichtig."},
	{"want": {"ravioli": 1}, "give": {"schluessel_gruen": 1}, "ask": "Ich hab seit gestern nichts gegessen. Hast du eine Dose Ravioli? Ich tausche gegen einen grünen Autoschlüssel.", "thx": "Kalt aus der Dose, wie früher. Der grüne Schlüssel gehört dir."},
	{"want": {"glas": 3}, "give": {"schluessel_gelb": 1}, "ask": "Durch mein Fenster zieht es. 3 Scheiben Glas gegen einen gelben Autoschlüssel?", "thx": "Dicht! Und hier ist der gelbe Schlüssel."},
	{"want": {"blume": 3}, "give": {"platine": 1, "kaffee": 2}, "ask": "Ich habe heute Hochzeitstag und nichts in der Hand. 3 Baulückenblumen, bitte!", "thx": "Du rettest meine Ehe. Nimm die Platine und zwei Kaffee."},
	{"want": {"kabel": 6}, "give": {"motor": 1}, "ask": "Mein Radio braucht Strom. Hast du 6 Stromkabel? Ich hätte einen Motor übrig.", "thx": "Musik! Der Motor ist deiner."},
	{"want": {"ziegel": 6}, "give": {"stahl": 6}, "ask": "Mir fehlen 6 Ziegel für den Grill. Stahlträger hab ich dafür genug.", "thx": "Samstag wird gegrillt. Hier, 6 Stahlträger."},
	{"want": {"altmetall": 5}, "give": {"benzin": 2}, "ask": "Ich sammle Altmetall. 5 Stück gegen 2 Kanister Benzin?", "thx": "Guter Handel. Zwei Kanister für dich."}]
var game: Main
var rita: Person
var manni: Person
var crew: Array[Person] = []
const MANNI_LOOK := {"skin": "f2c9a0", "hair": "8c8f94", "shirt": "2a73c4", "pants": "27313c", "helmet": ""}
const COP_LOOK := {"shirt": "24509c", "pants": "1b2740", "helmet": "1b2f55"}
var _t := 2.0
var _crew_for := ""

var _list: Array = []
var _list_f := -1
var _list_n := -1
## Liste je Bild nur einmal bauen
func all() -> Array:
	if _list_f != Engine.get_process_frames() or _list_n != get_child_count():
		_list_f = Engine.get_process_frames(); _list_n = get_child_count(); _list = get_children().filter(func(m: Node) -> bool: return not m.is_queued_for_deletion())
	return _list
func target_count() -> int: return 2 if game.sky.is_night else roundi((8 + game.sites.done.size() * 2) * game.quality.folk)

const RITA_LOOK := {"skin": "e0a878", "hair": "a8402a", "shirt": "ff7a1f", "pants": "2f3e55", "helmet": "f7f5ee"}

func _process(dt: float) -> void:
	if not game.active or game.paused: return
	_t -= dt
	if _t > 0: return
	_t = .6
	var pp := game.player.pos()
	if not is_instance_valid(rita) and game.world.is_loaded(14, 40):
		rita = Person.make(game, Vector3(14.5, 41.02, 40.3), "Rita", true, RITA_LOOK); rita.job = "stehen"; rita.yaw = 0.0; add_child(rita)
	if not is_instance_valid(manni) and game.world.is_loaded(-8, -17):
		manni = Person.make(game, Jobs.MANNI, "Manni", false, MANNI_LOOK); manni.job = "stehen"; manni.yaw = 0.0; add_child(manni)
	_crew()
	var n := 0
	for p: Person in all():
		if p == rita or p == manni or p in crew or p.job != "gehen": continue
		var d: float = p.body.pos.distance_to(pp)
		if d > 62 or (game.sky.is_night and (d > 26 or not _seen(p.body.pos)) and n >= target_count()): p.queue_free()
		else: n += 1
	if n < target_count(): _spawn(pp)

func _seen(p: Vector3) -> bool: return game.player.look().dot((p - game.player.eye()).normalized()) > .5

func _spawn(pp: Vector3) -> void:
	for i in 12:
		var a := randf() * TAU; var r := randf_range(16, 46); var q := pp + Vector3(cos(a), 0, sin(a)) * r
		if r < 30 and _seen(q): continue
		var k := Vector2i(floori(q.x / 32), floori(q.z / 32))
		if game.world.gen.biome(k) == "wild": continue
		var p := Vector3(k.x * 32 + 7.5, 41.02, clampf(q.z, k.y * 32 + 1, k.y * 32 + 30)) if randf() < .5 else Vector3(clampf(q.x, k.x * 32 + 1, k.x * 32 + 30), 41.02, k.y * 32 + .5)
		if not game.world.is_loaded(floori(p.x), floori(p.z)) or game.world.box_hits(p, Person.HW, Person.H) or not game.world.solid(floori(p.x), 40, floori(p.z)): continue
		if absf(p.distance_to(pp) - 38) > 26: continue
		var m := Person.make(game, p, NAMES.pick_random(), randf() < .35)
		m.corner = k
		if randf() < .38 and not game.sky.is_night: m.favour = FAVOURS.filter(func(f: Dictionary) -> bool: return not (f.give.keys()[0].begins_with("schluessel") and game.player.inv.count(DB.id(f.give.keys()[0])) > 0)).pick_random()
		add_child(m); return

## Ecke des Gehwegnetzes
func _pt(k: Vector2i) -> Vector3: return Vector3(k.x * 32 + 7.5, 41, k.y * 32 + .5)
const D: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
func next_goal(p: Person) -> Vector3:
	var g := game.world.gen; var opt: Array[int] = []
	if p.dir >= 0 and Vector2(p.body.pos.x, p.body.pos.z).distance_to(Vector2(_pt(p.corner).x, _pt(p.corner).z)) > 3: return _pt(p.corner)
	for d in 4:
		if g.biome(p.corner + D[d]) != "wild" and g.biome(p.corner) != "wild" and d != (p.dir ^ 1 if p.dir >= 0 else -9): opt.append(d)
	if opt.is_empty(): p.dir = p.dir ^ 1 if p.dir >= 0 else 0
	else: p.dir = opt.pick_random()
	p.corner += D[p.dir]
	return _pt(p.corner)

## Zwei Arbeiter hämmern am aktuellen Bauplatz
func _crew() -> void:
	var s := game.sites.active()
	var fine := s == _crew_for
	for i in crew.size(): if not is_instance_valid(crew[i]): fine = false
	if fine: return
	for i in crew.size(): if is_instance_valid(crew[i]): crew[i].queue_free()
	crew.clear(); _crew_for = s
	if s == "" or game.sky.is_night: _crew_for = ""; return
	var at: Vector3i = Sites.SIGNS[Sites.SIGN_OF[s]]
	if not game.world.is_loaded(at.x, at.z): _crew_for = ""; return
	for o: Vector3 in [Vector3(-2.5, .02, 1.5), Vector3(2.5, .02, -.5)]:
		var q := Vector3(at) + o + Vector3(.5, 0, .5)
		if game.world.box_hits(q, .3, 1.7): continue
		var m := Person.make(game, q, NAMES.pick_random(), true); m.job = "haemmern"; m.yaw = randf() * TAU; add_child(m); crew.append(m)

func hit(from: Vector3, dir: Vector3, reach: float) -> Person:
	var best: Person = null
	for m: Person in all():
		var h: Variant = AABB(m.body.pos - Vector3(.35, 0, .35), Vector3(.7, 1.9, .7)).intersects_segment(from, from + dir * reach)
		if h != null: reach = from.distance_to(h); best = m
	return best

func talk(p: Person) -> void:
	Sfx.play("hallo", .6, randf_range(.8, 1.3))
	if p.job == "cop": Bus.say.emit("Polizei", "Weitergehen, hier gibt es nichts zu bauen.", p.look); return
	if p == manni: game.open_phone(4); return
	if p.calling > 0:
		if game.money < 50: Bus.say.emit(p.who, "Ohne 50 € leg ich nicht auf!", p.look); return
		game.money -= 50; p.calling = -1; p._idle_bubble(); Sfx.play("kasse"); Bus.say.emit(p.who, "Welches Auto? Ich hab gar nichts gesehen.", p.look); return
	if p == rita: game.quests.rita_talk(); Bus.quest_event.emit("rita", 1); return
	if p.favour.is_empty(): Bus.say.emit(p.who, TALK.pick_random(), p.look); return
	var f := p.favour; var inv := game.player.inv
	for k: String in f.want:
		if inv.count(DB.id(k)) < f.want[k]: Bus.say.emit(p.who, f.ask, p.look); return
	for k: String in f.want: inv.take(DB.id(k), f.want[k])
	game.earn(25, "Trinkgeld"); game.post(p.who, "Es gibt noch nette Leute in dieser Stadt. Danke, Bauleitung!")
	for k: String in f.give: game.fx.drop(p.body.pos + Vector3(0, 1, 0), DB.id(k), f.give[k])
	Bus.say.emit(p.who, f.thx, p.look); p.favour = {}; p.shout("Danke!", 3); Sfx.play("auftrag", .7); Bus.quest_event.emit("gefallen", 1)
