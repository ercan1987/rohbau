class_name Stadt
extends Node
## Charakter der Viertel: Was du baust, zieht andere Leute an. Dazu Abriss ganzer Grundstücke und eigene Baupläne.
const WERTE := {"glanz": "Glanz", "nacht": "Nachtleben", "wohnen": "Wohnen", "chaos": "Chaos"}
const FARBEN := {"glanz": Color("c9a227"), "nacht": Color("d8328a"), "wohnen": Color("3f8f56"), "chaos": Color("b03a2a")}
const FREI := "RDWPLHKONF"          # Grundstücke, die abgerissen werden dürfen
const ABRISS := 2800
var game: Main
var bau: Array = []                 # deine besonderen Gebäude: {k, pos}
var laune: Dictionary = {}          # Viertel -> {glanz, nacht, wohnen, chaos}
var eigen: Array = []               # eigene Baupläne: {name, g, t, preis}
var _t := 0.0

func _ready() -> void:
	for v: String in Karte.VIERTEL: laune[v] = {"glanz": 0.0, "nacht": 0.0, "wohnen": 0.0, "chaos": 0.0}
	Bus.quest_event.connect(func(k: String, _n: int) -> void:
		var v := Karte.viertel_bei(game.player.pos()) if game and game.active else ""
		if v != "" and (k == "raub" or k == "tresor" or k == "coup" or k.begins_with("aus_") or k == "automat"): chaos(v, 3.0))
func chaos(v: String, n: float) -> void: laune[v].chaos = minf(100, laune[v].chaos + n)
func w(v: String, k: String) -> float: return laune[v][k] if laune.has(v) else 0.0
func _process(dt: float) -> void:
	if not game.laeuft(): return
	_t -= dt
	if _t > 0: return
	_t = 5.0; var ziel := {}
	for v: String in laune: ziel[v] = {"glanz": {"villen": 25.0, "bank": 20.0}.get(v, 0.0), "nacht": {"neon": 25.0}.get(v, 0.0), "wohnen": 0.0}
	for z: Vector3i in game.reich.betriebe:
		var b: Dictionary = game.reich.betriebe[z]; var v := Karte.viertel_bei(Vector3(z)); if not ziel.has(v): continue
		ziel[v].glanz += b.luxus / 260.0
		match str(b.k):
			"tresen": ziel[v].nacht += 12
			"dj": ziel[v].nacht += 24
			"roulette": ziel[v].nacht += 18; ziel[v].glanz += 10
			"klingel": ziel[v].wohnen += 18
			"rezeption": ziel[v].wohnen += 8; ziel[v].glanz += 12
	for e: Dictionary in bau:
		var v := Karte.viertel_bei(Vector3(e.pos)); if not ziel.has(v): continue
		if e.k == "park": ziel[v].glanz += 14; ziel[v].wohnen += 8
		elif e.k == "villa": ziel[v].glanz += 26; ziel[v].wohnen += 6
		elif e.k == "turm": laune[v].chaos = maxf(0, laune[v].chaos - .5)
	for v: String in laune:
		for k: String in ziel[v]: laune[v][k] = lerpf(laune[v][k], minf(100, ziel[v][k]), .15)
		laune[v].chaos = maxf(0, laune[v].chaos - .6)
## Wie gut ein Betrieb hier läuft
func faktor(k: String, v: String) -> float:
	if not laune.has(v): return 1.0
	var l: Dictionary = laune[v]; var f: float = 1.0 + l.glanz * .003 + l.wohnen * .003 - l.chaos * .004
	if k in ["tresen", "dj", "roulette"]: f += l.nacht * .005
	if k == "klingel": f += l.glanz * .004 - l.nacht * .002
	if k == "rezeption": f += l.nacht * .003 + l.glanz * .003
	return clampf(f, .5, 2.4)
func satz(v: String) -> String:
	var l: Dictionary = laune[v]
	if l.chaos > 45: return "Hier traut sich kaum noch jemand auf die Straße"
	if l.nacht > 40 and l.nacht >= l.glanz: return "Nachts ist hier die Hölle los"
	if l.glanz > 40: return "Reiche Leute, teure Autos"
	if l.wohnen > 30: return "Hier wohnen jetzt Familien"
	return "Noch nichts Besonderes"

