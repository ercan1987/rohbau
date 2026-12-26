class_name Phone
extends Control
## Das Handy: Karte, Baupläne, Markt, Fuhrpark, Reich, Jobs, Basteln, Tasche.
const TABS: Array[Array] = [["karte", "Karte"], ["bauen", "Bauen"], ["markt", "Markt"], ["autos", "Autos"], ["crew", "Crew"], ["coups", "Coups"], ["handel", "Handel"], ["reich", "Reich"], ["tasche", "Tasche"]]
const WAFFEN: Array[Array] = [["pistole", 0], ["schlaeger", 0], ["schrotflinte", 100], ["mp", 500], ["sturmgewehr", 1000], ["scharfschuetze", 2000], ["raketenwerfer", 5000]]
const VORRAT: Array[String] = ["munition", "schrot", "rakete", "granate", "dynamit", "weste", "verband", "doener", "dietrich", "spraydose", "bohrhammer", "vorschlag"]
const PREIS := {"dynamit": [220, 3], "vorschlag": [120, 1]}
const VERKAUF := {"schmuck": 450, "goldbarren": 900, "gold": 3800, "schrott": 12, "elektronik": 60, "schwarzpulver": 25, "tuch": 8, "stamm": 4, "marmor": 5}
const KAT: Array[String] = ["Rohbau", "Fassade", "Licht", "Luxus", "Garten", "Technik", "Geschäft", "Versteck"]
var game: Main
var tab := "bauen"
var kat := "Rohbau"
var hand := [0, 0]
var grid: Control
var karte: Control
var screen: VBoxContainer
var scroll: ScrollContainer
var tabs: Array[Button] = []
var info: Label
var kopf: Label
var mat_box: Control
var hover := -1
var C := 58.0
var _tf := Transform2D()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; build()
	Bus.inventory_changed.connect(func() -> void: if visible and tab in ["tasche", "werkbank"]: refresh())

func build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	tabs.clear(); hover = -1; var tc := game.touch.on; var full := get_viewport_rect().size; var sf := game.safe
	var dim := ColorRect.new(); dim.color = Color(.04, .07, .1, .55); dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(dim)
	var ph := PanelContainer.new(); var ps := UI.box(Color("12181f"), 18 if tc else 26, 9 if tc else 16); ps.set_border_width_all(2 if tc else 3); ps.border_color = Color("39434e"); ph.add_theme_stylebox_override("panel", ps); add_child(ph)
	if tc: ph.position = sf.position + Vector2(6, 6); ph.size = sf.size - Vector2(12, 12)
	else: ph.size = Vector2(940, 610); ph.position = ((full - ph.size) * .5).floor()
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10 if tc else 18); ph.add_child(row)
	var tb := VBoxContainer.new(); tb.add_theme_constant_override("separation", 3 if tc else 7); tb.custom_minimum_size.x = 100 if tc else 150; row.add_child(tb)
	for t: Array in TABS:
		var b := UI.button(t[1], Color("26323f"), 16 if tc else 22); b.size_flags_vertical = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: tab = t[0]; scroll.scroll_vertical = 0; refresh()); tb.add_child(b); b.set_meta("tab", t[0]); tabs.append(b)
		if tc: for st: String in ["normal", "hover", "pressed"]: (b.get_theme_stylebox(st) as StyleBoxFlat).set_content_margin_all(2)
	var x := UI.button("Schließen", UI.ORANGE, 16 if tc else 20); x.size_flags_vertical = SIZE_EXPAND_FILL; x.pressed.connect(func() -> void: game.close_phone()); tb.add_child(x)
	if tc: for st: String in ["normal", "hover", "pressed"]: (x.get_theme_stylebox(st) as StyleBoxFlat).set_content_margin_all(2)
	var re := VBoxContainer.new(); re.size_flags_horizontal = SIZE_EXPAND_FILL; re.add_theme_constant_override("separation", 6); row.add_child(re)
	kopf = UI.label("", 17 if tc else 22, Color("8fe0a4"), UI.bold); re.add_child(kopf)
	scroll = ScrollContainer.new(); scroll.size_flags_horizontal = SIZE_EXPAND_FILL; scroll.size_flags_vertical = SIZE_EXPAND_FILL; scroll.scroll_deadzone = 10; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; re.add_child(scroll)
	screen = VBoxContainer.new(); screen.size_flags_horizontal = SIZE_EXPAND_FILL; screen.add_theme_constant_override("separation", 6); scroll.add_child(screen)
	karte = Control.new(); karte.size_flags_horizontal = SIZE_EXPAND_FILL; karte.size_flags_vertical = SIZE_EXPAND_FILL; karte.clip_contents = true; re.add_child(karte); karte.draw.connect(_karte); karte.gui_input.connect(_karte_input)
	mat_box = VBoxContainer.new(); mat_box.size_flags_horizontal = SIZE_EXPAND_FILL; mat_box.size_flags_vertical = SIZE_EXPAND_FILL; mat_box.add_theme_constant_override("separation", 8); re.add_child(mat_box)
	var oben := HBoxContainer.new(); mat_box.add_child(oben); var tl := _para("Tippen nimmt etwas auf, nochmal tippen legt es ab. Unten ist deine Schnellleiste.", 14 if tc else 16, Color("9fb0bf")); tl.size_flags_horizontal = SIZE_EXPAND_FILL; oben.add_child(tl)
	var bb := UI.button("Basteln", UI.ORANGE, 16 if tc else 18); bb.pressed.connect(func() -> void: tab = "werkbank"; refresh()); oben.add_child(bb)
	C = clampf(minf((sf.size.x - 160) / 9.0, (sf.size.y - 150) / 4.0), 40, 60) if tc else 74.0
	grid = Control.new(); grid.custom_minimum_size = Vector2(C * 9, C * 4 + 14); grid.size_flags_horizontal = SIZE_SHRINK_CENTER; mat_box.add_child(grid)
	info = UI.label("", 15 if tc else 18, UI.PAPER); info.custom_minimum_size = Vector2(C * 9, 46); info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mat_box.add_child(info); grid.draw.connect(_draw_grid); grid.gui_input.connect(_grid_input)

