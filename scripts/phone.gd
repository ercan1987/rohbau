class_name Phone
extends Control
## Inventar links, Baustellen-Handy rechts (Baupläne, Aufträge, Geräte)
var game: Main
var tab := 0
var cat := "Alle"
var hand := [0, 0]
var grid: Control
var screen: VBoxContainer
var scroll: ScrollContainer
var tabs: Array[Button] = []
var info: Label
var hover := -1
var C := 58.0
const CATS := ["Alle", "Bauen", "Strom", "Werkzeug", "Teile"]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false
	build()
	Bus.inventory_changed.connect(func() -> void: if visible: refresh())
	Bus.power_changed.connect(func() -> void: if visible and tab == 2: refresh())

var mat_box: Control
## Handy-Aufbau: Reiter links, Inhalt füllt den Bildschirm. Das Material ist ein eigener Reiter
func _build_touch() -> void:
	var sf := game.safe; var full := get_viewport_rect().size
	var ph := PanelContainer.new(); var ps := UI.box(Color("10161d"), 18, 9); ps.set_border_width_all(2); ps.border_color = Color("39434e"); ph.add_theme_stylebox_override("panel", ps)
	ph.position = sf.position + Vector2(6, 6); ph.size = sf.size - Vector2(12, 12); add_child(ph)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); ph.add_child(row)
	var tb := VBoxContainer.new(); tb.add_theme_constant_override("separation", 4); tb.custom_minimum_size.x = 104; row.add_child(tb)
	for i: int in [6, 1, 0, 3, 4, 2, 5]:
		var b := UI.button(["Ziel", "Bauen", "Geräte", "Jobs", "Manni", "Feed", "Material"][i], UI.BLUE, 17); b.size_flags_vertical = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: tab = i; scroll.scroll_vertical = 0; refresh()); tb.add_child(b); b.set_meta("tab", i); tabs.append(b)
	var x := UI.button("Schließen", UI.ORANGE, 17); x.size_flags_vertical = SIZE_EXPAND_FILL; x.pressed.connect(func() -> void: game.close_phone()); tb.add_child(x)
	scroll = ScrollContainer.new(); scroll.size_flags_horizontal = SIZE_EXPAND_FILL; scroll.scroll_deadzone = 10; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; row.add_child(scroll)
	screen = VBoxContainer.new(); screen.size_flags_horizontal = SIZE_EXPAND_FILL; screen.add_theme_constant_override("separation", 6); scroll.add_child(screen)
	mat_box = VBoxContainer.new(); mat_box.size_flags_horizontal = SIZE_EXPAND_FILL; mat_box.add_theme_constant_override("separation", 8); row.add_child(mat_box)
	mat_box.add_child(UI.label("Tippen nimmt etwas auf, nochmal tippen legt es ab. Die untere Reihe ist deine Schnellleiste.", 14, Color("9fb0bf")))
	C = clampf(minf((sf.size.x - 160) / 9.0, (sf.size.y - 130) / 4.0), 40, 64)
	grid = Control.new(); grid.custom_minimum_size = Vector2(C * 9, C * 4 + 14); grid.size_flags_horizontal = SIZE_SHRINK_CENTER; mat_box.add_child(grid)
	info = UI.label("", 15, UI.PAPER); info.custom_minimum_size = Vector2(C * 9, 50); info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mat_box.add_child(info)
	grid.draw.connect(_draw_grid); grid.gui_input.connect(_grid_input)