# ---------- Abriss ----------
func darf(k: Vector2i) -> String:
	if not Karte.stadt(k): return "Hier ist nur Wasser"
	if game.world.leer.has(k): return "Das Grundstück ist schon leer"
	if game.krieg.besitzer(k) != "ich": return "Diese Straße gehört dir nicht"
	if Karte.ch(k) in "SBTCJ" or not Karte.ch(k) in FREI: return "Dieses Gebäude bleibt stehen, daran hängt zu viel"
	return ""
func abreissen(k: Vector2i) -> void:
	var g := darf(k)
	if g != "": Bus.toast.emit(g, "vorschlag"); return
	var pp := game.player.pos(); if pp.x - k.x * 32 > 9.5 and pp.z - k.y * 32 > 9.5: Bus.toast.emit("Geh erst auf die Straße, sonst wird es eng", "vorschlag"); return
	if not game.zahle(ABRISS, "Abriss"): return
	var m := Vector3(k.x * 32 + 21, 26, k.y * 32 + 21); Bus.toast.emit("Achtung, Sprengung!", "dynamit"); Sfx.play("alarm", .4); await get_tree().create_timer(1.6).timeout
	for i in 7: var p := m + Vector3(randf_range(-9, 9), randf_range(0, 9), randf_range(-9, 9)); Sfx.at("knall", p, .8); game.fx.rauch(p, 3.2, Color(.75, .72, .68, .9)); game.player._shake = .8; await get_tree().create_timer(.13).timeout
	for i in 26: game.fx.rauch(m + Vector3(randf_range(-11, 11), randf_range(0, 5), randf_range(-11, 11)), randf_range(2.4, 4), Color(.8, .77, .72, .85))
	for p: Person in game.people.all(): if Karte.bei(p.body.pos) == k: p.body.pos = game.krieg.mitte(k)
	for z: Vector3i in game.reich.betriebe.keys(): if Vector2i(z.x >> 5, z.z >> 5) == k: game.reich.betriebe.erase(z)
	bau = bau.filter(func(e: Dictionary) -> bool: return Karte.bei(Vector3(e.pos)) != k)
	game.world.raeumen(k); game.reich.ruhm(60, "Platz geschaffen"); chaos(Karte.viertel(k), 6); Bus.quest_event.emit("abriss", 1)

# ---------- Eigene Baupläne ----------
## Merkt sich alles, was du auf diesem Grundstück gebaut hast
func merken() -> void:
	var k := Karte.bei(game.player.pos()); var a := Vector3i(999, 999, 999); var b := -a; var l: Array = []
	for v: Vector3i in game.world.placed: if Vector2i(v.x >> 5, v.z >> 5) == k and v.y >= Karte.G: l.append(v); a = a.min(v); b = b.max(v)
	if l.size() < 8: Bus.toast.emit("Auf diesem Grundstück steht noch zu wenig von dir", "werkbank"); return
	var g := b - a + Vector3i.ONE
	if g.x > 22 or g.z > 22: Bus.toast.emit("Zu groß für einen Bauplan", "werkbank"); return
	var t := {}; var p := 0.0
	for v: Vector3i in l: var id := game.world.at_any(v); if id and id != 57: t[v - a] = id; p += float(DB.blocks[id].price)
	if eigen.size() >= 8: eigen.pop_front()
	eigen.append({"name": "Eigenbau %d" % (eigen.size() + 1), "g": g, "t": t, "preis": maxi(100, int(p * .9)), "n": t.size()}); Sfx.play("fertig"); Bus.toast.emit("Als Bauplan gespeichert. Du findest ihn unter Bauen", "werkbank"); Bus.quest_event.emit("eigenbau", 1)
func gebaut(k: String, pos: Vector3i) -> void: if k in ["park", "villa", "turm"]: bau.append({"k": k, "pos": pos})
func save() -> Dictionary: return {"b": bau, "l": laune, "e": eigen, "w": game.world.leer}
func laden(d: Dictionary) -> void: bau = d.b; laune = d.l; eigen = d.e; game.world.leer = d.w