func open(t: String) -> void: tab = "coups" if t == "jobs" else t; visible = true; scroll.scroll_vertical = 0; refresh()
func close() -> void:
	visible = false
	if hand[0]: var r := game.player.inv.add(hand[0], hand[1]); if r > 0: game.fx.drop(game.player.eye(), hand[0], r)
	hand = [0, 0]

func refresh() -> void:
	for b in tabs: b.modulate = Color(1.0, .85, .35) if b.get_meta("tab") == {"werkbank": "tasche"}.get(tab, tab) else Color(.8, .84, .9)
	mat_box.visible = tab == "tasche"; karte.visible = tab == "karte"; scroll.visible = not tab in ["tasche", "karte"]; grid.queue_redraw(); karte.queue_redraw()
	kopf.text = "%s $    +%s $ pro Minute    %s Follower (%s)" % [Hud.tsd(game.money), Hud.tsd(game.reich.ertrag() + game.reich.miete()), Hud.tsd(game.reich.follower), game.reich.titel()]
	var keep := scroll.scroll_vertical
	for c in screen.get_children(): screen.remove_child(c); c.queue_free()
	match tab:
		"bauen": _bauen()
		"markt": _markt()
		"autos": _autos()
		"reich": _reich()
		"crew": _crew()
		"handel": _handel()
		"coups": _coups(); _titel("Kleine Jobs"); _jobs(); _gesch()
		"werkbank": _basteln()
	if game.touch.on: _let_scroll(screen)
	await get_tree().process_frame
	if is_instance_valid(scroll): scroll.scroll_vertical = keep
func _let_scroll(n: Node) -> void:
	for c in n.get_children():
		if c is Control and c.mouse_filter == MOUSE_FILTER_STOP: c.mouse_filter = MOUSE_FILTER_PASS
		_let_scroll(c)

# ---------- Bausteine ----------
func _titel(t: String) -> void: screen.add_child(UI.label(t, 19 if game.touch.on else 23, UI.YELLOW, UI.bold))
func _para(t: String, sz: int, col: Color) -> Label: var l := UI.label(t, sz, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
func _card(col := Color("1d2732")) -> VBoxContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(col, 9, 11)); screen.add_child(p); var v := VBoxContainer.new(); p.add_child(v); return v
## Zeile mit Bild, Name, Erklärung und Preis
func _zeile(ziel: Node, id: int, t: String, u: String, preis: String, can: bool, f: Callable, zu := "", auftrag := false) -> Button:
	var b := Button.new(); if zu != "" and u != "": u = zu[0].to_upper() + zu.substr(1); zu = " "
	var hh := 54.0 if u != "" else 44.0; b.custom_minimum_size = Vector2(0, hh); b.disabled = not can; b.focus_mode = Control.FOCUS_NONE; b.size_flags_horizontal = SIZE_EXPAND_FILL
	for st: Array in [["normal", Color("24405a")], ["hover", Color("2f5679")], ["pressed", Color("1b3146")], ["disabled", Color("1a222b")]]: b.add_theme_stylebox_override(st[0], UI.box(st[1], 9))
	if auftrag: for st: String in ["normal", "disabled"]: var r := UI.box(Color("24405a") if can else Color("1a222b"), 9); r.set_border_width_all(3); r.border_color = UI.YELLOW; b.add_theme_stylebox_override(st, r)
	b.pressed.connect(func() -> void: Sfx.play("klick"); f.call()); ziel.add_child(b); var tc := game.touch.on
	b.draw.connect(func() -> void:
		var a := 1.0 if can else .55; var s := hh - 10
		if DB.icons.has(id): b.draw_texture_rect(DB.icons[id], Rect2(6, 5, s, s), false, Color(1, 1, 1, a))
		var recht := preis if zu == " " or zu == "" else zu; var pf := UI.bold if zu.strip_edges() == "" else UI.semi; var ps := 19 if zu == "" else 15
		var pw := pf.get_string_size(recht, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x + 22; var w := b.size.x - s - 18 - pw
		_kurz(b, UI.semi, Vector2(s + 14, 23 if u != "" else 29), t, w, 18 if tc else 20, Color(UI.PAPER, a)); if u != "": _kurz(b, UI.body, Vector2(s + 14, 43), u, w, 13 if tc else 15, Color(UI.PAPER, .65 * a) if zu == "" else Color("ffb59d", .8))
		b.draw_string(pf, Vector2(0, hh * .5 + 7), recht, HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 12, ps, Color("8fe0a4") if can else Color("ffb59d", 1.0 if zu == "" else .6)))
	return b
## Text, der nicht passt, endet mit Punkten statt mitten im Buchstaben
func _kurz(b: Control, f: Font, p: Vector2, t: String, w: float, gr: int, c: Color) -> void:
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > w:
		while t.length() > 3 and f.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > w: t = t.left(-1)
		t = t.strip_edges() + "…"
	b.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, c)