func build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	tabs.clear(); hover = -1; mat_box = null
	var dim := ColorRect.new(); dim.color = Color(.04, .07, .1, .6); dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(dim)
	if game.touch.on: _build_touch(); return
	if tab == 6: tab = 1
	C = 58.0
	var row := HBoxContainer.new(); row.set_anchors_and_offsets_preset(PRESET_CENTER); row.grow_horizontal = GROW_DIRECTION_BOTH; row.grow_vertical = GROW_DIRECTION_BOTH; row.add_theme_constant_override("separation", 26); add_child(row)
	var left := PanelContainer.new(); left.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 10, 18)); row.add_child(left)
	var lv := VBoxContainer.new(); lv.add_theme_constant_override("separation", 10); left.add_child(lv)
	lv.add_child(UI.label("Dein Material", 30, UI.INK, UI.bold))
	grid = Control.new(); grid.custom_minimum_size = Vector2(C * 9, C * 4 + 14); lv.add_child(grid)
	grid.draw.connect(_draw_grid); grid.gui_input.connect(_grid_input); grid.mouse_exited.connect(func() -> void: hover = -1; grid.queue_redraw())
	info = UI.label("", 16, Color("4c5865")); info.custom_minimum_size = Vector2(C * 9, 66); info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lv.add_child(info)
	var ph := PanelContainer.new(); var ps := UI.box(Color("10161d"), 30, 14); ps.set_border_width_all(3); ps.border_color = Color("39434e"); ph.add_theme_stylebox_override("panel", ps); row.add_child(ph)
	var pv := VBoxContainer.new(); pv.custom_minimum_size = Vector2(520, 560); pv.add_theme_constant_override("separation", 10); ph.add_child(pv)
	var tb := HBoxContainer.new(); tb.add_theme_constant_override("separation", 6); pv.add_child(tb)
	for i in 6:
		var b := UI.button(["Ziel", "Bauen", "Geräte", "Jobs", "Manni", "Feed"][i], UI.BLUE, 17); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: tab = i; refresh()); tb.add_child(b); b.set_meta("tab", i); tabs.append(b)
	scroll = ScrollContainer.new(); scroll.size_flags_vertical = SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pv.add_child(scroll)
	screen = VBoxContainer.new(); screen.size_flags_horizontal = SIZE_EXPAND_FILL; screen.add_theme_constant_override("separation", 6); scroll.add_child(screen)

func open(t := 1) -> void: tab = t; visible = true; refresh()

func close() -> void:
	visible = false
	if hand[0]: game.fx.drop(game.player.eye(), hand[0], game.player.inv.add(hand[0], hand[1])); hand = [0, 0]

func _r(i: int) -> Rect2:
	var y := 3 if i < 9 else (i / 9 - 1)
	return Rect2((i % 9) * C, y * C + (14 if i < 9 else 0), C - 5, C - 5)

func _draw_grid() -> void:
	for i in 36:
		var r := _r(i)
		grid.draw_style_box(UI.sb(UI.YELLOW if i == hover else Color("d5dade") if i >= 9 else Color("b9c6d3"), 7), r)
		Hud.slot(grid, r, game.player.inv.slots[i])
	if hand[0]: Hud.slot(grid, Rect2(grid.get_local_mouse_position() - Vector2(28, 28), Vector2(56, 56)), hand)

func _grid_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		hover = -1
		for i in 36: if _r(i).has_point(e.position): hover = i
		if hover >= 0 and game.player.inv.slots[hover][0]:
			var it: Dictionary = DB.items[game.player.inv.slots[hover][0]]
			info.text = "%s\n%s%s" % [it.name, it.info, (" · " if it.info != "" else "") + "Woher: " + it.src if it.get("src", "") != "" else ""]
	if e is InputEventMouseButton and e.pressed and hover >= 0:
		var s: Array = game.player.inv.slots[hover]
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.shift_pressed and s[0] and hand[0] == 0: _quick(hover)
			elif hand[0] == s[0] and hand[0]:
				var k: int = mini(hand[1], int(DB.items[s[0]].get("stack", 99)) - s[1]); s[1] += k; hand[1] -= k
				if hand[1] <= 0: hand = [0, 0]
			else: game.player.inv.slots[hover] = hand; hand = s
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if hand[0] == 0 and s[0]:
				var k: int = ceili(s[1] / 2.0); hand = [s[0], k]; s[1] -= k
				if s[1] == 0: s[0] = 0
			elif hand[0] and (s[0] == 0 or s[0] == hand[0]):
				s[0] = hand[0]; s[1] += 1; hand[1] -= 1
				if hand[1] <= 0: hand = [0, 0]
		Bus.inventory_changed.emit()
	grid.queue_redraw()

func _quick(i: int) -> void:
	var sl := game.player.inv.slots; var a := range(9, 36) if i < 9 else range(0, 9)
	for j: int in a:
		if sl[j][0] == 0: var t: Array = sl[j]; sl[j] = sl[i]; sl[i] = t; return

