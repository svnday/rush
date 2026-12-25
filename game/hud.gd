class_name Hud extends CanvasLayer
## The shift HUD. Reads `run` each frame and draws; it never points at a destination.

const W := 178.0           # ticket panel
const CARD := Vector2(162, 48)
const MINI := 96.0
const BLOCK := 402.0       # px in one short city block (20 to the mile)

var run: Run
var canvas := Node2D.new()
var edge := ColorRect.new()          # blur for a knock to the head
var mini := Control.new()
var calm := false                    # a menu is open: leave out tips and radio
var hidden := false
var sel := -1                        # call picked with the gamepad
var street := ""
var hood := ""
var _look := 0
var _typed := 0.0
var _said := ""

func _init() -> void:
	layer = 10
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE; edge.visible = false; add_child(edge)
	var sh := Shader.new(); var m := ShaderMaterial.new(); 
	sh.code = "shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment() {
	vec2 d = abs(UV - .5) * 2.; float k = floor(smoothstep(.62, 1.15, length(d * vec2(.92, .85))) * 5.) / 5.;
	vec2 s = SCREEN_PIXEL_SIZE * 7. * k; vec3 c = vec3(0.);
	for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++) c += textureLod(screen, SCREEN_UV + vec2(float(i), float(j)) * s, 0.).rgb;
	COLOR = vec4(mix(c / 25., vec3(.06, .05, .1), k * .6), k > 0. ? 1. : 0.);
}"
	m.shader = sh; edge.material = m
	add_child(canvas); canvas.draw.connect(_paint)
	mini.clip_contents = true; mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; mini.size = Vector2(MINI, MINI); mini.draw.connect(_paint_mini); add_child(mini)

func _process(dt: float) -> void:
	visible = run != null and not hidden
	if run == null: return
	var s := UI.scale_now(); var z := UI.size(); scale = Vector2(s, s)
	edge.size = z + Vector2.ONE; edge.visible = run.inj("head"); mini.position = z - Vector2(MINI + 6, MINI + 6)
	_look -= 1
	if _look <= 0: _look = 12; street = run.city.street_name(run.pos); hood = run.city.hood(run.pos)
	if run.radio.text != _said: _said = run.radio.text; _typed = 0
	if not run.frozen: _typed += dt * 45
	if sel >= run.calls.size(): sel = run.calls.size() - 1
	canvas.queue_redraw(); mini.queue_redraw()

## Input during a ride, passed on by Main. Returns true when the event was used.
func handle(e: InputEvent) -> bool:
	for i in 3:
		if e.is_action_pressed("call%d" % (i + 1)): run.accept(i); return true
	if e.is_action_pressed("cycle"):
		if not run.calls.is_empty(): sel = (sel + 1) % run.calls.size(); Sound.ui("click")
		return true
	if e.is_action_pressed("decline"): run.decline(maxi(sel, 0)); sel = -1; return true
	if e.is_action_pressed("ok"):
		if sel >= 0 and sel < run.calls.size(): run.accept(sel); sel = -1
		return true
	return false

func _paint() -> void:
	if run == null: return
	var z := UI.size()
	_flash(z); _flow(z); _top(z); _ticket(); _gear(z); _calls(z); _place(z); _radio(z)

func _flash(z: Vector2) -> void:
	if run.flash <= 0: return
	for i in 4:
		var c := Color(UI.BOX, 0.62 - i * 0.15); var a := i * 5.0
		canvas.draw_rect(Rect2(a, a, z.x - a * 2, 5), c); canvas.draw_rect(Rect2(a, z.y - a - 5, z.x - a * 2, 5), c)
		canvas.draw_rect(Rect2(a, a + 5, 5, z.y - a * 2 - 10), c); canvas.draw_rect(Rect2(z.x - a - 5, a + 5, 5, z.y - a * 2 - 10), c)

func _flow(z: Vector2) -> void:
	var c := canvas; var lv := "LV %d" % run.level; var w := z.x - 66; var f := clampf(run.flow / maxf(run.flow_need, 0.01), 0, 1)
	c.draw_rect(Rect2(0, 0, z.x, 12), UI.INK); c.draw_rect(Rect2(2, 2, w, 8), UI.SLOT); c.draw_rect(Rect2(2, 2, roundf(w * f), 8), UI.BLUE); c.draw_rect(Rect2(2, 2, roundf(w * f), 2), UI.BLUE2)
	UI.text_o(c, Vector2(6, 2), "FLOW"); UI.text_r(c, Vector2(z.x - 8, 2), lv)