func _paare() -> GridContainer: var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); screen.add_child(g); return g
func _d(n: int) -> String: return Hud.tsd(n) + " $"
func _reiter(a: Array[String], jetzt: String, f: Callable) -> void:
	var r := HFlowContainer.new(); r.add_theme_constant_override("h_separation", 4); r.add_theme_constant_override("v_separation", 4); screen.add_child(r)
	for k in a: var b := UI.button(k, UI.ORANGE if k == jetzt else Color("2a3642"), 15 if game.touch.on else 17); b.pressed.connect(func() -> void: f.call(k)); r.add_child(b)

# ---------- Seiten ----------
func _raum(g: Node, k: String, auftrag := false) -> void:
	var vs := game.versteck; var e: Dictionary = Versteck.RAEUME[k]; var da := vs.fertig.has(k); var zu := "schon gebaut" if da else "zuerst: %s" % Versteck.RAEUME[e.ab].name if e.ab != "" and not vs.fertig.has(e.ab) else ""
	_zeile(g, DB.id(e.k), e.name, e.text, _d(vs.preis(k)) if not da else "✓", zu == "" and game.money >= vs.preis(k), func() -> void: vs.raum_bauen(k); refresh(), zu, auftrag)
func _plan(g: Node, k: String, auftrag := false) -> void:
	var e: Dictionary = Plan.LISTE[k]; var zu := "" if game.reich.follower >= e.ruhm else "ab %s Followern" % Hud.tsd(e.ruhm)
	_zeile(g, DB.id(e.k), e.name, e.text, _d(game.plan.preis(k)), zu == "" and game.money >= game.plan.preis(k), func() -> void: game.plan.waehle(k); game.close_phone(), zu, auftrag)
func _raeume(ohne: Array) -> void:
	_titel("Dein Versteck: Räume unter deinem Grundstück"); var g := _paare(); for k: String in Versteck.RAEUME: if not k in ohne: _raum(g, k)
func _plaene(ohne: Array) -> void:
	_titel("Baupläne: hinstellen, zuschauen, fertig"); var g := _paare(); for k: String in Plan.LISTE: if not k in ohne: _plan(g, k)
func _bauen() -> void:
	# Was der Auftrag gerade braucht, steht ganz oben
	var soll := game.story.gesucht(); var g: GridContainer
	if soll.size():
		_titel("Für deinen Auftrag"); g = _paare()
		for k: String in soll:
			if Versteck.RAEUME.has(k): _raum(g, k, true)
			else: _plan(g, k, true)
	if game.story.idx < 6 and not game.versteck.fertig.has("halle"): _plaene(soll); _raeume(soll)
	else: _raeume(soll); _plaene(soll)
	_titel("Deine Gegend umbauen"); g = _paare(); var hier := Karte.bei(game.player.pos()); var gr := game.stadt.darf(hier)
	_zeile(g, DB.id("dynamit"), "Dieses Grundstück abreißen", gr if gr != "" else "Alles weg, frischer Rasen, Platz für Neues", _d(Stadt.ABRISS), gr == "" and game.money >= Stadt.ABRISS, func() -> void: game.close_phone(); game.stadt.abreissen(hier), "" if gr == "" else "geht nicht")
	_zeile(g, DB.id("werkbank"), "Als Bauplan merken", "Alles, was du auf diesem Grundstück gebaut hast", "gratis", true, func() -> void: game.stadt.merken(); refresh())
	for i in game.stadt.eigen.size(): var e: Dictionary = game.stadt.eigen[i]; _zeile(g, DB.id("kiste"), e.name, "%d Blöcke, %d × %d Meter" % [e.n, e.g.x, e.g.z], _d(game.plan.preis(str(i))), game.money >= game.plan.preis(str(i)), func() -> void: game.plan.waehle(str(i)); game.close_phone())
	_titel("Einzelne Blöcke im 32er-Pack"); _reiter(KAT, kat, func(x: String) -> void: kat = x; refresh()); g = _paare()
	for i in range(1, 108):
		var b: Variant = DB.blocks[i]
		if b == null or b.cat != kat or b.price <= 0: continue
		var n := 32 if b.price < 100 else 1; var p: int = maxi(1, int(b.price * n))
		_zeile(g, i, b.name, "", _d(p), game.money >= p, func() -> void: if game.zahle(p, b.name): game.give(i, n); refresh())