func _process(_d: float) -> void:
	if visible and hand[0]: grid.queue_redraw()

func refresh() -> void:
	grid.queue_redraw()
	for b in tabs: b.modulate = Color.WHITE if b.get_meta("tab") == tab else Color(.55, .6, .68)
	if mat_box: mat_box.visible = tab == 6; scroll.visible = tab != 6
	var keep := scroll.scroll_vertical
	for c in screen.get_children(): screen.remove_child(c); c.queue_free()
	match tab:
		0: _quests()
		1: _recipes()
		2: _devices()
		3: _jobs()
		4: _manni()
		5: _feed()
	if game.touch.on: _let_scroll(screen)
	await get_tree().process_frame
	scroll.scroll_vertical = keep

## Knöpfe geben Wischgesten an die Liste weiter
func _let_scroll(n: Node) -> void:
	for c in n.get_children():
		if c is Control and c.mouse_filter == MOUSE_FILTER_STOP: c.mouse_filter = MOUSE_FILTER_PASS
		_let_scroll(c)

func _recipes() -> void:
	var bench := game.near_bench()
	var cr := HBoxContainer.new(); cr.add_theme_constant_override("separation", 4); screen.add_child(cr)
	for c: String in CATS:
		var b := UI.button(c, UI.ORANGE if c == cat else Color("2a3642"), 16); b.pressed.connect(func() -> void: cat = c; refresh()); cr.add_child(b)
	if not bench: screen.add_child(UI.label("Mehr geht direkt neben einer Werkbank.", 15, Color("9fb0bf")))
	var pin: Array = game.quests.current().get("craft", [])
	if pin.size() and cat == "Alle":
		screen.add_child(UI.label("Für deinen Auftrag", 20, UI.YELLOW, UI.bold))
		for k: String in pin:
			for r: Dictionary in DB.recipes: if r.out == k: screen.add_child(_recipe(r, bench, true))
		screen.add_child(UI.label("Alle Baupläne", 20, UI.PAPER, UI.bold))
	var ok: Array = []; var no: Array = []; var locked := 0
	for r: Dictionary in DB.recipes:
		if cat != "Alle" and r.cat != cat: continue
		if not game.player.inv.is_known(r): locked += 1; continue
		if game.player.inv.can_craft(r, bench): ok.append(r)
		elif not r.bench or bench: no.append(r)
	for r: Dictionary in ok + no: screen.add_child(_recipe(r, bench))
	if locked: 
		var l := UI.label("%d Baupläne sind noch unbekannt. Zerlege Geräte, um sie zu lernen." % locked, 15, Color("9fb0bf")); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; screen.add_child(l)

