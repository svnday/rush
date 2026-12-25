class_name Menus extends CanvasLayer
## Every menu screen. Immediate mode: each screen draws itself and registers its items; keyboard, mouse and gamepad all act on those.

signal start(cfg: Dictionary)
signal resume
signal open_map
signal end_shift
signal to_title
signal picked(i: int)
signal reroll
signal quit
signal settings_changed

const LENGTHS := [300, 600, 1200]
const BACK_TO := {"setup": "title", "shop": "title", "how": "title", "settings": "title", "credits": "title"}
var screen := ""
var canvas := Node2D.new()
var items: Array[Dictionary] = []      # {id, r, act, adj} from the last draw
var cur := ""                          # id of the selected item
var run: Run
var result: Dictionary = {}
var fresh: Dictionary = {}             # new personal bests on the results screen
var _return := ""                      # where BACK leads, when it is not the default
var _armed := ""                       # an item waiting for a second press
var _note := ""
var _age := 0.0
var _note_t := 0.0
var _dir := ""                         # direction being held, for repeat
var _rep := 0.0
var _hot := false                      # the pointer is over an item

func _init() -> void: layer = 30; add_child(canvas); canvas.draw.connect(_paint); visible = false

func show_screen(s: String, sel := "", back := "") -> void:
	screen = s; cur = sel; _return = back; _armed = ""; _note = ""; _note_t = 0; _age = 0; _dir = ""; items = []; visible = s != ""; canvas.queue_redraw()
func hide_all() -> void: show_screen("")
## True while a menu covers the shift.
func busy() -> bool: return screen != ""

func _process(dt: float) -> void:
	if screen == "": return
	var s := UI.scale_now(); scale = Vector2(s, s); _age += dt; _note_t -= dt; canvas.queue_redraw()
	for d: String in ["left", "right", "up", "down"]:
		if Input.is_action_just_pressed(d): _dir = d; _rep = 0.38; _nav(d); return
	if _dir != "" and Input.is_action_pressed(_dir):
		_rep -= dt
		if _rep <= 0: _rep = 0.11; _nav(_dir)
	else: _dir = ""

## Input passed on by Main while a menu is open.
func handle(e: InputEvent) -> bool:
	if screen == "upgrade" and _age < 0.35: return true
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var p := (e as InputEventMouse).position / UI.scale_now(); _hot = false
		for it in items:
			if (it.r as Rect2).has_point(p):
				_hot = true
				if cur != it.id: cur = it.id; _armed = ""; _hover(e)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _hot:
			var it := _item(cur)
			if it.adj.is_valid(): it.adj.call(1 if p.x > it.r.get_center().x else -1); Sound.ui("click")
			else: _press()
		return true
	if screen == "upgrade":
		for i in 4:
			if e.is_action_pressed("pick%d" % (i + 1)) and i < run.offer.size(): picked.emit(i); return true
		if e.is_action_pressed("reroll") and run.rerolls > 0: reroll.emit(); return true
	if e.is_action_pressed("ok"): _press(); return true
	if e.is_action_pressed("back") or (screen == "pause" and e.is_action_pressed("pause")): _back(); return true
	return false
func _hover(e: InputEvent) -> void:
	if e is InputEventMouseMotion: Sound.ui("click")

func _item(id: String) -> Dictionary:
	for it in items:
		if it.id == id: return it
	return {}
func _press() -> void:
	var it := _item(cur)
	if it.is_empty(): return
	if it.adj.is_valid(): it.adj.call(1); Sound.ui("click")
	elif it.act.is_valid(): it.act.call()
func _back() -> void:
	match screen:
		"title", "upgrade": return
		"pause": Sound.ui("click"); resume.emit()
		"results": Sound.ui("click"); to_title.emit()
		_: Sound.ui("click"); Save.flush(); show_screen(_return if _return != "" else BACK_TO.get(screen, "title"))

## Moves to the closest item in a direction; wraps around at the ends.
func _nav(d: String) -> void:
	var it := _item(cur)
	if it.is_empty():
		if not items.is_empty(): cur = items[0].id
		return
	if it.adj.is_valid() and d in ["left", "right"]: it.adj.call(1 if d == "right" else -1); Sound.ui("click"); return
	var v: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[d]; var a: Rect2 = it.r; var best := 1e9; var to := ""; var far := 1e9; var wrap_to := ""
	for q in items:
		if q.id == cur: continue
		var b: Rect2 = q.r; var o := b.get_center() - a.get_center(); var along := o.dot(v); var off := 0.0
		if v.x != 0: off = maxf(0, maxf(b.position.y - a.end.y, a.position.y - b.end.y) + 1) * 3 + absf(o.y) * 0.3
		else: off = maxf(0, maxf(b.position.x - a.end.x, a.position.x - b.end.x) + 1) * 3 + absf(o.x) * 0.3
		if along > 4 and along + off < best: best = along + off; to = q.id
		if along < -4 and along + off * 3 < far and v.x == 0: far = along + off * 3; wrap_to = q.id
	if to == "": to = wrap_to
	if to != "": cur = to; _armed = ""; Sound.ui("click")