func _markt() -> void:
	_titel("Waffen"); var g := _paare(); var inv := game.player.inv
	for e: Array in WAFFEN:
		var id := DB.id(e[0]); var it: Dictionary = DB.items[id]; var hab := inv.count(id) > 0; var zu := "hast du" if hab else "" if game.reich.follower >= e[1] else "ab %s Followern" % Hud.tsd(e[1])
		_zeile(g, id, it.name, it.info, _d(it.price), zu == "" and game.money >= it.price, func() -> void: if game.zahle(it.price, it.name): game.give(id, 1); if it.get("gun") is Dictionary: game.give(DB.id(it.gun.ammo), it.gun.mag * 2); refresh(), zu)
	_titel("Nachschub"); g = _paare()
	for k in VORRAT:
		var id := DB.id(k); var it: Dictionary = DB.items[id]; var p: int = PREIS[k][0] if PREIS.has(k) else it.price; var n: int = PREIS[k][1] if PREIS.has(k) else int(it.get("n", 1))
		_zeile(g, id, "%s%s" % [it.name, " ×%d" % n if n > 1 else ""], "Du hast %d" % inv.count(id), _d(p), game.money >= p, func() -> void: if game.zahle(p, it.name): game.give(id, n); refresh())
	_titel("Kleidung"); g = _paare()
	for i in Player.OUTFITS.size():
		if i == 7: continue
		var o := Player.OUTFITS[i]; var hab := i in game.player.owned; var an := i == game.player.outfit
		_zeile(g, DB.id("tuch"), o.name, "trägst du gerade" if an else "anziehen" if hab else "", "anziehen" if hab else _d(o.price), not an and (hab or game.money >= o.price), func() -> void:
			if not hab: if not game.zahle(o.price, o.name): return
			if not hab: game.player.owned.append(i)
			game.player.umziehen(i); refresh())
	_titel("Leute"); g = _paare(); var leute := game.people.all().filter(func(p: Person) -> bool: return p.job == "freund" and p.tot < 0).size()
	_zeile(g, DB.id("weste"), "Leibwächter", "Kommt mit und schießt mit. %d von 3" % leute, "800 $", leute < 3 and game.money >= 800 and game.reich.follower >= 100, func() -> void: if game.zahle(800, "Leibwächter"): game.leibwaechter(); refresh(), "" if game.reich.follower >= 100 else "ab 100 Followern")
	_titel("Verkaufen"); g = _paare(); var was := false
	for k: String in VERKAUF:
		var n := inv.count(DB.id(k)); if n == 0: continue
		was = true; _zeile(g, DB.id(k), "%d × %s" % [n, DB.item_name(DB.id(k))], "", "+" + _d(n * VERKAUF[k]), true, func() -> void: inv.take(DB.id(k), n); game.earn(n * VERKAUF[k], "Verkauft"); refresh())
	if not was: screen.add_child(_para("Nichts dabei, was der Hehler nimmt. Schmuck und Gold liegen in Tresoren.", 15, Color("9fb0bf")))

func _autos() -> void:
	var fp := game.traffic.fuhrpark(); _titel("Dein Fuhrpark")
	var v: Vehicle = game.player.riding
	if v and not v.rec.get("gekauft", false) and v.kind != "heli" or v and v.kind == "heli" and not v.rec.get("gekauft", false):
		var p := int(Vehicle.KINDS[v.kind].preis * .25) + 200; _zeile(screen, DB.id("schluessel"), "Dieses Fahrzeug behalten", "Manni macht neue Papiere für: %s" % Vehicle.KINDS[v.kind].marke, _d(p), game.money >= p, func() -> void: if game.zahle(p, "Papiere"): v.rec["gekauft"] = true; v.rec["mine"] = true; refresh())
	if v and not v.fliegt() and v.rec.size():
		_titel("Tuning: %s" % v.title()); var lb := game.leben
		if not lb.kann(): screen.add_child(_para("Fahr zu Mannis Werkstatt oder heuere Kalle Kolben an, dann schrauben wir überall.", 15, Color("9fb0bf")))
		else:
			var tg := _paare()
			for k: String in Leben.TEILE:
				var e: Dictionary = Leben.TEILE[k]; var st := Leben.t(v, k); var voll: bool = k != "neon" and st >= int(e.max)
				_zeile(tg, DB.id(e.k), "%s%s" % [e.name, "" if k == "neon" else " %d/%d" % [st, e.max]], e.text, _d(lb.preis(v, k)), not voll and game.money >= lb.preis(v, k), func() -> void: lb.tunen(k); refresh(), "voll" if voll else "")
	if fp.is_empty(): screen.add_child(_para("Noch keins. Kauf eins oder klau eins und lass dir Papiere machen, dann liefert Manni es dir überall hin.", 15, Color("9fb0bf")))
	var g := _paare()
	for id: String in fp: var r: Dictionary = game.traffic.recs[id]; _zeile(g, DB.id("schluessel"), Vehicle.KINDS[r.kind].marke, "%s, %s" % [Vehicle.KINDS[r.kind].name, Vehicle.NAMEN.get(r.color, "bunt")], "liefern", game.player.riding == null, func() -> void: if game.traffic.liefern(id): game.close_phone())
	_titel("Neu kaufen"); g = _paare()
	for k: String in Vehicle.KINDS:
		var e: Dictionary = Vehicle.KINDS[k]; if e.preis <= 0: continue
		_zeile(g, DB.id("schluessel"), e.marke, "%s, %d km/h" % [e.name, int(e.max * 5.2)], _d(e.preis), game.money >= e.preis and game.player.riding == null, func() -> void: game.traffic.kaufen(k); refresh())

