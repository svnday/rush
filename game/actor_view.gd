class_name ActorView extends Node2D
## Draws everything that moves. One pass per frame, all from two atlases.

var run: Run
var top: Node2D
static var patlas: Texture2D
static var pspr: Dictionary = {}
const LC := [Color("5ee07a"), Color("ffd23c"), Color("f0483c")]
func _ready() -> void:
	if patlas == null:
		patlas = load("res://assets/player.png"); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/player.json"))
		for k: String in d: var q: Array = d[k]; pspr[k] = [Rect2(q[0], q[1], q[2], q[3]), Vector2(q[4], q[5])]
	top = Node2D.new(); top.z_index = 14; add_child(top); top.draw.connect(_draw_top)
func _process(_d: float) -> void:
	if run and run.is_inside_tree(): queue_redraw(); top.queue_redraw()
func spr(n: String, p: Vector2, m := Color.WHITE, ci: CanvasItem = self) -> void:
	var s: Variant = WorldView.spr.get(n)
	if s: ci.draw_texture_rect_region(WorldView.atlas, Rect2(p.round() - s[1], s[0].size), s[0], m)
static func ix(a: float, n: int) -> int: return posmod(roundi(a / TAU * n), n)
func vis(p: Vector2, m := 90.0) -> bool: return run.traffic.off_screen(p, m) < 0

func _draw() -> void:
	var r := run; var city := r.city; var now := r.t
	_streets()
	for s: Dictionary in r.gearsys.spills: if vis(s.p): draw_circle(s.p, s.r, Color(0.35, 0.22, 0.15, clampf(s.t, 0, 0.85))); draw_circle(s.p - Vector2(4, 3), s.r * 0.5, Color(0.49, 0.32, 0.22, clampf(s.t, 0, 0.85)))
	for s: Dictionary in r.gearsys.papers: spr("paper", s.p)
	for s: Dictionary in r.services: if vis(s.at): _service(s)
	for j: Dictionary in r.jobs: if vis(j.at): _mark(j)
	for q in r.closures: _closure(q)
	for c in r.foes.crit: if vis(c.pos, 20): spr(("rat_%d" if c.rat else ("pf_%d" if c.fly else "pg_%d")) % ix(c.h, 8), c.pos)
	for x in r.crowd.peds: if vis(x.pos, 30): _ped(x)
	for x in r.foes.foes: if vis(x.pos): _foe(x)
	for c in r.traffic.cars:
		if not vis(c.pos): continue
		var k := c.kind
		if c.door > 1.0 and c.door < 3.2: k += "_door"
		spr("%s_%d" % [k, ix(c.h, 32)], c.pos); var f := Vector2.from_angle(c.h); var sd := Vector2(-f.y, f.x)
		if c.brake or c.parked > 0:
			var on: bool = c.parked <= 0 or fmod(now, 0.9) < 0.45
			if on: for s: float in [-1.0, 1.0]: draw_circle(c.pos - f * (c.hl - 2) + sd * s * (c.hw - 6), 2.5, Color("ff5a46") if c.parked <= 0 else Color("ffb43c"))
		if c.door >= 0 and c.door < 1.0 and fmod(c.door, 0.3) < 0.15: draw_arc(c.pos + f * 8 - sd * (c.hw + 9), 12, 0, TAU, 16, Color("ffdc5a"), 2)
	_player()
	for q: Dictionary in r.gearsys.shots: spr("bagel", q.p)
	for q: Dictionary in r.fx:
		match q.k:
			"ring": var u: float = 1.0 - q.t / 0.45; draw_arc(q.p, q.r * (0.35 + 0.65 * u), q.h - 1.0, q.h + 1.0, 24, Color(1, 0.93, 0.55, 0.7 * (1 - u)), 2)
			"shove": draw_arc(q.p, 34 - q.t * 60, 0, TAU, 20, Color(1, 1, 1, 0.5), 2)
			"near": draw_arc(q.p, 16, 0, TAU, 16, Color(0.55, 0.9, 0.6, q.t * 2), 1)
			"crumbs": draw_arc(q.p, q.r * (1.1 - q.t * 2), 0, TAU, 20, Color(0.95, 0.75, 0.4, q.t * 3), 2)
			"drop": draw_arc(q.p, 20 + (1.2 - q.t) * 60, 0, TAU, 28, Color(0.55, 0.9, 0.6, q.t), 3)