func _top(z: Vector2) -> void:
	var c := canvas; var m := floorf(z.x * 0.5); var left := maxf(0, run.length - run.t); var y := 16.0
	UI.panel(c, Rect2(m - 28, y, 56, 17)); UI.text_c(c, Vector2(m, y + 4), UI.clock(left), UI.RED if left < 60 and fmod(left, 1.0) > 0.5 else UI.CREAM)
	var tip := "$%d" % run.tips; var w := maxf(UI.text_w(tip) + 12, 34)
	UI.panel(c, Rect2(m - 30 - w, y, w, 17)); UI.text_c(c, Vector2(m - 30 - w * 0.5, y + 4), tip, UI.GRN)
	var n := run.max_missed; UI.panel(c, Rect2(m + 30, y, n * 9 + 9, 17))
	for i in n: _cross(Vector2(m + 35 + i * 9, y + 5), UI.RED if i < run.missed else Color8(84, 74, 104))
	if run.combo > 1: UI.text_o(c, Vector2(m + 44 + n * 9, y + 4), "X%d" % run.combo, UI.YEL)
	if not calm and int(Save.data.shifts) < 3 and run.t < 40:
		var tips := [UI.keys("WASD OR ARROWS: RIDE", "LEFT STICK: RIDE"), UI.keys("1 2 3: TAKE A CALL    X: TURN ONE DOWN", "X: PICK A CALL    A: TAKE IT    LB: TURN IT DOWN"), UI.keys("TAB: OPEN THE MAP AND FIND THE ADDRESS", "Y: OPEN THE MAP AND FIND THE ADDRESS"), "PICK UP AT THE YELLOW RING, DELIVER AT THE GREEN"]
		var s: String = tips[mini(int(run.t / 10.0), 3)]; var tw := UI.text_w(s)
		if tw > z.x - W - CARD.x - 30: y = 0
		var at := Vector2(floorf(m - tw * 0.5), 38 if y > 0 else z.y - 84); c.draw_rect(Rect2(at - Vector2(5, 3), Vector2(tw + 10, 14)), UI.PANEL); UI.text(c, at, s, UI.YEL)

func _cross(p: Vector2, col: Color) -> void:
	for i in 7: canvas.draw_rect(Rect2(p + Vector2(mini_(i, 5), i), Vector2(2, 1)), col); canvas.draw_rect(Rect2(p + Vector2(mini_(6 - i, 5), i), Vector2(2, 1)), col)
static func mini_(a: int, b: int) -> int: return a if a < b else b

func _ticket() -> void:
	var c := canvas; var n := run.jobs.size(); var small := n > 2; var jh := 24.0 if small else 39.0; var body := 30.0 if n == 0 else n * jh + 3
	var words := []; var x := 72.0; var rows := 1
	for k: String in run.injuries:
		var s: String = Items.INJURY[k][0]; var w := UI.text_w(s)
		if x > 72 and x + w > W - 6: rows += 1; x = 8
		words.append([Vector2(x, (rows - 1) * 11), s]); x += w + 10
		if words.size() == 1 and 72 + w > W - 4: rows += 1; words[0][0] = Vector2(8, 11); x = 8 + w + 10
	var h := body + 16 + rows * 11 + 3; var o := Vector2(6, 16); UI.panel(c, Rect2(o, Vector2(W, h)))
	if n == 0: UI.text(c, o + Vector2(8, 6), "NO ORDERS YET", UI.YEL); UI.text(c, o + Vector2(8, 18), "TAKE A CALL" if not run.calls.is_empty() else "WAITING FOR DISPATCH", UI.DIM)
	for i in n:
		var j := run.jobs[i]; var p := o + Vector2(6, 5 + i * jh); var up: bool = j.stage == "pickup"; var pay := "$%d" % j.pay; var addr: String = j.from_addr if up else j.to_addr
		var time: String = "" if up else ("LATE" if j.late else UI.clock(j.left)); var tc := UI.RED if j.late or j.left < 10 else UI.GRN
		if i > 0: c.draw_rect(Rect2(o.x + 6, p.y - 3, W - 12, 1), UI.SLOT)
		if small:
			UI.red_bag(c, Rect2(p, Vector2(17, 18)), str(i + 1)); UI.text(c, p + Vector2(23, 0), UI.fit(j.food, 100), UI.YEL); UI.text_r(c, Vector2(o.x + W - 6, p.y), pay if up else time, UI.GRN if up else tc)
			var lead := "FROM" if up else "TO"; UI.text(c, p + Vector2(23, 10), lead, UI.DIM); UI.text(c, p + Vector2(29 + lead.length() * 6, 10), UI.fit(addr, W - 41 - lead.length() * 6), UI.YEL if up else UI.GRN)
		else:
			UI.red_bag(c, Rect2(p, Vector2(27, 31)), str(i + 1)); UI.text(c, p + Vector2(32, 0), UI.fit(j.food, 100), UI.YEL); UI.text_r(c, Vector2(o.x + W - 6, p.y), pay, UI.GRN)
			UI.text(c, p + Vector2(32, 11), "PICK UP" if up else "DELIVER TO", UI.DIM); UI.text(c, p + Vector2(32, 22), UI.fit(addr, W - 44))
			if not up: UI.text_r(c, Vector2(o.x + W - 6, p.y + 11), time if j.late else time + " LEFT", tc)
			else: UI.text_r(c, Vector2(o.x + W - 6, p.y + 11), UI.fit(j.shop, 90), UI.DIM)
	# health, injuries, bag
	var y := o.y + body; c.draw_rect(Rect2(o.x + 6, y, W - 12, 1), UI.SLOT); y += 4
	var halves := ceili(run.hp / run.hp_max * 10.0)
	for i in 5: UI.heart(c, Vector2(o.x + 6 + i * 12, y), clampi(halves - i * 2, 0, 2))
	for q: Array in words: UI.text(c, Vector2(o.x, y) + q[0], q[1], UI.RED)
	y += rows * 11 + 2; var cap := run.capacity; var full := run.load_now; UI.text(c, Vector2(o.x + 7, y), "BAG", UI.DIM)
	for i in cap: c.draw_rect(Rect2(o.x + 30 + i * 10, y, 8, 8), UI.GOLD); c.draw_rect(Rect2(o.x + 31 + i * 10, y + 1, 6, 6), UI.BOX if i < full else UI.SLOT)
	UI.text(c, Vector2(o.x + 34 + cap * 10, y), "%d/%d" % [full, cap], UI.CREAM)