# ---- building blocks
func _add(id: String, r: Rect2, act := Callable(), adj := Callable()) -> bool:
	items.append({"id": id, "r": r, "act": act, "adj": adj})
	if cur == "": cur = id
	return cur == id
func _button(id: String, r: Rect2, label: String, act: Callable, use_big := false, note := "") -> void:
	var on := _add(id, r, act); var c := canvas; UI.panel(c, r, UI.YEL if on else UI.GOLD, UI.YEL if on else UI.PANEL); var h := 14.0 if use_big else 7.0; var y := r.position.y + floorf((r.size.y - h) * 0.5) - (2.0 if use_big else 1.0)
	if note == "": UI.text_c(c, Vector2(r.get_center().x, y), label, UI.INK if on else UI.CREAM, use_big)
	else: UI.text(c, Vector2(r.position.x + 8, y), label, UI.INK if on else UI.CREAM, use_big); UI.text_r(c, Vector2(r.end.x - 8, floorf(r.get_center().y) - 4), note, UI.INK if on else UI.GRN)
func _say(s: String) -> void: _note = s; _note_t = 3
func _dim(z: Vector2, a := 0.7) -> void: canvas.draw_rect(Rect2(Vector2.ZERO, z + Vector2.ONE), Color(UI.INK, a))
func _head(o: Vector2, s: String) -> void:
	UI.text(canvas, o + Vector2(14, 8), s, UI.YEL, true); UI.text_r(canvas, o + Vector2(606, 13), "BANK $%d" % Save.bank, UI.GRN)
func _foot(o: Vector2, s := "") -> void:
	var t := _note if _note_t > 0 else (s if s != "" else UI.keys("ARROWS: CHOOSE   ENTER: OK   ESC: BACK", "STICK: CHOOSE   A: OK   B: BACK"))
	UI.text_c(canvas, o + Vector2(310, 323), t, UI.YEL if _note_t > 0 else UI.DIM)

## Buys something that is unlocked once; the first press asks, the second pays.
func _unlock(id: String, name: String, cost: int, list: String, value: Variant, ask := true) -> bool:
	if Save.bank < cost: _say("%s COSTS $%d. YOU HAVE $%d." % [name, cost, Save.bank]); Sound.ui("deny"); return false
	if ask and _armed != id: _armed = id; _say("PRESS AGAIN TO BUY %s FOR $%d" % [name, cost]); Sound.ui("click"); return false
	Save.bank -= cost; (Save.data[list] as Array).append(value); Save.flush(); _armed = ""; _say("%s IS YOURS" % name); Sound.ui("cash"); return true

func _paint() -> void:
	if screen == "": return
	items = []; var z := UI.size(); var o := ((z - Vector2(620, 340)) * 0.5).floor()
	match screen:
		"title": _title(z)
		"setup": _setup(z, o)
		"shop": _shop(z, o)
		"how": _how(z, o)
		"settings": _settings(z, o)
		"credits": _credits(z, o)
		"pause": _pause(z)
		"upgrade": _upgrade(z)
		"results": _results(z)
	if _item(cur).is_empty() and not items.is_empty(): cur = items[0].id

# ---- title
func logo(o: Vector2) -> void:
	var c := canvas; var r := Rect2(o, Vector2(236, 92))
	for i in 4: c.draw_rect(Rect2(o.x - 26 - (i % 2) * 14, o.y + 24 + i * 17, 20 + (i % 2) * 8, 3), UI.CREAM)
	c.draw_rect(Rect2(r.position + Vector2(6, 7), r.size), Color(UI.INK, 0.55)); c.draw_rect(r.grow(3), UI.INK); c.draw_rect(r, UI.BOX); c.draw_rect(Rect2(o, Vector2(236, 12)), UI.BOX2); c.draw_rect(Rect2(o + Vector2(0, 12), Vector2(236, 2)), Color8(168, 34, 40)); c.draw_rect(Rect2(o + Vector2(0, 88), Vector2(236, 4)), Color8(168, 34, 40))
	c.draw_set_transform(o + Vector2(16, 12), 0, Vector2(4, 4)); UI.text(c, Vector2(1, 1), "RUSH", Color8(140, 26, 36), true); UI.text(c, Vector2.ZERO, "RUSH", UI.CREAM, true); c.draw_set_transform(Vector2.ZERO)
