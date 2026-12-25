class_name BigMap extends CanvasLayer
## The full-screen paper map. Shows where things are; working out the way there is the player's job, so no route is ever drawn.

const PX := 16.0                    # world px per map px
const ZOOMS := [0.09, 0.12, 0.17, 0.24, 0.35, 0.5, 0.7, 1.0, 1.4, 2.0, 3.0, 4.0]
const PAPER := Color8(250, 243, 222)
const SEA := Color8(150, 188, 208)
const PINK := Color8(206, 44, 52)
const SIDE := 196.0                 # width of the order list

var run: Run
var is_open := false
var mid := Vector2.ZERO             # map px in the middle of the screen
var zi := 7
var sea := ColorRect.new()          # around the edge of the map
var base := Node2D.new()
var canvas := Node2D.new()
var _labels: Dictionary = {}        # zoom index -> [[map pos, text, angle, main]]
var _arrows: Dictionary = {}        # zoom index -> [[world pos, direction]]
var _order: Array = []              # edges, most important first
var _drag := false
var _control := ""
var _taken: Array[Rect2] = []

func _init() -> void:
	layer = 20; visible = false; sea.color = SEA; sea.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(sea); add_child(base); add_child(canvas); base.draw.connect(_paint_base); canvas.draw.connect(_paint)
	var sh := Shader.new(); var m := ShaderMaterial.new()
	# Repaints the dark corner map in paper colours; nine samples keep it smooth when zoomed out.
	sh.code = "shader_type canvas_item;
vec3 paper(vec3 c) {
	float l = dot(c, vec3(.3, .59, .11));
	if (c.b > c.r * 1.7) return vec3(.588, .737, .816);
	if (c.g > c.r * 1.25 && c.g > c.b * 1.15) return vec3(.69, .816, .565);
	if (c.r > c.b * 1.6 && l < .72) return vec3(.86, .6, .34);
	if (l > .8) return vec3(1., .992, .96);
	if (l > .55) return vec3(.965, .945, .89);
	if (c.g >= c.r && c.g >= c.b) return vec3(.79, .82, .73);
	return mix(vec3(.74, .69, .61), vec3(.86, .82, .74), clamp((l - .22) * 5., 0., 1.));
}
void fragment() {
	vec2 f = fwidth(UV) / 3.; vec3 s = vec3(0.);
	if (f.x * 3. < TEXTURE_PIXEL_SIZE.x * .6) s = paper(texture(TEXTURE, UV).rgb) * 9.;
	else for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) s += paper(textureLod(TEXTURE, UV + vec2(float(i), float(j)) * f, 0.).rgb);
	COLOR = vec4(s / 9., 1.);
}"
	m.shader = sh; base.material = m

func open(r: Run) -> void:
	run = r; is_open = true; visible = true; _drag = false; _control = run.control; Sound.ui("map_open"); _fit()
	if not Save.settings.map_pause: run.control = "bot"; run.input_dir = Vector2.ZERO      # the rider coasts while you read
func close() -> void:
	if not is_open: return
	is_open = false; visible = false; Sound.ui("map_close")
	if is_instance_valid(run): run.control = _control
	run = null

## Centres so that the rider and every job point fit beside the order list.
func _fit() -> void:
	var pts: Array[Vector2] = [run.pos]; var z := UI.size()
	for j in run.jobs:
		pts.append(j.at)
		if j.stage == "pickup": pts.append(j.to)
	if run.jobs.is_empty():
		for q in run.calls: pts.append(q.at); pts.append(q.to)
	var b := Rect2(pts[0] / PX, Vector2.ZERO)
	for p in pts: b = b.expand(p / PX)
	b = b.grow(12); var room := z - Vector2(SIDE + 110, 110); zi = 0
	for i in ZOOMS.size():
		if ZOOMS[i] <= 2.0 and b.size.x * ZOOMS[i] <= room.x and b.size.y * ZOOMS[i] <= room.y: zi = i
	mid = b.get_center() - Vector2(SIDE * 0.5, 0) / ZOOMS[zi]

func at(p: Vector2) -> Vector2: return ((p / PX - mid) * ZOOMS[zi] + UI.size() * 0.5).round()

func zoom(d: int, about := Vector2.INF) -> void:
	var n := clampi(zi + d, 0, ZOOMS.size() - 1)
	if n == zi: return
	var o := (about if about != Vector2.INF else UI.size() * 0.5) - UI.size() * 0.5; mid += o / ZOOMS[zi] - o / ZOOMS[n]; zi = n; Sound.ui("click")