func _recipe(r: Dictionary, bench: bool, pinned := false) -> Control:
	var id := DB.id(r.out); var can := game.player.inv.can_craft(r, bench)
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 62); b.disabled = not can; b.focus_mode = Control.FOCUS_NONE
	for st: Array in [["normal", Color("24405a")], ["hover", Color("2f5679")], ["pressed", Color("1b3146")], ["disabled", Color("1a222b")]]: b.add_theme_stylebox_override(st[0], UI.box(st[1], 9))
	if pinned:
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			var bx := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat; bx.set_border_width_all(2); bx.border_color = UI.YELLOW; b.add_theme_stylebox_override(st, bx)
	var why := ""
	if not can: why = "unbekannter Bauplan, zerlege Geräte" if not game.player.inv.is_known(r) else "nur an der Werkbank" if r.bench and not bench else ""
	b.tooltip_text = DB.items[id].info
	b.pressed.connect(func() -> void: Sfx.play("fertig", .5); game.player.inv.craft(r))
	b.draw.connect(func() -> void:
		var a := 1.0 if can else .5
		b.draw_texture_rect(DB.icons[id], Rect2(8, 7, 48, 48), false, Color(1, 1, 1, a))
		b.draw_string(UI.semi, Vector2(66, 26), "%s%s" % [DB.item_name(id), "  ×%d" % int(r.n) if r.n > 1 else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(UI.PAPER, a))
		if why != "": b.draw_string(UI.semi, Vector2(0, 26), why, HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 12, 15, Color("ffb59d"))
		var x := 66.0
		for k: String in r.inp:
			var iid := DB.id(k); var have := game.player.inv.count(iid); var need := int(r.inp[k])
			b.draw_texture_rect(DB.icons[iid], Rect2(x, 32, 24, 24), false, Color(1, 1, 1, .95))
			var t := "%d/%d" % [have, need]
			b.draw_string(UI.semi, Vector2(x + 27, 50), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("8fe0a4") if have >= need else Color("ff9d85"))
			x += 36 + UI.semi.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	return b

func _quests() -> void:
	var g := UI.label("Dein Ziel: Bau den Fernsehturm fertig und übernimm die Bauleitung.", 19, UI.YELLOW, UI.semi); g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; screen.add_child(g)
	var qs := game.quests; var cur := qs.current()
	for c in 5:
		var state := 1 if not cur.is_empty() and cur.ch == c else 2 if cur.is_empty() or cur.ch > c else 0
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(UI.PAPER if state == 1 else Color("1a222b"), 9, 12)); screen.add_child(p)
		var v := VBoxContainer.new(); p.add_child(v)
		v.add_child(UI.label("%d. %s%s" % [c + 1, Quests.CHAPTERS[c], "  geschafft" if state == 2 else ""], 21, UI.BLUE if state == 1 else Color("8fe0a4") if state == 2 else UI.GREY, UI.bold))
		if state != 1: continue
		for i in Quests.LIST.size():
			var q := Quests.LIST[i]
			if q.ch != c: continue
			v.add_child(UI.label(("Fertig: " if i < qs.idx else "Jetzt: " if i == qs.idx else "Danach: ") + q.title, 17, Color("2b8a57") if i < qs.idx else UI.INK if i == qs.idx else UI.GREY))
			if i == qs.idx:
				for s: Array in q.steps:
					var st := qs.state(s); var l := UI.label("   %s%s" % [UI.t(s[0]), "  (%d/%d)" % [st[0], st[1]] if st[1] > 1 else "  (erledigt)" if st[0] >= st[1] else ""], 15, Color("4c5865")); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	screen.add_child(UI.label("Gefallen erledigt: %d   Bauplätze fertig: %d von 5" % [qs.count.get("gefallen", 0), game.sites.done.size()], 16, Color("cfd9e2")))

func _para(t: String, sz: int, col: Color) -> Label:
	var l := UI.label(t, sz, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _card(col := Color("1a222b")) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(col, 9, 12)); screen.add_child(p)
	var v := VBoxContainer.new(); p.add_child(v)
	return v

func _jobs() -> void:
	screen.add_child(UI.label("Dein Geld: %d €" % game.money, 22, Color("8fe0a4"), UI.bold))
	var j := game.jobs
	if j.cur != "":
		var v := _card(UI.PAPER); v.add_child(UI.label("Läuft: " + str(Jobs.LIST[j.cur].title), 21, UI.BLUE, UI.bold)); v.add_child(_para(j.line, 16, UI.INK))
		var b := UI.button("Abbrechen", Color("8d2114"), 17); b.pressed.connect(func() -> void: j.cancel(); refresh()); v.add_child(b)
	for k: String in Jobs.LIST:
		var e: Dictionary = Jobs.LIST[k]; var v := _card()
		v.add_child(UI.label("%s  (%s)" % [e.title, e.by], 20, UI.PAPER, UI.bold)); v.add_child(_para(e.text, 15, Color("cfd9e2")))
		var b := UI.button("Annehmen: " + str(e.pay), UI.ORANGE, 17); b.disabled = j.cur != ""; v.add_child(b)
		b.pressed.connect(func() -> void:
			j.start(k)
			if j.cur != "": game.close_phone()
			else: refresh())

func _manni() -> void:
	screen.add_child(UI.label("Dein Geld: %d €" % game.money, 22, Color("8fe0a4"), UI.bold))
	if game.player.pos().distance_to(Jobs.MANNI) > 9:
		screen.add_child(_para("Mannis Werkstatt ist der orange Punkt auf deiner Karte. Am Tresen kaufst und verkaufst du. Fährst du mit einem Auto hinein, lackiert er es um: Danach erkennt dich die Polizei nicht mehr. Kosten: 50 €, das erste Mal gratis.", 17, UI.PAPER)); return
	screen.add_child(UI.label("Kaufen", 20, UI.YELLOW, UI.bold))
	for e: Array in Jobs.SHOP: _shop_row(DB.id(e[0]), "%s%s" % [DB.item_name(DB.id(e[0])), " ×%d" % e[1] if e[1] > 1 else ""], "%d €" % e[2], game.money >= e[2], func() -> void: game.jobs.buy(e); refresh())
	for i in Player.OUTFITS.size():
		if i in game.player.owned: continue
		var o := Player.OUTFITS[i]; _shop_row(73, "Outfit: " + str(o.name), "%d €" % o.price, game.money >= o.price, func() -> void: game.money -= o.price; game.player.owned.append(i); game.player.dress(i); Sfx.play("kasse"); refresh())
	screen.add_child(UI.label("Verkaufen", 20, UI.YELLOW, UI.bold))
	for k: String in Jobs.SELL:
		var n := game.player.inv.count(DB.id(k))
		if n > 0: _shop_row(DB.id(k), "%d × %s" % [n, DB.item_name(DB.id(k))], "+%d €" % (n * Jobs.SELL[k]), true, func() -> void: game.jobs.sell(k); refresh())

func _shop_row(id: int, t: String, price: String, can: bool, f: Callable) -> void:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 50); b.disabled = not can; b.focus_mode = Control.FOCUS_NONE
	for st: Array in [["normal", Color("24405a")], ["hover", Color("2f5679")], ["pressed", Color("1b3146")], ["disabled", Color("1a222b")]]: b.add_theme_stylebox_override(st[0], UI.box(st[1], 9))
	b.pressed.connect(f); screen.add_child(b)
	b.draw.connect(func() -> void:
		var a := 1.0 if can else .5
		b.draw_texture_rect(DB.icons[id], Rect2(8, 5, 40, 40), false, Color(1, 1, 1, a)); b.draw_string(UI.semi, Vector2(58, 32), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(UI.PAPER, a))
		b.draw_string(UI.bold, Vector2(0, 32), price, HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 14, 20, Color("8fe0a4") if can else Color("ff9d85")))