func _slot(p: Vector2, id := "", lv := 0) -> void:
	var c := canvas; var gold := id != "" and Items.kind(id) == "evolved"
	c.draw_rect(Rect2(p, Vector2(22, 22)), UI.YEL if gold else UI.GOLD); c.draw_rect(Rect2(p + Vector2.ONE, Vector2(20, 20)), Color8(92, 70, 40) if gold else UI.PANEL)
	if id != "": UI.icon(c, id, p + Vector2.ONE)
	for i in (5 if lv > 0 else 0): c.draw_rect(Rect2(p + Vector2(1 + i * 4, 23), Vector2(3, 2)), UI.YEL if i < lv or gold else UI.SLOT)
func _tag(p: Vector2, s: String) -> void: canvas.draw_rect(Rect2(p, Vector2(UI.text_w(s) + 7, 13)), UI.PANEL); UI.text(canvas, p + Vector2(4, 2), s, UI.YEL)

func _gear(z: Vector2) -> void:
	var y := z.y - 54; var i := 0; canvas.draw_rect(Rect2(6, y - 2, 92, 28), UI.INK)
	for k: String in run.gear: _slot(Vector2(8 + i * 22, y), k, int(run.gear[k])); i += 1
	while i < 4: _slot(Vector2(8 + i * 22, y)); i += 1
	_tag(Vector2(102, y + 5), "GEAR")
	var own: Array = [run.bag] + run.bike.keys() + run.parts.keys(); y = z.y - 28; canvas.draw_rect(Rect2(6, y - 1, maxi(4, own.size()) * 22 + 4, 24), UI.INK)
	for k in maxi(4, own.size()): _slot(Vector2(8 + k * 22, y), own[k] if k < own.size() else "")
	if own.size() <= 4: _tag(Vector2(102, y + 5), "BIKE + BAG")

func _calls(z: Vector2) -> void:
	var c := canvas; var x := z.x - CARD.x - 6; var y := 16.0
	for i in run.calls.size():
		var q := run.calls[i]; var ok: bool = q.fits; var o := Vector2(x, y + i * (CARD.y + 3)); var hi := i == sel
		UI.panel(c, Rect2(o, CARD), UI.YEL if hi else (UI.GOLD if ok else Color8(98, 88, 112)))
		c.draw_rect(Rect2(o + Vector2(4, 4), Vector2(11, 11)), UI.YEL if ok else UI.DIM); UI.text(c, o + Vector2(7, 6), str(i + 1), UI.INK)
		var dim := UI.CREAM if ok else UI.DIM; UI.text(c, o + Vector2(20, 5), UI.fit(q.food, 90), UI.YEL if ok else UI.DIM); UI.text_r(c, o + Vector2(CARD.x - 5, 5), "$%d" % q.pay, UI.GRN if ok else UI.DIM)
		UI.text(c, o + Vector2(5, 16), "FROM", UI.DIM); UI.text(c, o + Vector2(33, 16), UI.fit(q.from_addr, CARD.x - 38), dim)
		UI.text(c, o + Vector2(5, 26), "TO", UI.DIM); UI.text(c, o + Vector2(33, 26), UI.fit(q.to_addr, CARD.x - 38), dim)
		UI.text(c, o + Vector2(5, 36), "%d BLOCKS" % maxi(1, roundi(q.dist / BLOCK)), UI.DIM)
		if ok:
			for k in int(q.size): c.draw_rect(Rect2(o + Vector2(CARD.x - 10 - k * 8, 37), Vector2(6, 6)), UI.BOX)
		else: UI.text_r(c, o + Vector2(CARD.x - 5, 36), "BAG FULL", UI.RED)
		c.draw_rect(Rect2(o + Vector2(1, CARD.y - 2), Vector2(roundf((CARD.x - 2) * clampf(q.ttl / 20.0, 0, 1)), 1)), UI.YEL if ok else UI.DIM)