func handle(e: InputEvent) -> bool:
	if e.is_action_pressed("map") or e.is_action_pressed("back"): close(); return true
	for i in 3:
		if e.is_action_pressed("call%d" % (i + 1)): run.accept(i); return true
	if e is InputEventMouseButton:
		var m := e as InputEventMouseButton; var p := m.position / UI.scale_now()
		if m.pressed and m.button_index == MOUSE_BUTTON_WHEEL_UP: zoom(1, p)
		elif m.pressed and m.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom(-1, p)
		elif m.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]: _drag = m.pressed
		return true
	if e is InputEventMouseMotion:
		if _drag: mid -= (e as InputEventMouseMotion).relative / UI.scale_now() / ZOOMS[zi]
		return true
	return false

func _process(dt: float) -> void:
	if not is_open: return
	var s := UI.scale_now(); scale = Vector2(s, s)
	if Input.is_action_just_pressed("zoom_in"): zoom(1)
	if Input.is_action_just_pressed("zoom_out"): zoom(-1)
	if Input.is_action_just_pressed("ok"): zoom(1 if zi < 10 else 7 - zi)
	mid += Input.get_vector("left", "right", "up", "down", 0.3) * dt * 420.0 / ZOOMS[zi]; mid = mid.clamp(Vector2.ZERO, run.city.size / PX)
	base.queue_redraw(); canvas.queue_redraw()

func _paint_base() -> void:
	if run == null: return
	var t := run.city.minimap; sea.size = UI.size() + Vector2.ONE
	if t: base.draw_texture_rect(t, Rect2(at(Vector2.ZERO), t.get_size() * ZOOMS[zi]), false)

# ---- street names
func _rank(e: City.Edge) -> int:
	if e.name == "" or e.inner: return 9
	if e.kind <= City.K.SECONDARY: return 0
	return 1 if e.kind in [City.K.TERTIARY, City.K.DRIVE, City.K.GREENWAY] else 2

## Picks label places for one zoom level: important streets first, none overlapping, the same name not too often.
func _layout(i: int) -> Array:
	if _labels.has(i): return _labels[i]
	var z: float = ZOOMS[i]; var out := []; _labels[i] = out; var top := -1 if z < 0.5 else (0 if z < 0.7 else (1 if z < 1.0 else 2))
	if top < 0: _arrows[i] = []; return out
	if _order.is_empty():
		var keys := []
		for e in run.city.edges:
			if _rank(e) < 9: keys.append([_rank(e) * 100000.0 - e.length, e.i])
		keys.sort()
		for q: Array in keys: _order.append(run.city.edges[q[1]])
	var cells := {}; var by_name := {}
	for e: City.Edge in _order:
		var rank := _rank(e)
		if rank > top: break
		var p := run.city.at(e, e.length * 0.5) / PX; var u := p * z; var near := false; var gap := 230.0 if rank == 0 else 330.0
		for o: Vector2 in by_name.get(e.name, []):
			if absf(o.x - u.x) < gap and absf(o.y - u.y) < gap and o.distance_squared_to(u) < gap * gap: near = true; break
		if near: continue
		var a := wrapf(run.city.dir.angle(), -PI, PI)
		if a > PI * 0.5 - 0.15: a -= PI
		elif a <= -PI * 0.5 - 0.15: a += PI
		if absf(a) < 0.16: a = 0
		elif absf(absf(a) - PI * 0.5) < 0.16: a = -PI * 0.5
		var w := UI.text_w(e.name) + 6; var h := 10.0; var box := Vector2(absf(cos(a)) * w + absf(sin(a)) * h, absf(sin(a)) * w + absf(cos(a)) * h); var r := Rect2(u - box * 0.5, box); var hit := false
		var c0 := Vector2i((r.position / 64.0).floor()); var c1 := Vector2i((r.end / 64.0).floor())
		for x in range(c0.x, c1.x + 1):
			for y in range(c0.y, c1.y + 1):
				for q: Rect2 in cells.get(Vector2i(x, y), []): hit = hit or q.intersects(r)
		if hit: continue
		for x in range(c0.x, c1.x + 1):
			for y in range(c0.y, c1.y + 1): cells.get_or_add(Vector2i(x, y), []).append(r)
		by_name.get_or_add(e.name, []).append(u); out.append([p, e.name, a, rank == 0])
	_find_arrows(i, cells)
	return out