func _ped(x: Crowd.Ped) -> void:
	var a := ix(x.h, 16)
	if x.st == Crowd.READ: spr("reader_%d" % a, x.pos); return
	if x.st == Crowd.MAD_AT: spr("cheer%d_%d_%d" % [x.look % 4, int(run.t * 6) & 1, a], x.pos); return
	if x.st == Crowd.STAND and x.t > 1e8: spr("cheer%d_%d_%d" % [x.look % 4, int(run.t * 4) & 1, a], x.pos); return
	if x.st == Crowd.FILM: spr("p%d_0_%d" % [2 if x.look % 2 else 8, a], x.pos); return
	spr("p%d_%d_%d" % [x.look, 2 if x.st == Crowd.SHOVED else (0 if x.idle else int(x.ph) & 1), a], x.pos)
func _foe(x: Foes.Foe) -> void:
	match x.kind:
		"rival", "ebike": spr("%s%d_%d" % [x.skin, int(x.ph) & 1, ix(x.h, 32)], x.pos)
		_:
			for i in x.dogs.size(): var p := run.foes.dog_pos(x, i); draw_line(x.pos, p, Color("e0483c"), 1); spr("dog%d_%d_%d" % [i, int(x.ph * 1.5) & 1, ix(x.h, 16)], p)
			spr("%s_%d_%d" % [x.skin, 2 if x.out > 0 else int(x.ph) & 1, ix(x.h, 16)], x.pos)
func _player() -> void:
	var r := run; var f := Vector2.from_angle(r.heading)
	if r.inv > 0 and r.down <= 0 and fmod(r.t, 0.16) < 0.06: return
	if r.bag == "trailer": var s: Array = pspr["trailer_%d" % ix(r.trailer_ang, 32)]; draw_texture_rect_region(patlas, Rect2((r.pos - f * 28).round() - s[1], s[0].size), s[0])
	var bags := {"cube": "cube", "bigbag": "big", "hotbag": "hot", "rack": "rack", "trailer": "cube"}
	var n := "r%d_%s_%s_%d_%d" % [int(r.cfg.get("rider", 0)), "trail" if r.trail else "road", bags[r.bag], int(r.pedal) & 1, ix(r.heading, 32)]; var s2: Array = pspr[n]; draw_texture_rect_region(patlas, Rect2(r.pos.round() - s2[1], s2[0].size), s2[0])
	if r.speed > 200:
		for i in 3: var o := Vector2(-f.y, f.x) * (i - 1) * 14.0; draw_line(r.pos - f * (48 + i * 6) + o, r.pos - f * (70 + i * 9) + o, Color(1, 1, 1, 0.35), 1)

func _service(s: Dictionary) -> void:
	var c: Color = {"bodega": Color("5ee07a"), "clinic": Color("6ab8ff"), "shop": Color("ffb45a")}[s.kind]; draw_circle(s.at, 22, Color(c, 0.22)); draw_arc(s.at, 22, 0, TAU, 28, c, 2); spr({"bodega": "i_bodega", "clinic": "i_cross", "shop": "i_wrench"}[s.kind], s.at - Vector2(10, 10))
func _mark(j: Dictionary) -> void:
	var u := 0.5 + 0.5 * sin(run.t * 5); var c := UI.YEL if j.stage == "pickup" else UI.GRN; draw_circle(j.at, 32, Color(c, 0.22 + 0.12 * u)); draw_arc(j.at, 32 + u * 3, 0, TAU, 36, c, 2); draw_arc(j.at, 24, 0, TAU, 32, Color(c, 0.6), 1)
	spr("cheer%d_%d_%d" % [int(j.id) % 4, int(run.t * 3) & 1, ix((run.pos - j.at).angle(), 16)] if j.stage == "drop" else "crate", j.at)