func _feed() -> void:
	screen.add_child(UI.label("Baustellen-Feed", 22, UI.YELLOW, UI.bold))
	if game.feed.is_empty(): screen.add_child(_para("Noch nichts los. Mach etwas, worüber die Leute reden.", 16, Color("9fb0bf")))
	for i in range(game.feed.size() - 1, -1, -1):
		var e: Array = game.feed[i]; var v := _card(); v.add_child(UI.label(e[0], 18, Color("7fd8f0"), UI.bold)); v.add_child(_para(e[1], 16, UI.PAPER)); v.add_child(UI.label("%d Leuten gefällt das, %s" % [e[2], e[3]], 13, UI.GREY))

func _devices() -> void:
	var pw := game.power; var n := {"gen": 0, "lamp": 0, "on": 0}
	for p: Vector3i in pw.parts:
		var id: int = pw.parts[p]
		if id in [45, 46]: n.gen += 1
		if id in [48, 49]: n.lamp += 1
		if id == 49: n.on += 1
	screen.add_child(UI.label("%d Stromquellen, %d von %d Strahlern leuchten" % [n.gen, n.on, n.lamp], 17, Color("cfd9e2")))
	if pw.overload: screen.add_child(UI.label("Überlast: mehr Quellen anschließen", 17, Color("ff9d85")))
	var any := false
	for p: Vector3i in pw.parts.keys():
		var id: int = pw.parts[p]
		if id == 45:
			any = true; screen.add_child(UI.label("Generator bei %d, %d: noch %d s Benzin" % [p.x, p.z, int(pw.fuel.get(p, 0.0))], 16))
		if id in [50, 51]:
			any = true
			var b := UI.button("Schalter bei %d, %d ist %s" % [p.x, p.z, "an" if id == 51 else "aus"], Color("2b8a57") if id == 51 else Color("3a4753"), 18)
			b.pressed.connect(func() -> void: pw.toggle(p); refresh()); screen.add_child(b)
	if not any:
		var l := UI.label("Noch keine Geräte. Schalter und Generatoren tauchen hier auf und lassen sich von überall bedienen.", 16, Color("9fb0bf")); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; screen.add_child(l)