func _paint() -> void:
	if run == null: return
	var c := canvas; var z := UI.size(); var k: float = ZOOMS[zi]; var view := Rect2(Vector2.ZERO, z)
	var names := _layout(zi); _closures(c, view); _spots(c, view, k); _oneway(c, view, k)
	for q: Array in names:
		var p: Vector2 = ((q[0] - mid) * k + z * 0.5).round()
		if not view.grow(40).has_point(p): continue
		c.draw_set_transform(p, q[2]); UI.text_o(c, Vector2(-floorf(UI.text_w(q[1]) * 0.5), -4), q[1], UI.INK if q[3] else Color8(92, 78, 88), PAPER)
	c.draw_set_transform(Vector2.ZERO)
	if k < 0.5: _areas(c, view, k)
	_taken = [Rect2(0, 0, SIDE + 8, 24 + _side_h()), Rect2(0, z.y - 100, 118, 100), Rect2(0, z.y - 20, z.x, 20)]
	_blocked_names(c, view); _jobs(c, view); _me(c); _frame(c, z)

func _closures(c: CanvasItem, view: Rect2) -> void:
	for q in run.closures:
		var col := Color8(196, 140, 20) if q.open else PINK
		if q.kind == "parade":
			for e: int in q.edges:
				var g := run.city.edges[e].pts; var a := at(g[0]); var b := at(g[-1])
				if view.grow(300).has_point(a) or view.grow(300).has_point(b): c.draw_line(a, b, Color(col, 0.35), maxf(3, 7 * ZOOMS[zi])); c.draw_dashed_line(a, b, col, 2, 4)
		else:
			var a := at(q.rect.position); var r := Rect2(a, at(q.rect.end) - a); var v := r.intersection(view)
			c.draw_rect(v, Color(col, 0.12)); UI.hatch(c, v, col, 8, a); c.draw_rect(r, col, false, 2)
func _blocked_names(c: CanvasItem, view: Rect2) -> void:
	for q in run.closures:
		var p := at((q.rect as Rect2).get_center())
		var s: String = q.name + (" (YOU CAN PASS)" if q.open else ""); var w := UI.text_w(s) * 0.5 + 6; var r := Rect2(at(q.rect.position), (q.rect as Rect2).size / PX * ZOOMS[zi])
		if view.grow(-10).intersects(r): _tag(c, Vector2(clampf(p.x, SIDE + 12 + w, maxf(SIDE + 12 + w, view.end.x - w - 6)), clampf(p.y, 40, view.end.y - 34)).round(), s, UI.YEL if q.open else UI.RED, true)

## Small arrows along one-way streets, only where no street name is in the way. Worked out once per zoom level.
func _find_arrows(i: int, cells: Dictionary) -> void:
	var z: float = ZOOMS[i]; var out := []; _arrows[i] = out
	if z < 1.0: return
	for e in run.city.edges:
		if not e.oneway or e.inner or e.lanes.is_empty() or e.length * z / PX < 20: continue
		for f: float in [0.5, 0.25, 0.75]:
			var p := run.city.at(e, e.length * f); var u := p / PX * z; var hit := false
			for q: Rect2 in cells.get(Vector2i((u / 64.0).floor()), []): hit = hit or q.grow(5).has_point(u)
			if hit: continue
			out.append([p, run.city.dir * (e.lanes[0] as Vector2).y]); break
func _oneway(c: CanvasItem, view: Rect2, k: float) -> void:
	var m := 1.0 if k > 1.2 else 0.7; var col := Color8(74, 120, 176); var box := view.grow(8)
	for q: Array in _arrows[zi]:
		var p := at(q[0])
		if not box.has_point(p): continue
		var d: Vector2 = q[1] * m; var n := Vector2(-d.y, d.x); c.draw_line(p - d * 6, p + d, col, 1); UI.tri(c, p + d * 5, p + n * 3, p - n * 3, col)

func _areas(c: CanvasItem, view: Rect2, k: float) -> void:
	var used: Array[Rect2] = []; var all := []
	for h: Array in run.city.hoods: all.append([Vector2(h[1], h[2]), h[0], h[0] != "Central Park"])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] == "Central Park" and b[1] != "Central Park")
	for p: Array in run.city.parks:
		if p[0] != "Central Park" and p[3] * k * k > 300000 and k >= 0.35: all.append([Vector2(p[1], p[2]), p[0], false])
	for q: Array in all:
		var p := at(q[0]); var big: bool = q[2] and k >= 0.35; var w := UI.text_w(q[1], big); var r := Rect2(p - Vector2(floorf(w * 0.5), 9 if big else 5), Vector2(w, 18 if big else 11)); var hit := not view.intersects(r)
		for o in used: hit = hit or o.intersects(r)
		if hit: continue
		used.append(r); UI.text_o(c, r.position, q[1], Color8(118, 38, 58) if q[2] else Color8(34, 92, 52), PAPER, big)