## Lights are shown the way a rider overhead can read them: the stop line glows, and little walk lamps sit on the corners.
func _streets() -> void:
	var city := run.city; var seen := {}; var c := run.cam.position; var h := run.half + Vector2(80, 80)
	for gx in range(int(c.x - h.x) / City.GRID, int(c.x + h.x) / City.GRID + 1):
		for gy in range(int(c.y - h.y) / City.GRID, int(c.y + h.y) / City.GRID + 1):
			var l: Variant = city.grid.get(Vector2i(gx, gy))
			if l == null: continue
			for i: int in l:
				if seen.has(i): continue
				seen[i] = true; var e := city.edges[i]
				if e.lanes.is_empty() or e.inner: continue
				for end in 2:
					var n := e.b if end else e.a; var cw := e.cw1 if end else e.cw0
					if cw <= 0 or not city.nodes[n].signal_on: continue
					var s := e.length - cw - 17 if end else cw + 17; var p := city.at(e, s)
					if not vis(p, 120): continue
					var d := city.dir; var nrm := Vector2(-d.y, d.x); var li := city.light(n, e.group[end]); var lo := 1e9; var hi := -1e9
					for ln: Vector2 in e.lanes:
						if (ln.y > 0) == (end == 1): lo = minf(lo, ln.x - 20); hi = maxf(hi, ln.x + 20)
					if hi > lo: draw_line(p + nrm * lo, p + nrm * hi, LC[li], 3)
					if e.has_bike and hi > lo: draw_line(p + nrm * (e.bike - 15), p + nrm * (e.bike + 15), LC[li], 3)
					var wk := city.can_walk(n, e.group[end]); var pc := city.at(e, e.length - cw if end else cw)
					for sd: float in [-1.0, 1.0]: var q := pc + nrm * sd * (e.w * 0.5 + 5); draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), UI.INK); draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color.WHITE if wk else Color("f0783c"))

func _closure(q: Dictionary) -> void:
	var r := run; var city := r.city
	if r.events.distance(q, r.cam.position) > r.half.length() + 200: return
	var skins: Array = {"party": ["cheer"], "parade": ["march"], "protest": ["protest"], "riot": ["riot"]}[q.kind]
	for i: int in q.edges:
		var e := city.edges[i]; var m := city.at(e, e.length * 0.5)
		if r.traffic.off_screen(m, e.length * 0.5 + 100) > 0: continue
		var a := 0.0 if q.nodes.has(e.a) else e.x0 + 36; var b := e.length if q.nodes.has(e.b) else e.length - e.x1 - 36; var half := e.w * 0.5 + (0.0 if q.kind == "parade" else e.walk - 6); var s := a + 16
		while s < b - 8:
			var o := -half + 12
			while o < half - 6:
				var k := absi(hash(Vector3i(i, int(s), int(o)))); var p := city.at(e, s + (k % 17) - 8, o + (k / 17 % 13) - 6); var d := city.dir
				if vis(p, 26):
					var hh := (d.angle() if q.kind == "parade" else (d.angle() + (k % 628) * 0.01 if q.kind != "protest" else d.angle() + sin(k) * 0.4)); var u := sin(r.t * (7 if q.kind != "protest" else 4) + k % 9)
					if q.open:      # the crowd parts for a rider it lets through
						var g := p - r.pos; var gl := g.length()
						if gl < 62: p = r.pos + g / maxf(gl, 1) * 62
					spr("%s%d_%d_%d" % [skins[0], k % 4, 1 if u > 0.1 else 0, ix(hh + u * 0.08, 16)], p + Vector2(0, u * 1.5))
				o += 34
			s += 38
		for end in 2:
			if q.nodes.has(e.b if end else e.a): continue
			var p := city.at(e, b + 12 if end else a - 12); var n := Vector2(-city.dir.y, city.dir.x)
			var o := -half
			while o <= half: var w := p + n * o; draw_line(w - n * 13, w + n * 13, UI.INK, 7); draw_line(w - n * 12, w + n * 12, Color("4678ba") if q.kind != "party" else Color("e2963c"), 5); draw_line(w - n * 4, w + n * 4, UI.CREAM, 5); o += 30
		if q.kind == "parade" and e.length > 380 and i % 2 == 0: var p := city.at(e, fposmod(r.t * 14 + i * 90, e.length)); if vis(p): spr("float%d_%d" % [i / 2 % 2, ix(city.dir.angle(), 32)], p)
		if q.kind == "party" and e.length > 200:
			var cols := [Color("ff6a5a"), Color("ffdc5a"), Color("6ae08a"), Color("6ab8ff")]
			for g in 3:
				var base := e.length * (g + 1) / 4.0
				for z in 9: var p := city.at(e, base + sin(z * 1.0) * 5, -half + z * half / 4.0); draw_rect(Rect2(p.round(), Vector2(3, 3)), cols[(z + g + int(r.t * 3)) % 4])