func _reich() -> void:
	var r := game.reich; var st := r.stufe(); var v := _card(UI.PAPER); v.add_child(UI.label("Ruf: %s" % r.titel(), 23, UI.BLUE, UI.bold))
	v.add_child(_para(("Noch %s Follower bis „%s“. " % [Hud.tsd(Reich.STUFEN[st + 1][0] - r.follower), Reich.STUFEN[st + 1][1]] if st < 6 else "Mehr geht nicht. ") + "Sprünge, Drifts, Verfolgungsjagden, hohe Häuser und dein Zeichen an der Wand bringen neue. Je bekannter du bist, desto mehr verdienen deine Läden.", 15, UI.INK))
	_titel("Viertel")
	for k: String in Karte.VIERTEL:
		var c := _card(Color("2d3b26") if r.meins(k) else Color("1d2732")); var chef := "" if k == "kiez" else str(Gangs.WER[k].boss)
		c.add_child(UI.label(Karte.VIERTEL[k], 19, UI.YELLOW if r.meins(k) else UI.PAPER, UI.bold)); c.add_child(_para("Gehört dir: %d $ pro Minute" % (60 if k == "kiez" else Gangs.WER[k].miete) if r.meins(k) else "Beschütze deinen ersten Laden, dann gehört es dir" if k == "kiez" else "%s ist weg. Hiss deine Fahne auf dem Dach!" % chef if game.gangs.frei.has(k) else "Hier regiert %s. Räum das Hauptquartier und hiss deine Fahne" % chef, 14, Color("cfd9e2")))
		var sd := game.stadt; c.add_child(_para(sd.satz(k), 14, Color("8fe0a4")))
		var l: Dictionary = sd.laune[k]; for q: String in Stadt.WERTE: if l[q] > 4: _balken(c, Stadt.WERTE[q], l[q] / 100.0, Stadt.FARBEN[q])
		if k == "kiez" or r.meins(k): continue
		var w := game.krieg; var b: float = w.bezug[k]; _balken(c, "Verhältnis: %s" % ("Verbündet" if w.verbuendet(k) else "Freundlich" if b > 40 else "Gereizt" if b < -40 else "Misstrauisch" if b < 0 else "Neutral"), (b + 100) / 200, Color("3f8f56") if b > 20 else Color("b03a2a") if b < -20 else Color("8b949c"))
		var bu := HBoxContainer.new(); c.add_child(bu); _knopf(bu, "Geschenk %s" % _d(Krieg.GABE), Color("2a3642"), func() -> void: w.schenken(k); refresh(), game.money < Krieg.GABE)
		if w.verbuendet(k): _knopf(bu, "Bündnis kündigen", Color("5a2018"), func() -> void: w.kuendigen(k); refresh())
		else: _knopf(bu, "Bündnis %s" % _d(Krieg.BUND), Color("2a3642"), func() -> void: w.verbuenden(k); refresh(), game.money < Krieg.BUND or b < 45)
	screen.add_child(_para("Deine Straßen außerhalb eigener Viertel: %d, sie bringen %s pro Minute. Sprüh dein Zeichen auf fremdes Gebiet, um eine Straße zu übernehmen. Ein Geschütz auf dem Grundstück hält sie auch ohne dich. Verbündete lassen dich in Ruhe, bis die Beute zu verlockend wird." % [game.krieg.meine(), _d(game.krieg.ertrag())], 14, Color("9fb0bf")))
	_titel("Betriebe")
	if r.betriebe.is_empty(): screen.add_child(_para("Noch keine. Unter Bauen findest du fertige Läden, oder du stellst eine Kasse, einen Tresen oder ein DJ-Pult in einen eigenen Raum mit Dach. Große, edle Räume verdienen mehr.", 15, Color("9fb0bf")))
	if r.betriebe_pause > 0: screen.add_child(_para("Nach dem Überfall wird noch %d Sekunden renoviert." % int(r.betriebe_pause), 15, Color("ffb59d")))
	for z: Vector3i in r.betriebe: var b: Dictionary = r.betriebe[z]; _zeile(screen, DB.id(b.k), "%s „%s“" % [b.art, b.name], "%d m², Ausstattung %s $" % [b.flaeche, Hud.tsd(b.luxus)], "%s/min" % _d(b.ertrag), true, func() -> void: game.wegpunkt = Vector3(z) + Vector3(.5, 2.5, .5); Bus.toast.emit("Weg ist auf der Karte markiert", "kasse"))
	_titel("Was die Leute reden")
	for i in range(game.feed.size() - 1, maxi(-1, game.feed.size() - 9), -1): var e: Array = game.feed[i]; var c := _card(); c.add_child(UI.label(e[0], 16, Color("7fd8f0"), UI.bold)); c.add_child(_para(e[1], 15, UI.PAPER))

func _knopf(v: Container, t: String, col: Color, f: Callable, zu := false) -> void: var b := UI.button(t, col, 17); b.disabled = zu; b.pressed.connect(f); v.add_child(b)
func _balken(v: Container, t: String, w: float, col: Color) -> void:
	var c := Control.new(); c.custom_minimum_size = Vector2(0, 20); c.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(c)
	c.draw.connect(func() -> void: c.draw_style_box(UI.sb(Color("0f151b"), 6), Rect2(0, 2, c.size.x, 16)); c.draw_style_box(UI.sb(col, 6), Rect2(0, 2, maxf(8, c.size.x * clampf(w, 0, 1)), 16)); c.draw_string(UI.semi, Vector2(8, 15), t, HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 12, 13, UI.PAPER))