func _spots(c: CanvasItem, view: Rect2, k: float) -> void:
	if k >= 1.0:
		var on := run.trail
		for l: Array in run.city.lots:
			var p := at(Vector2(l[0], l[1]))
			if not view.has_point(p): continue
			if k >= 1.4: UI.icon(c, "knobby", p - Vector2(10, 10), Color.WHITE if on else Color(1, 1, 1, 0.45))
			else: _tire(c, p, UI.INK if on else Color(UI.INK, 0.4))
	if k >= 0.7:
		for s: Dictionary in run.services:
			var p := at(s.at)
			if view.has_point(p): service(c, p, s.kind)
func _tire(c: CanvasItem, p: Vector2, col: Color) -> void: c.draw_rect(Rect2(p - Vector2(2, 3), Vector2(5, 7)), col); c.draw_rect(Rect2(p - Vector2(3, 2), Vector2(7, 5)), col); c.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(PAPER, col.a))
static func service(c: CanvasItem, p: Vector2, kind: String) -> void:
	var col: Color = {"bodega": Color8(38, 150, 78), "clinic": Color8(44, 104, 200), "shop": Color8(214, 112, 24)}[kind]
	c.draw_rect(Rect2(p - Vector2(4, 4), Vector2(9, 9)), col); c.draw_rect(Rect2(p - Vector2(0, 3), Vector2(1, 7)), PAPER)
	if kind == "shop": c.draw_rect(Rect2(p - Vector2(2, 3), Vector2(5, 2)), PAPER)
	else: c.draw_rect(Rect2(p - Vector2(3, 0), Vector2(7, 1)), PAPER)

## A small dark label near a point; it tries four sides and gives up (unless forced) rather than cover another label.
func _tag(c: CanvasItem, p: Vector2, s: String, col: Color, force := false) -> void:
	var w := UI.text_w(s) + 7; var z := UI.size()
	for o: Vector2 in ([Vector2(-floorf(w * 0.5), -6)] if force else [Vector2(9, -6), Vector2(-9 - w, -6), Vector2(-floorf(w * 0.5), 9), Vector2(-floorf(w * 0.5), -22)]):
		var r := Rect2(p + o, Vector2(w, 13)); var hit := not Rect2(Vector2.ZERO, z).encloses(r)
		for t in _taken: hit = hit or t.intersects(r)
		if hit and not force: continue
		_taken.append(r); UI.panel(c, r, Color8(98, 80, 60)); UI.text(c, r.position + Vector2(4, 3), s, col); return

func pin(c: CanvasItem, p: Vector2, n: String, col: Color, call := false) -> void:
	c.draw_rect(Rect2(p - Vector2(7, 7), Vector2(15, 15)), UI.INK); c.draw_rect(Rect2(p - Vector2(6, 6), Vector2(13, 13)), col)
	if call: c.draw_rect(Rect2(p - Vector2(4, 4), Vector2(9, 9)), UI.PANEL)
	UI.text(c, p - Vector2(2, 3), n, UI.CREAM if call else UI.INK)

func _jobs(c: CanvasItem, view: Rect2) -> void:
	var list := []
	for i in run.calls.size(): var q := run.calls[i]; list.append([q.to, i, UI.GRN, true, q.to_addr]); list.append([q.at, i, UI.YEL, true, q.from_addr])
	for i in run.jobs.size():
		var j := run.jobs[i]; list.append([j.to, i, UI.GRN, false, j.to_addr])
		if j.stage == "pickup": list.append([j.at, i, UI.YEL, false, j.from_addr])
	for q: Array in list: _taken.append(Rect2(at(q[0]) - Vector2(7, 7), Vector2(15, 15)))
	for q: Array in list:
		if view.grow(8).has_point(at(q[0])): pin(c, at(q[0]), str(q[1] + 1), q[2], q[3])
	list.reverse()
	for q: Array in list:
		if view.has_point(at(q[0])): _tag(c, at(q[0]), q[4], UI.DIM if q[3] else q[2])

func _me(c: CanvasItem) -> void:
	var p := at(run.pos); var f := Vector2.from_angle(run.heading)
	c.draw_circle(p, 13, Color(PINK, 0.25)); UI.tri(c, p + f * 13, p + f.rotated(2.4) * 11, p + f.rotated(-2.4) * 11, PAPER); UI.tri(c, p + f * 10, p + f.rotated(2.45) * 8, p + f.rotated(-2.45) * 8, PINK)

func _side_h() -> float: return 6.0 + (14.0 + run.jobs.size() * 24.0 if not run.jobs.is_empty() else 0.0) + (14.0 + run.calls.size() * 24.0 if not run.calls.is_empty() else 0.0) + (16.0 if run.jobs.is_empty() and run.calls.is_empty() else 0.0)