func _draw_top() -> void:
	var r := run; var f := UI.font
	if f == null: return
	_signs()
	for p: Dictionary in r.pops:
		var w := UI.text_w(p.s, false); var q: Vector2 = (p.p - Vector2(w * 0.5, 0)).round(); top.draw_rect(Rect2(q - Vector2(4, 3), Vector2(w + 8, 14)), Color(UI.INK, clampf(p.t * 2, 0, 0.85))); UI.text(top, q, p.s, Color(p.c, clampf(p.t * 2, 0, 1)))
	for j: Dictionary in r.jobs:
		if vis(j.at): var s: String = j.shop if j.stage == "pickup" else "MY %s!" % (j.food as String).trim_prefix("A "); var w := UI.text_w(s, false); var q := (Vector2(j.at) + Vector2(-w * 0.5, -56)).round(); top.draw_rect(Rect2(q - Vector2(5, 4), Vector2(w + 10, 16)), UI.INK); top.draw_rect(Rect2(q - Vector2(4, 3), Vector2(w + 8, 14)), UI.CREAM); UI.text(top, q, s, UI.INK)
	for s: Dictionary in r.services:
		if vis(s.at) and s.at.distance_to(r.pos) < 260: var n: String = {"bodega": "BODEGA", "clinic": "CLINIC", "shop": "BIKE SHOP"}[s.kind]; UI.text(top, (Vector2(s.at) + Vector2(-UI.text_w(n, false) * 0.5, 26)).round(), n, UI.CREAM)
## Green street signs at the corners, and the street's name painted on the road: this is how the rider finds the way.
func _signs() -> void:
	var city := run.city; var c := run.cam.position; var h := run.half; var seen := {}
	for gx in range(int(c.x - h.x) / City.GRID, int(c.x + h.x) / City.GRID + 1):
		for gy in range(int(c.y - h.y) / City.GRID, int(c.y + h.y) / City.GRID + 1):
			var l: Variant = city.grid.get(Vector2i(gx, gy))
			if l == null: continue
			for i: int in l:
				if seen.has(i): continue
				seen[i] = true; var e := city.edges[i]
				if e.inner or e.length < 90 or e.name == "": continue
				for end in 2:
					var n := e.b if end else e.a
					if city.nodes[n].legs.size() < 3: continue
					var s := e.length - e.x1 - 44 if end else e.x0 + 44; var p := city.at(e, s, -(e.w * 0.5 + 12) if end else e.w * 0.5 + 12)
					if not vis(p, 60): continue
					var w := UI.text_w(e.name, false); var d := city.dir
					if e.oneway: w += 12
					var q := (p - Vector2(w * 0.5, 5)).round(); top.draw_rect(Rect2(q - Vector2(5, 4), Vector2(w + 9, 17)), UI.INK); top.draw_rect(Rect2(q - Vector2(4, 3), Vector2(w + 7, 15)), Color("1f6b45")); UI.text(top, q, e.name, UI.CREAM)
					if e.oneway and not e.lanes.is_empty():
						var g: Vector2 = d * (e.lanes[0] as Vector2).y; var o := q + Vector2(w - 6, 5); var sd := Vector2(-g.y, g.x); top.draw_line(o - g * 4, o + g * 3, UI.CREAM, 1); UI.tri(top, o + g * 5, o + sd * 3, o - sd * 3, UI.CREAM)