func _crew() -> void:
	var vs := game.versteck; var cr := game.crew; var gr := Color("9fb0bf")
	if not vs.fertig.has("halle"): _titel("Dein Versteck"); screen.add_child(_para("Noch keins. Unter Bauen steht ganz oben „Versteck mit Halle“. Danach kannst du Leute anheuern und große Coups planen.", 16, gr)); return
	var v := _card(); v.add_child(UI.label("Versteck", 20, UI.YELLOW, UI.bold)); _balken(v, "Beute im Tresor: %s von %s $, der Hehler wäscht %s $ pro Minute" % [Hud.tsd(vs.beute), Hud.tsd(vs.platz()), Hud.tsd(vs.waschrate())], vs.beute / float(vs.platz()), Color("b8862a"))
	_balken(v, "Verteidigung: %d (%d Geschütze, %d Wachen)" % [vs.staerke(), vs.teile.geschuetz.size(), cr.wachen()], vs.staerke() / 40.0, Color("3f8f56")); _balken(v, "Verdacht der Polizei: %d %%, bei 100 kommt die Razzia" % int(vs.verdacht), vs.verdacht / 100, Color("b03a2a"))
	if vs.verdacht > 25: _knopf(v, "Kommissar schmieren: %s" % _d(vs.schmiergeld()), Color("2a3642"), func() -> void: vs.schmieren(); refresh(), game.money < vs.schmiergeld())
	_titel("Deine Crew: %d Leute, %d Betten, Lohn %d $ pro Minute" % [cr.da.size(), cr.betten(), cr.da.size() * Crew.LOHN])
	for k: String in Crew.LEUTE:
		var e: Dictionary = Crew.LEUTE[k]; var c: VBoxContainer
		if cr.da.has(k):
			var s: Dictionary = cr.da[k]; c = _card(Color("26384a")); c.add_child(UI.label("%s, %s" % [e.name, e.rolle], 19, UI.PAPER, UI.bold)); c.add_child(_para(e.kann, 15, Color("8fe0a4"))); _balken(c, "Laune %d" % int(s.laune) + ("  (verletzt, noch %d s)" % int(s.weh) if s.weh > 0 else ""), s.laune / 100, Color("3f8f56") if s.laune > 50 else Color("c98a2a") if s.laune > 25 else Color("b03a2a"))
			c.add_child(_para("%s. %d von %d %s im Versteck" % [e.macke, mini(cr.wunsch(k), cr.braucht(k)), cr.braucht(k), DB.blocks[DB.id(e.wunsch)].name], 14, gr)); var r := HBoxContainer.new(); c.add_child(r)
			_knopf(r, "Bleibt im Versteck" if s.job == "mit" else "Kommt mit", UI.ORANGE if s.job != "mit" else Color("2a3642"), func() -> void: cr.wechsel(k); refresh()); _knopf(r, "Rauswerfen", Color("5a2018"), func() -> void: cr.rauswurf(k); refresh())
		elif cr.frei(k):
			c = _card(); c.add_child(UI.label("%s, %s" % [e.name, e.rolle], 19, Color("ff8ac2"), UI.bold)); c.add_child(_para("%s. %s." % [e.kann, e.macke], 15, UI.PAPER)); _knopf(c, "Treffen: Wegpunkt setzen (anheuern %s)" % _d(e.preis), Color("2a3642"), func() -> void: game.wegpunkt = cr.ort(k) + Vector3(0, 2.4, 0); game.close_phone())
		else: screen.add_child(_para("%s, %s: ab %s Followern" % [e.name, e.rolle, Hud.tsd(e.ruhm)], 15, Color("6f7f8d")))

func _handel() -> void:
	var h := game.schmuggel; var gr := Color("9fb0bf"); _titel("Käseschmuggel")
	if not h.offen(): screen.add_child(_para("Schwarzkäse ist in Loothattan streng verboten und deshalb sehr beliebt. Du brauchst unter dem Versteck den Raum „Lager und Käseschmiede“. Dort reift billiger Schwarzkäse zu teurem Trüffelkäse, den du in die Viertel lieferst.", 16, gr)); return
	var v := _card(); _balken(v, "Schwarzkäse: %d Kisten" % h.kaese, h.kaese / maxf(1, h.platz()), Color("8a5a2b")); _balken(v, "Trüffelkäse: %d Kisten" % h.trueffel, h.trueffel / maxf(1, h.platz()), Color("c9a227"))
	v.add_child(_para("Platz für %d Kisten. %d Schmieden machen %d Kisten pro Minute. Deine Läden verkaufen %d pro Minute unter der Theke. Mehr Lager und Schmieden: Bauen, Blöcke, Versteck." % [h.platz(), game.versteck.teile.fabrik.size(), game.versteck.teile.fabrik.size() * 5, game.reich.betriebe.size()], 14, gr))
	_titel("Einkauf"); var g := _paare()
	_zeile(g, DB.id("kaese"), "12 Kisten bestellen", "Laster vom Hafen, kann überfallen werden", "720 $", game.money >= 720, func() -> void: h.bestellen(); refresh())
	_zeile(g, DB.id("ware"), "15 Kisten von See holen", "Mit dem Boot zur Boje und zurück", "360 $", game.money >= 360 and h.fang.is_empty(), func() -> void: h.see_los(); game.close_phone(), "läuft" if h.fang.size() else "")
	_zeile(g, DB.id("tunneltor"), "Tunnel: %s" % ("läuft" if h.tor.y > 0 and h.tunnel_an else "Pause" if h.tor.y > 0 else "keine Verbindung"), "6 Kisten pro Minute für 45 $ das Stück" if h.tor.y > 0 else "Zweites Tunneltor ans Wasser stellen", "", h.tor.y > 0, func() -> void: h.tunnel_an = not h.tunnel_an; refresh(), "umschalten" if h.tor.y > 0 else "fehlt")
	_titel("Verkauf: %d Kisten je Fahrt" % Schmuggel.VAN); var fr := h.fahrer()
	for k: String in Schmuggel.GRUND:
		var c := _card(Color("2d3b26") if game.reich.meins(k) else Color("1d2732")); var f: float = h.kurs[k]; c.add_child(UI.label("%s: %d $ je Kiste  %s" % [Karte.VIERTEL[k], h.preis(k), "Gerade heiß begehrt" if f > 1.3 else "Übersättigt" if f < .75 else ""], 18, UI.YELLOW if f > 1.3 else UI.PAPER, UI.bold)); var r := HBoxContainer.new(); c.add_child(r)
		_knopf(r, "Selbst fahren (+35 %)", UI.ORANGE, func() -> void: h.liefern(k, ""); game.close_phone(), h.trueffel == 0); _knopf(r, "%s schicken" % str(Crew.LEUTE[fr].name).get_slice(" ", 0) if fr != "" else "Niemand frei", Color("2a3642"), func() -> void: h.liefern(k, fr); refresh(), fr == "" or h.trueffel == 0)
	for f: Dictionary in h.fahrten: if f.wer != "": screen.add_child(_para("Unterwegs: %s, %d Kisten%s" % [h.name_von(f), f.n, ", wird gerade überfallen!" if f.halt >= 0 else ""], 15, gr))