func _frame(c: CanvasItem, z: Vector2) -> void:
	c.draw_rect(Rect2(0, 0, z.x, z.y), Color8(98, 72, 48), false, 6); c.draw_rect(Rect2(3, 3, z.x - 6, z.y - 6), UI.GOLD, false, 1)
	# order list
	UI.panel(c, Rect2(8, 8, SIDE, _side_h())); var y := 14.0; var right := SIDE + 2
	if run.jobs.is_empty() and run.calls.is_empty(): UI.text(c, Vector2(14, y), "NO ORDERS YET", UI.YEL)
	if not run.jobs.is_empty():
		UI.text(c, Vector2(14, y), "YOUR ORDERS", UI.YEL); y += 13
		for i in run.jobs.size():
			var j := run.jobs[i]; var up: bool = j.stage == "pickup"; pin(c, Vector2(21, y + 8), str(i + 1), UI.YEL if up else UI.GRN)
			UI.text(c, Vector2(34, y), j.from_addr if up else UI.fit(j.food, 100), UI.YEL if up else UI.CREAM); UI.text(c, Vector2(34, y + 11), UI.fit(j.to_addr, right - 34), UI.GRN)
			if not up: UI.text_r(c, Vector2(right, y), "LATE" if j.late else UI.clock(j.left), UI.RED if j.late or j.left < 10 else UI.CREAM)
			y += 24
		y += 1
	if not run.calls.is_empty():
		UI.text(c, Vector2(14, y), "CALLS", UI.YEL); UI.text_r(c, Vector2(right, y), UI.keys("1 2 3 TO TAKE", ""), UI.DIM); y += 13
		for i in run.calls.size():
			var q := run.calls[i]; pin(c, Vector2(21, y + 8), str(i + 1), UI.YEL if q.fits else UI.DIM, true)
			UI.text(c, Vector2(34, y), UI.fit(q.from_addr, right - 64), UI.YEL if q.fits else UI.DIM); UI.text_r(c, Vector2(right, y), "$%d" % q.pay if q.fits else "FULL", UI.GRN if q.fits else UI.RED); UI.text(c, Vector2(34, y + 11), UI.fit(q.to_addr, right - 34), UI.GRN if q.fits else UI.DIM); y += 24
	# legend
	var h := 92.0; var o := Vector2(8, z.y - h - 8); UI.panel(c, Rect2(o, Vector2(106, h))); y = o.y + 5
	for q: Array in [["pick", "PICK UP"], ["drop", "DROP OFF"], ["bodega", "BODEGA"], ["clinic", "CLINIC"], ["shop", "BIKE SHOP"], ["lot", "OPEN LOT" if run.trail else "LOT (KNOBBY)"], ["shut", "BLOCKED"]]:
		y = floorf(y); var p := Vector2(o.x + 10, y + 4)
		match q[0]:
			"pick", "drop": c.draw_rect(Rect2(p - Vector2(4, 4), Vector2(9, 9)), UI.YEL if q[0] == "pick" else UI.GRN)
			"lot": c.draw_rect(Rect2(p - Vector2(5, 5), Vector2(11, 11)), PAPER); _tire(c, p, UI.INK)
			"shut": var r := Rect2(p - Vector2(4, 4), Vector2(9, 9)); c.draw_rect(r, PAPER); UI.hatch(c, r, PINK, 4)
			_: service(c, p, q[0])
		UI.text(c, Vector2(o.x + 20, y + 1), q[1], UI.CREAM); y += 12
	# compass, keys, credit
	UI.panel(c, Rect2(z.x - 28, 8, 20, 26)); UI.tri(c, Vector2(z.x - 18, 11), Vector2(z.x - 13, 19), Vector2(z.x - 23, 19), UI.RED); UI.text(c, Vector2(z.x - 20, 22), "N")
	var s := UI.keys("ARROWS: MOVE   + -: ZOOM   TAB: CLOSE", "STICK: MOVE   LT RT: ZOOM   Y: CLOSE"); var w := UI.text_w(s) + 12
	UI.panel(c, Rect2(floorf(z.x * 0.5 - w * 0.5) + 20, 8, w, 15)); UI.text(c, Vector2(floorf(z.x * 0.5 - w * 0.5) + 26, 12), s, UI.DIM)
	var cr := UI.text_w(run.city.credit); c.draw_rect(Rect2(z.x - cr - 13, z.y - 18, cr + 7, 12), Color(PAPER, 0.85)); UI.text(c, Vector2(z.x - cr - 9, z.y - 15), run.city.credit, Color8(92, 78, 88))