func _title(z: Vector2) -> void:
	var c := canvas; var x := 40.0; logo(Vector2(x, 34)); var y := 146.0
	UI.text_o(c, Vector2(x, 134), "ONE BIKE. ONE BAG. ALL OF MANHATTAN.")
	for q: Array in [["go", "START SHIFT", func() -> void: _open("setup", "start"), ""], ["shop", "BIKE SHOP", func() -> void: _open("shop"), "$%d" % Save.bank], ["how", "HOW TO PLAY", func() -> void: _open("how"), ""], ["settings", "SETTINGS", func() -> void: _open("settings"), ""], ["credits", "CREDITS", func() -> void: _open("credits"), ""], ["quit", "QUIT", func() -> void: quit.emit(), ""]]:
		_button(q[0], Rect2(x, y + 6, 200, 26), q[1], q[2], true, q[3] if q[3] != "" else " "); y += 30
	var credit := City.get_city().credit; c.draw_rect(Rect2(0, z.y - 15, z.x + 1, 16), Color(UI.INK, 0.85)); UI.text(c, Vector2(8, z.y - 11), credit, UI.CREAM); UI.text_r(c, Vector2(z.x - 8, z.y - 11), "V" + str(ProjectSettings.get_setting("application/config/version", "")), UI.DIM)
	if Save.data.best.tips > 0:
		var s := "BEST SHIFT: $%d IN TIPS, %d DELIVERIES" % [Save.data.best.tips, Save.data.best.done]; c.draw_rect(Rect2(z.x - UI.text_w(s) - 18, 8, UI.text_w(s) + 10, 14), UI.PANEL); UI.text_r(c, Vector2(z.x - 13, 11), s, UI.YEL)
func _open(s: String, sel := "") -> void: Sound.ui("click"); show_screen(s, sel, screen if screen == "results" else "")

# ---- shift setup
func config() -> Dictionary:
	var l: Dictionary = Save.data.last
	return {"length": float(Save.settings.shift_len), "hood": l.hood, "rider": int(l.rider), "bike": l.bike, "perks": (Save.data.perks as Dictionary).duplicate(), "seed": 0}
func _choose(key: String, v: Variant) -> void: Save.data.last[key] = v; Sound.ui("click")
func _start() -> void: Sound.ui("cash"); Save.flush(); start.emit(config())

func _card(id: String, r: Rect2, chosen: bool, act: Callable) -> bool:
	var on := _add(id, r, act); UI.panel(canvas, r, UI.YEL if on else (UI.GRN if chosen else Color8(98, 84, 82)), Color8(66, 56, 88) if on else UI.PANEL)
	if on: canvas.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3, 3)), UI.YEL, false, 1)
	if chosen: canvas.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(3, r.size.y - 6)), UI.GRN)
	return on
func _price(p: Vector2, cost: int) -> void: UI.text_r(canvas, p, "$%d" % cost, UI.YEL if Save.bank >= cost else UI.RED)