func _coups() -> void:
	var c := game.coups; _titel("Große Coups")
	if c.phase > 0:
		var e: Dictionary = Coups.ZIELE[c.ziel]; var v := _card(UI.PAPER); v.add_child(UI.label(e.name, 22, UI.BLUE, UI.bold)); v.add_child(_para(c.zeile(), 16, UI.INK)); var r := HBoxContainer.new(); v.add_child(r)
		_knopf(r, "Abblasen", Color("8d2114"), func() -> void: c.abbrechen(); refresh())
		if c.phase == 1 and c.gesehen.size() == 3:
			_titel("Wie kommst du rein?"); var g := _paare()
			for w: String in Coups.WEGE: if c.geht(w): var p := c.wegpreis(w); _zeile(g, DB.id(Coups.WEGE[w].k), Coups.WEGE[w].name, "Alarm nach %d s" % int(Coups.WEGE[w].alarm + (30 if game.crew.hat("hack") else 0)), _d(p), game.money >= p, func() -> void: c.plane(w); game.close_phone())
			for w: String in Coups.WEGE: if c.geht(w): screen.add_child(_para("%s: %s" % [Coups.WEGE[w].name, Coups.WEGE[w].text], 15, Color("cfd9e2")))
		return
	for k: String in Coups.ZIELE:
		var e: Dictionary = Coups.ZIELE[k]; var zu := c.bereit(k); var v := _card(); v.add_child(UI.label("%s  %s" % [e.name, "★".repeat(e.sterne)], 19, UI.YELLOW if zu == "" else UI.PAPER, UI.bold)); v.add_child(_para("%s. Beute: %d Säcke, zusammen %s.%s" % [e.text, e.saecke, _d(int(e.saecke) * Versteck.SACK), "  Schon %d-mal ausgeraubt" % c.gelaufen[k] if c.gelaufen.has(k) else ""], 15, Color("cfd9e2")))
		_knopf(v, "Coup vorbereiten" if zu == "" else zu, UI.ORANGE, func() -> void: c.starten(k); game.close_phone(), zu != "" or game.jobs.cur != "")

func _gesch() -> void:
	var l := game.leben; _titel("Leute, die dich brauchen")
	for k: String in Leben.GESCH:
		var e: Dictionary = Leben.GESCH[k]; if l.fertig(k): screen.add_child(_para("%s: erledigt" % e.wer, 15, Color("6f7f8d"))); continue
		if game.reich.follower < e.ruhm or game.story.idx <= 5: continue
		var v := _card(); v.add_child(UI.label(e.wer, 18, Color("8fe0a4"), UI.bold)); v.add_child(_para(l.schritt(k).get("z", "Hat etwas auf dem Herzen. Sprich mit ihm oder ihr"), 15, UI.PAPER)); _knopf(v, "Wegpunkt setzen", Color("2a3642"), func() -> void: game.wegpunkt = l.ort(k) + Vector3(0, 2.4, 0); game.close_phone())
	screen.add_child(_para("Goldene Tauben: %d von %d gefunden. Sie glitzern auf den Dächern. Jede bringt 300 $ und 100 Follower." % [l.tauben.size(), Leben.TAUBEN.size()], 15, Color("ffd35a")))

func _jobs() -> void:
	var j := game.jobs
	if j.cur != "": var v := _card(UI.PAPER); v.add_child(UI.label("Läuft: " + str(Jobs.LIST[j.cur].title), 21, UI.BLUE, UI.bold)); v.add_child(_para(j.line, 16, UI.INK)); var b := UI.button("Abbrechen", Color("8d2114"), 17); b.pressed.connect(func() -> void: j.cancel(); refresh()); v.add_child(b)
	for k: String in Jobs.LIST:
		var e: Dictionary = Jobs.LIST[k]; var v := _card(); v.add_child(UI.label("%s  (%s)" % [e.title, e.by], 20, UI.PAPER, UI.bold)); v.add_child(_para(e.text, 15, Color("cfd9e2"))); var b := UI.button("Annehmen: " + str(e.pay), UI.ORANGE, 17); b.disabled = j.cur != ""; v.add_child(b)
		b.pressed.connect(func() -> void:
			j.start(k)
			if j.cur != "": game.close_phone()
			else: refresh())

func _basteln() -> void:
	var bench := game.near_bench(); var inv := game.player.inv
	screen.add_child(_para("Aus Schrott, Schwarzpulver und Fundstücken wird Brauchbares." + ("" if bench else " Mehr geht direkt neben einer Werkbank, eine steht in deinem Wohnwagen."), 15, Color("9fb0bf"))); var ok: Array = []; var no: Array = []
	for r: Dictionary in DB.recipes: (ok if inv.can_craft(r, bench) else no).append(r)
	for r: Dictionary in ok + no:
		var id := DB.id(r.out); var teile: Array[String] = []
		for k: String in r.inp: teile.append("%d/%d %s" % [inv.count(DB.id(k)), int(r.inp[k]), DB.item_name(DB.id(k))])
		_zeile(screen, id, "%s%s" % [DB.item_name(id), " ×%d" % int(r.n) if r.n > 1 else ""], ", ".join(teile), "bauen", r in ok, func() -> void: Sfx.play("fertig", .5); inv.craft(r), "Werkbank" if r.bench and not bench else "")