func _place(z: Vector2) -> void:
	var a := street; var b := hood.to_upper()
	if a == b: a = ""
	var w := maxf(UI.text_w(a), UI.text_w(b)) + 16; var h := 28.0 if a != "" else 17.0; var m := floorf(z.x * 0.5) + 14
	if b == "": return
	UI.panel(canvas, Rect2(floorf(m - w * 0.5), z.y - 6 - h, w, h))
	if a != "": UI.text_c(canvas, Vector2(m, z.y - 30), a)
	UI.text_c(canvas, Vector2(m, z.y - 19), b, UI.DIM if a != "" else UI.CREAM)

func _radio(z: Vector2) -> void:
	if calm or _typed < 1 or run.radio.t <= 0 or run.radio.text == "": return
	var L := UI.lines(run.radio.text, 216); var h := maxf(24, L.size() * 11 + 9); var o := Vector2(floorf(z.x * 0.5) + 14 - 124, z.y - 38 - h); var n := int(_typed)
	UI.panel(canvas, Rect2(o, Vector2(248, h))); UI.icon(canvas, "radio", o + Vector2(3, 2))
	for i in L.size(): UI.text(canvas, o + Vector2(27, 6 + i * 11 + (3 if L.size() == 1 else 0)), L[i].left(maxi(0, n)), UI.CREAM); n -= L[i].length()

# ---- corner map, 1 px = 16 world px
func _paint_mini() -> void:
	if run == null or run.city.minimap == null: return
	var c := mini; var o := (run.pos / 16.0).floor() - Vector2(MINI, MINI) * 0.5; var all := Rect2(0, 0, MINI, MINI)
	var at := func(p: Vector2) -> Vector2: return (p / 16.0).floor() - o
	c.draw_rect(all, Color8(28, 46, 80)); c.draw_texture_rect_region(run.city.minimap, all, Rect2(o, all.size))
	for q in run.closures:
		var col := UI.YEL if q.open else UI.BOX2
		if q.kind == "parade": 
			for e: int in q.edges:
				var g := run.city.edges[e].pts; var a: Vector2 = at.call(g[0]); var b: Vector2 = at.call(g[-1])
				if all.grow(40).has_point(a) or all.grow(40).has_point(b): c.draw_line(a, b, col, 3)
		else:
			var r := Rect2(at.call(q.rect.position), (q.rect as Rect2).size / 16.0); UI.hatch(c, r.intersection(all), col, 6, -o); c.draw_rect(r, col, false, 1)
	for s: Dictionary in run.services:
		if s.kind == "bodega": var p: Vector2 = at.call(s.at); c.draw_rect(Rect2(p - Vector2(1, 3), Vector2(3, 7)), UI.INK); c.draw_rect(Rect2(p - Vector2(3, 1), Vector2(7, 3)), UI.INK); c.draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), UI.GRN); c.draw_rect(Rect2(p - Vector2(2, 0), Vector2(5, 1)), UI.GRN)
	for j in run.jobs:
		var p: Vector2 = at.call(j.at); c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(7, 7)), UI.INK); c.draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), UI.YEL if j.stage == "pickup" else UI.GRN)
	var m := Vector2(MINI, MINI) * 0.5 + Vector2(0.5, 0.5); var f := Vector2.from_angle(run.heading)
	UI.tri(c, m + f * 10, m + f.rotated(2.4) * 9, m + f.rotated(-2.4) * 9, UI.INK); UI.tri(c, m + f * 7, m + f.rotated(2.45) * 6, m + f.rotated(-2.45) * 6, UI.BOX2)
	c.draw_rect(Rect2(MINI - 13, 2, 11, 18), UI.PANEL); UI.tri(c, Vector2(MINI - 7.5, 3), Vector2(MINI - 4, 8), Vector2(MINI - 11, 8), UI.RED); UI.text(c, Vector2(MINI - 10, 10), "N")
	c.draw_rect(Rect2(0.5, 0.5, MINI - 1, MINI - 1), UI.GOLD, false, 1)