func _setup(z: Vector2, o: Vector2) -> void:
	var c := canvas; _dim(z); UI.panel(c, Rect2(o, Vector2(620, 340))); _head(o, "NEW SHIFT"); var info := ""
	UI.text(c, o + Vector2(14, 36), "SHIFT LENGTH", UI.DIM)
	for i in 3:
		var l: int = LENGTHS[i]; var r := Rect2(o + Vector2(14 + i * 66, 48), Vector2(62, 20)); var on := _card("len%d" % i, r, int(Save.settings.shift_len) == l, func() -> void: Save.settings.shift_len = l; Sound.ui("click"))
		UI.text_c(c, r.get_center() + Vector2(2, -4), "%d MIN" % (l / 60), UI.CREAM)
		if on: info = ["A QUICK ONE. UPGRADES COME FAST.", "HALF A SHIFT.", "THE FULL SHIFT, WITH RUSH HOUR AT THE END."][i]
	UI.text(c, o + Vector2(14, 78), "START IN", UI.DIM); var y := 90.0
	for h: String in Items.STARTS:
		var own: bool = h in Save.data.hoods; var cost: int = Items.STARTS[h]; var id := "hood" + h; var r := Rect2(o + Vector2(14, y), Vector2(194, 19))
		var on := _card(id, r, Save.data.last.hood == h, func() -> void:
			if h in Save.data.hoods or _unlock(id, h.to_upper(), cost, "hoods", h): _choose("hood", h))
		UI.text(c, r.position + Vector2(10, 6), h, UI.CREAM if own else UI.DIM)
		if not own: _price(Vector2(r.end.x - 7, r.position.y + 6), cost)
		if on: info = "START YOUR SHIFT IN %s." % h
		y += 22
	UI.text(c, o + Vector2(222, 36), "RIDER", UI.DIM)
	for i in Items.RIDERS.size():
		var q: Dictionary = Items.RIDERS[i]; var own: bool = i in Save.data.riders; var id := "rider%d" % i; var r := Rect2(o + Vector2(222 + i * 97, 48), Vector2(93, 84))
		var on := _card(id, r, int(Save.data.last.rider) == i, func() -> void:
			if i in Save.data.riders or _unlock(id, q.name, q.cost, "riders", i): _choose("rider", i))
		UI.draw_rider(c, r.position + Vector2(38, 34), i, Save.data.last.bike, int(_age * 6) % 32 if on else 0, Color.WHITE if own else Color(0.45, 0.42, 0.55))
		UI.text(c, r.position + Vector2(10, 71), q.name, UI.CREAM if own else UI.DIM)
		if not own: _price(Vector2(r.end.x - 7, r.position.y + 71), q.cost)
		if on: info = "%s. %s." % [q.name, q.desc]
	UI.text(c, o + Vector2(222, 144), "BIKE", UI.DIM); var k := 0
	for b: String in Items.BIKES:
		var q: Dictionary = Items.BIKES[b]; var own: bool = b in Save.data.bikes; var id := "bike" + b; var r := Rect2(o + Vector2(222 + k * 194, 156), Vector2(190, 60)); k += 1
		var on := _card(id, r, Save.data.last.bike == b, func() -> void:
			if b in Save.data.bikes or _unlock(id, q.name, q.cost, "bikes", b): _choose("bike", b))
		UI.draw_rider(c, r.position + Vector2(42, 30), int(Save.data.last.rider), b, 0, Color.WHITE if own else Color(0.45, 0.42, 0.55)); UI.text(c, r.position + Vector2(98, 18), q.name, UI.CREAM if own else UI.DIM)
		if not own: _price(Vector2(r.position.x + 98 + UI.text_w("$%d" % q.cost), r.position.y + 32), q.cost)
		if on: info = "%s. %s." % [q.name, q.desc]
	UI.para(c, o + Vector2(222, 226), info, 384, UI.YEL)
	_button("back", Rect2(o + Vector2(14, 286), Vector2(120, 26)), "BACK", _back, true); _button("start", Rect2(o + Vector2(386, 276), Vector2(220, 36)), "START SHIFT", _start, true); _foot(o)

# ---- bike shop
func _shop(z: Vector2, o: Vector2) -> void:
	var c := canvas; _dim(z); UI.panel(c, Rect2(o, Vector2(620, 340))); _head(o, "BIKE SHOP"); UI.text(c, o + Vector2(14, 36), "LASTING IMPROVEMENTS", UI.DIM); var y := 48.0; var info := ""
	for id: String in Items.PERKS:
		var q: Dictionary = Items.PERKS[id]; var lv := Save.perk(id); var n: int = q.cost.size(); var r := Rect2(o + Vector2(14, y), Vector2(296, 28)); var full := lv >= n
		_card(id, r, false, func() -> void: _buy_perk(id))
		UI.text(c, r.position + Vector2(10, 5), q.name, UI.CREAM); UI.text(c, r.position + Vector2(10, 16), q.desc, UI.DIM)
		for i in n: c.draw_rect(Rect2(r.end.x - 46 - (n - i) * 8, r.position.y + 6, 6, 6), UI.GRN if i < lv else UI.SLOT)
		if full: UI.text_r(c, Vector2(r.end.x - 8, r.position.y + 5), "FULL", UI.GRN)
		else: _price(Vector2(r.end.x - 8, r.position.y + 5), q.cost[lv])
		y += 30
	y = 36.0
	for g: Array in [["RIDERS", "riders"], ["BIKES", "bikes"], ["NEIGHBORHOODS", "hoods"]]:
		UI.text(c, o + Vector2(324, y), g[0], UI.DIM); y += 12; var src: Variant = {"riders": range(Items.RIDERS.size()), "bikes": Items.BIKES.keys(), "hoods": Items.STARTS.keys()}[g[1]]
		for v: Variant in src:
			var name: String = v if g[1] == "hoods" else (Items.RIDERS[v] if g[1] == "riders" else Items.BIKES[v]).name; var cost: int = Items.STARTS[v] if g[1] == "hoods" else (Items.RIDERS[v] if g[1] == "riders" else Items.BIKES[v]).cost
			var own: bool = v in Save.data[g[1]]; var id := "%s%s" % [g[1], v]; var r := Rect2(o + Vector2(324, y), Vector2(282, 15))
			var on := _card(id, r, false, func() -> void:
				if v in Save.data[g[1]]: _say("%s IS ALREADY YOURS. CHOOSE IT WHEN YOU START A SHIFT." % name.to_upper()); Sound.ui("click")
				else: _unlock(id, name.to_upper(), cost, g[1], v, false))
			UI.text(c, r.position + Vector2(10, 4), name, UI.CREAM if own else UI.DIM)
			if on: info = "A NEW PLACE TO START A SHIFT" if g[1] == "hoods" else (Items.RIDERS[v] if g[1] == "riders" else Items.BIKES[v]).desc
			if own: UI.text_r(c, Vector2(r.end.x - 7, r.position.y + 4), "OWNED", UI.GRN)
			else: _price(Vector2(r.end.x - 7, r.position.y + 4), cost)
			y += 17
		y += 5
	UI.para(c, o + Vector2(144, 295), info, 172, UI.YEL); _button("back", Rect2(o + Vector2(14, 292), Vector2(120, 24)), "BACK", _back, true); _foot(o)