# ---------- Karte ----------
func _karte() -> void:
	var s := karte.size
	if s.x < 60 or s.y < 60: return
	var z := minf(s.x / 384.0, s.y / 384.0) * (1.25 if s.x > s.y * 1.3 else 1.0); var m := s * .5; var pp := game.player.pos()
	if z * 384 > s.y: m.y = s.y * .5 - clampf(pp.z, -192 + s.y * .5 / z, 192 - s.y * .5 / z) * z
	_tf = Transform2D(0, Vector2(z, z), 0, m); karte.draw_rect(Rect2(Vector2.ZERO, s), Color("2a66a0")); karte.draw_set_transform_matrix(_tf); karte.draw_texture_rect(MiniMap.bild, Rect2(-192, -192, 384, 384), false); game.minimap.viertel(karte, .24); karte.draw_set_transform_matrix(Transform2D.IDENTITY)
	for v: Array in [["bank", Vector2(-40, -120)], ["villen", Vector2(-160, -30)], ["kiez", Vector2(0, -20)], ["hafen", Vector2(160, -50)], ["neon", Vector2(0, 140)]]: var q := _tf * (v[1] as Vector2); for o: int in [2, 0]: karte.draw_string(UI.bold, q + Vector2(-100, o), Karte.VIERTEL[v[0]], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Color(0, 0, 0, .6) if o else UI.YELLOW if game.reich.meins(v[0]) else UI.PAPER)
	game.minimap.punkte(karte, _tf, 1.0); game.minimap.ziele(karte, _tf, Rect2(Vector2.ZERO, s).grow(-10)); var a := _tf * Vector2(pp.x, pp.z); var d := Vector2(-sin(game.player.yaw), -cos(game.player.yaw)); var n := d.orthogonal()
	karte.draw_colored_polygon(PackedVector2Array([a + d * 13, a - d * 8 + n * 8, a - d * 3, a - d * 8 - n * 8]), UI.PAPER); karte.draw_polyline(PackedVector2Array([a + d * 13, a - d * 8 + n * 8, a - d * 3, a - d * 8 - n * 8, a + d * 13]), UI.INK, 2, true)
	var y := s.y - 14; karte.draw_style_box(UI.sb(Color(UI.INK, .8), 8), Rect2(4, y - 90, 212, 100))
	for e: Array in [["Tippen setzt einen Wegpunkt", Color("d06bff")], ["Auftrag", UI.YELLOW], ["Zuhause", Color("49b56d")], ["Mannis Werkstatt", Color("ff8a1f")], ["Hauptquartiere der Gangs", UI.PAPER]]: karte.draw_circle(Vector2(12, y - 5), 5, e[1]); karte.draw_string(UI.semi, Vector2(24, y + 1), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, .7)); karte.draw_string(UI.semi, Vector2(23, y), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.PAPER); y -= 19
func _karte_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
	var p: Vector2 = _tf.affine_inverse() * e.position
	if game.wegpunkt != Vector3.INF and Vector2(game.wegpunkt.x, game.wegpunkt.z).distance_to(p) < 12: game.wegpunkt = Vector3.INF
	else: game.wegpunkt = Vector3(clampf(p.x, -190, 190), 28, clampf(p.y, -190, 190))
	Sfx.play("klick"); karte.queue_redraw()

# ---------- Tasche ----------
func _r(i: int) -> Rect2: var y := 3 if i < 9 else (i / 9 - 1); return Rect2((i % 9) * C, y * C + (14 if i < 9 else 0), C - 5, C - 5)
func _draw_grid() -> void:
	for i in 36: var r := _r(i); grid.draw_style_box(UI.sb(UI.YELLOW if i == hover else Color("5d6b7a") if i >= 9 else Color("7d8b99"), 7), r); Hud.slot(grid, r, game.player.inv.slots[i])
	if hand[0]: Hud.slot(grid, Rect2(grid.get_local_mouse_position() - Vector2(28, 28), Vector2(56, 56)), hand)
func _grid_input(e: InputEvent) -> void:
	var sl := game.player.inv.slots
	if e is InputEventMouse:
		hover = -1
		for i in 36: if _r(i).has_point(e.position): hover = i
		if hover >= 0 and sl[hover][0]: var it: Dictionary = DB.items[sl[hover][0]]; info.text = "%s\n%s" % [it.name, it.info]
	if e is InputEventMouseButton and e.pressed and hover >= 0:
		var s: Array = sl[hover]
		if e.button_index == MOUSE_BUTTON_LEFT:
			if hand[0] == s[0] and hand[0]:
				var k: int = mini(hand[1], int(DB.items[s[0]].get("stack", 99)) - s[1]); s[1] += k; hand[1] -= k; if hand[1] <= 0: hand = [0, 0]
			else: sl[hover] = hand; hand = s
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if hand[0] == 0 and s[0]:
				var k: int = ceili(s[1] / 2.0); hand = [s[0], k]; s[1] -= k
				if s[1] == 0: s[0] = 0
			elif hand[0] and (s[0] == 0 or s[0] == hand[0]): s[0] = hand[0]; s[1] += 1; hand[1] -= 1; if hand[1] <= 0: hand = [0, 0]
		Bus.inventory_changed.emit()
	grid.queue_redraw()
func _process(_d2: float) -> void:
	if visible and hand[0]: grid.queue_redraw()