func _buy_perk(id: String) -> void:
	var q: Dictionary = Items.PERKS[id]; var lv := Save.perk(id)
	if lv >= q.cost.size(): _say("%s IS AS GOOD AS IT GETS" % q.name); Sound.ui("deny"); return
	if Save.bank < q.cost[lv]: _say("%s COSTS $%d. YOU HAVE $%d." % [q.name, q.cost[lv], Save.bank]); Sound.ui("deny"); return
	Save.bank -= q.cost[lv]; Save.data.perks[id] = lv + 1; Save.flush(); _say("%s: %s" % [q.name, q.desc]); Sound.ui("cash")

# ---- how to play
func _how(z: Vector2, o: Vector2) -> void:
	var c := canvas; _dim(z); UI.panel(c, Rect2(o, Vector2(620, 340))); UI.text(c, o + Vector2(14, 8), "HOW TO PLAY", UI.YEL, true); var i := 0
	for q: Array in [
		["radio", "TAKE CALLS", UI.keys("PRESS 1, 2 OR 3 TO TAKE AN ORDER, X TO TURN ONE DOWN. EACH ONE MUST FIT IN YOUR BAG.", "PRESS X TO CHOOSE AN ORDER AND A TO TAKE IT. LB TURNS IT DOWN. EACH ONE MUST FIT IN YOUR BAG.")],
		["box", "PICK UP, DELIVER", "RIDE TO THE YELLOW RING, THEN TO THE GREEN ONE. THE CLOCK STARTS AT PICKUP."],
		["star", "FIND YOUR OWN WAY", UI.keys("NO ARROWS. PRESS TAB FOR THE MAP, READ THE STREET SIGNS AND PICK A ROUTE.", "NO ARROWS. PRESS Y FOR THE MAP, READ THE STREET SIGNS AND PICK A ROUTE.")],
		["bolt", "KEEP YOUR FLOW", "CLEAN RIDING AND NEAR MISSES WITH AN ORDER ON BOARD FILL THE BLUE BAR. A FULL BAR IS AN UPGRADE."],
		["heart", "STAY IN ONE PIECE", "HITS COST HEALTH AND LEAD TO INJURIES. BODEGAS, CLINICS AND BIKE SHOPS FIX YOU UP."],
		["clock", "DON'T BE LATE", "LATE ORDERS PAY HALF. MISS THREE AND YOU ARE FIRED."],
		["cross", "BLOCKED STREETS", "PARADES, PARTIES, PROTESTS AND RIOTS SHUT STREETS. GO AROUND, OR CARRY THE RIGHT GEAR AT LEVEL 3 WITH ITS PART."],
		["knobby", "SHORTCUTS", "KNOBBY TIRES OPEN EMPTY LOTS, GRASS AND THE TRAILS IN CENTRAL PARK."],
	]:
		var p := o + Vector2(16 + (i % 2) * 300, 40 + (i / 2) * 60); c.draw_rect(Rect2(p, Vector2(22, 22)), UI.GOLD); c.draw_rect(Rect2(p + Vector2.ONE, Vector2(20, 20)), UI.INK); UI.icon(c, q[0], p + Vector2.ONE)
		UI.text(c, p + Vector2(30, 0), q[1], UI.YEL); UI.para(c, p + Vector2(30, 12), q[2], 250, UI.CREAM); i += 1
	_button("back", Rect2(o + Vector2(14, 288), Vector2(120, 26)), "BACK", _back, true)
	UI.text_c(c, o + Vector2(370, 297), UI.keys("RIDE: WASD OR ARROWS   MAP: TAB   PAUSE: ESC", "RIDE: LEFT STICK   MAP: Y   PAUSE: START"), UI.GRN); _foot(o)

# ---- settings
func _settings(z: Vector2, o: Vector2) -> void:
	var c := canvas; var s := Save.settings; _dim(z); o += Vector2(100, 0); UI.panel(c, Rect2(o, Vector2(420, 340))); UI.text(c, o + Vector2(14, 8), "SETTINGS", UI.YEL, true); var y := 42.0
	for q: Array in [["music", "MUSIC"], ["sfx", "SOUND EFFECTS"], ["zoom", "ZOOM"], ["fullscreen", "FULL SCREEN"], ["shake", "SCREEN SHAKE"], ["map_pause", "MAP PAUSES THE SHIFT"], ["shift_len", "USUAL SHIFT LENGTH"]]:
		var k: String = q[0]; var r := Rect2(o + Vector2(14, y), Vector2(392, 28)); var on := _card(k, r, false, Callable()); items[-1].adj = func(d: int) -> void: _change(k, d)
		UI.text(c, r.position + Vector2(12, 10), q[1], UI.CREAM); var m := r.position + Vector2(300, 10)
		if k in ["music", "sfx"]:
			for i in 10: c.draw_rect(Rect2(m + Vector2(-50 + i * 10, -3), Vector2(8, 13)), (UI.YEL if on else UI.GRN) if i < roundi(s[k] * 10) else UI.SLOT)
		else: UI.text_c(c, m, {"zoom": "%d%%" % roundi(s.zoom * 100), "shift_len": "%d MINUTES" % (int(s.shift_len) / 60)}.get(k, "ON" if s[k] is bool and s[k] else "OFF"), UI.YEL if on else UI.GRN)
		if on: UI.text(c, m + Vector2(-68, 0), "<", UI.YEL); UI.text(c, m + Vector2(62, 0), ">", UI.YEL)
		y += 32
	_button("back", Rect2(o + Vector2(14, 288), Vector2(120, 26)), "BACK", _back, true); _foot(o - Vector2(100, 0), UI.keys("LEFT AND RIGHT: CHANGE   ESC: BACK", "LEFT AND RIGHT: CHANGE   B: BACK"))
func _change(k: String, d: int) -> void:
	var s := Save.settings
	match k:
		"music", "sfx": s[k] = clampf(snappedf(s[k] + d * 0.1, 0.1), 0, 1); Sound.volumes()
		"zoom": s.zoom = clampf(snappedf(s.zoom + d * 0.25, 0.25), 0.75, 1.5)
		"shift_len": s.shift_len = LENGTHS[posmod(LENGTHS.find(int(s.shift_len)) + d, 3)]
		_: s[k] = not s[k]
	settings_changed.emit()

# ---- credits and licences. The map data licence asks for these names and links, so keep them when the screen changes.
func _credits(z: Vector2, o: Vector2) -> void:
	var c := canvas; _dim(z); UI.panel(c, Rect2(o, Vector2(620, 340))); UI.text(c, o + Vector2(14, 8), "CREDITS", UI.YEL, true); var y := 40.0
	for q: Array in [
		["MAP DATA", "© OPENSTREETMAP CONTRIBUTORS, UNDER THE OPEN DATABASE LICENSE (ODBL). OPENSTREETMAP.ORG/COPYRIGHT"],
		["", "OVERTURE MAPS FOUNDATION, OVERTUREMAPS.ORG, WITH DATA FROM MICROSOFT, TOMTOM AND THE US GEOLOGICAL SURVEY. HOUSE NUMBERS: CITY OF NEW YORK."],
		["", "THE GAME'S OWN MAP DATABASE IS AVAILABLE UNDER THE SAME LICENSE. THE MAP IS SQUEEZED AND CHANGED FOR PLAY. DO NOT NAVIGATE BY IT."],
		["ROOF COLORS", "CONTAINS MODIFIED COPERNICUS SENTINEL DATA 2026."],
		["ENGINE", "THIS GAME USES GODOT ENGINE, AVAILABLE UNDER THE MIT LICENSE. © 2014-PRESENT GODOT ENGINE CONTRIBUTORS. © 2007-2014 JUAN LINIETSKY, ARIEL MANZUR. GODOTENGINE.ORG/LICENSE"],
		["THE CITY", "SHOPS, ORDERS AND PEOPLE IN THE GAME ARE MADE UP."],
	]:
		if q[0] != "": UI.text(c, o + Vector2(16, y), q[0], UI.GRN)
		UI.para(c, o + Vector2(130, y), q[1], 470, UI.CREAM); y += 14 + 11 * ceilf(UI.text_w(q[1]) / 455.0)
	_button("back", Rect2(o + Vector2(14, 288), Vector2(120, 26)), "BACK", _back, true); _foot(o)

# ---- pause
func _pause(z: Vector2) -> void:
	_dim(z, 0.6); var o := ((z - Vector2(240, 190)) * 0.5).floor(); UI.panel(canvas, Rect2(o, Vector2(240, 190))); UI.text_c(canvas, o + Vector2(120, 10), "PAUSED", UI.YEL, true); var y := 40.0
	for q: Array in [["resume", "RESUME", func() -> void: Sound.ui("click"); resume.emit()], ["map", "MAP", func() -> void: open_map.emit()], ["settings", "SETTINGS", func() -> void: Sound.ui("click"); show_screen("settings", "", "pause")], ["end", "REALLY END IT?" if _armed == "end" else "END SHIFT", _end]]:
		_button(q[0], Rect2(o + Vector2(20, y), Vector2(200, 28)), q[1], q[2], true); y += 33
	UI.text_c(canvas, o + Vector2(120, 175), "TIPS SO FAR ARE KEPT", UI.DIM)
func _end() -> void:
	if _armed == "end": end_shift.emit()
	else: _armed = "end"; Sound.ui("click")

# ---- upgrade choice
func _upgrade(z: Vector2) -> void:
	if run == null or run.offer.is_empty(): return
	var c := canvas; _dim(z, 0.66); var n := run.offer.size(); var w := 146.0; var h := 206.0; var x := floorf((z.x - n * w - (n - 1) * 8) * 0.5); var y := floorf((z.y - h) * 0.5) + 8
	UI.text_c(c, Vector2(z.x * 0.5, y - 48), run.offer_why, UI.YEL, true); UI.text_c(c, Vector2(z.x * 0.5, y - 22), UI.keys("CHOOSE ONE: 1 TO %d, OR ARROWS AND ENTER" % n, "CHOOSE ONE: STICK, THEN A"), UI.CREAM)
	for i in n: _offer_card(Rect2(x + i * (w + 8), y, w, h), i, run.offer[i])
	if run.rerolls > 0: _button("reroll", Rect2(floorf(z.x * 0.5) - 100, y + h + 10, 200, 22), "NEW SET (%d LEFT)  %s" % [run.rerolls, UI.keys("R", "X")], func() -> void: reroll.emit())
func _offer_card(r: Rect2, i: int, id: String) -> void:
	var c := canvas; var kind := Items.kind(id); var lv := int(run.gear.get(id, 0)); var gold := kind == "evolved"; var on := _add("card%d" % i, r, func() -> void: picked.emit(i)); var m := r.get_center().x
	UI.panel(c, r, UI.YEL if on else UI.GOLD, Color8(82, 62, 40) if gold else (Color8(56, 48, 78) if on else UI.PANEL))
	if on: c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3, 3)), UI.YEL, false, 1)
	UI.text(c, r.position + Vector2(7, 7), str(i + 1), UI.DIM); c.draw_rect(Rect2(m - 22, r.position.y + 10, 44, 44), UI.GOLD); c.draw_rect(Rect2(m - 21, r.position.y + 11, 42, 42), UI.INK); UI.icon(c, id, Vector2(m - 20, r.position.y + 12), Color.WHITE, 2.0)
	var tag: String = "EVOLVED" if gold else ("LV %d" % (lv + 1) if lv > 0 else ("SNACK" if kind == "other" else "NEW")); var y := UI.para(c, r.position + Vector2(6, 60), Items.title(id), r.size.x - 12, UI.YEL, true)
	UI.text_c(c, Vector2(m, y), tag, UI.BLUE2 if lv > 0 else UI.GRN); y = UI.para(c, Vector2(r.position.x + 7, y + 15), Items.desc(id, lv + 1), r.size.x - 14)
	var facts := _facts(id); y += 3
	if facts.is_empty(): return
	c.draw_rect(Rect2(r.position.x + 7, y, r.size.x - 14, 1), UI.GOLD); y += 5
	for f: Array in facts:
		if y + UI.lines(f[0], r.size.x - 14).size() * 11 > r.end.y: break
		y = UI.para(c, Vector2(r.position.x + 7, y), f[0], r.size.x - 14, UI.GRN if f[1] else UI.DIM) + 3
## What an upgrade leads to; [text, already half way there].
func _facts(id: String) -> Array:
	var out := []; var kind := Items.kind(id)
	if kind == "gear":
		var part: String = Items.EVOLVE[id].part; var have := run.parts.has(part); var pn := Items.title(part)
		for k: String in Items.BLOCK_KEY:
			if Items.BLOCK_KEY[k] == id: out.append(["LV 3 + %s: RIDE THROUGH A %s" % [pn, Items.BLOCK_NAME[k]], have])
		out.append(["LV 5 + %s: %s" % [pn, Items.title(Items.EVOLVE[id].id)], have])
	elif kind == "part":
		for g: String in Items.EVOLVE:
			if Items.EVOLVE[g].part != id: continue
			var have := run.gear.has(g)
			for k: String in Items.BLOCK_KEY:
				if Items.BLOCK_KEY[k] == g: out.append(["WITH %s LV 3: RIDE THROUGH A %s" % [Items.title(g), Items.BLOCK_NAME[k]], have])
			out.append(["WITH %s LV 5: %s" % [Items.title(g), Items.title(Items.EVOLVE[g].id)], have])
		out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] and not b[1])
	elif kind == "bag": out.append(["REPLACES YOUR %s" % Items.title(run.bag), false])
	elif Items.table(id).has("not"): out.append(["CANNOT BE COMBINED WITH %s" % Items.title(Items.table(id)["not"]), false])
	return out

# ---- results
func _results(z: Vector2) -> void:
	var c := canvas; _dim(z, 0.7); var o := ((z - Vector2(460, 312)) * 0.5).floor(); UI.panel(c, Rect2(o, Vector2(460, 312))); var q := result; var m := o.x + 230
	var why: String = q.get("why", "SHIFT OVER"); UI.text_c(c, Vector2(m, o.y + 12), why, UI.YEL, UI.text_w(why, true) < 440)
	var shown := roundi(q.get("tips", 0) * clampf(_age / 0.8, 0, 1)); UI.text_c(c, Vector2(m, o.y + 42), "$%d" % shown, UI.GRN, true); UI.text_c(c, Vector2(m, o.y + 62), "TIPS BANKED%s   BANK $%d" % [" - NEW BEST" if fresh.has("tips") else "", Save.bank], UI.CREAM)
	var rows := [["DELIVERIES", str(q.get("done", 0)), "done"], ["MISSED", str(q.get("missed", 0)), ""], ["BEST STREAK", str(q.get("best_combo", 0)), "combo"], ["LEVEL", str(q.get("level", 1)), "level"], ["TIME", "%d:%02d" % [int(q.get("t", 0)) / 60, int(q.get("t", 0)) % 60], ""], ["NEAR MISSES", str(q.get("near", 0)), ""], ["HITS", str(q.get("hits", 0)), ""], ["DISTANCE", "%.1f MILES" % (q.get("dist", 0.0) / 5.0 / 1609.344), ""]]
	for i in rows.size():
		var p := o + Vector2(26 + (i / 4) * 212, 86 + (i % 4) * 19); c.draw_rect(Rect2(p + Vector2(0, 13), Vector2(196, 1)), UI.SLOT); UI.text(c, p, rows[i][0], UI.DIM); UI.text_r(c, p + Vector2(196, 0), rows[i][1], UI.CREAM)
		if fresh.has(rows[i][2]): UI.text(c, p + Vector2(110, 0), "BEST!", UI.YEL)
	var g: Dictionary = q.get("gear", {}); var all: Array = g.keys() + (q.get("parts", {}) as Dictionary).keys(); UI.text(c, o + Vector2(26, 172), "YOU RODE WITH" if not all.is_empty() else "NO UPGRADES THIS TIME", UI.DIM); var x := o.x + 26
	for id: String in all:
		c.draw_rect(Rect2(x, o.y + 184, 22, 22), UI.YEL if Items.kind(id) == "evolved" else UI.GOLD); c.draw_rect(Rect2(x + 1, o.y + 185, 20, 20), UI.INK); UI.icon(c, id, Vector2(x + 1, o.y + 185))
		if Items.kind(id) == "gear": UI.text_c(c, Vector2(x + 11, o.y + 209), "LV%d" % g[id], UI.CREAM)
		x += 28
	var b := [["again", "RIDE AGAIN", _start], ["shop", "BIKE SHOP", func() -> void: _open("shop")], ["title", "TITLE", func() -> void: Sound.ui("click"); to_title.emit()]]; x = o.x + 14
	for i in 3: var w: float = [156, 146, 110][i]; _button(b[i][0], Rect2(x, o.y + 238, w, 30), b[i][1], b[i][2], true); x += w + 10
	UI.text_c(c, Vector2(m, o.y + 286), UI.keys("ARROWS: CHOOSE   ENTER: OK", "STICK: CHOOSE   A: OK"), UI.DIM)
