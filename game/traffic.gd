class_name Traffic extends RefCounted
## Cars, vans, trucks and buses. They keep to real lanes and one-way directions, obey the lights, and yield to people.

const KIND := {"taxi": [42.0, 18.0], "blue": [42.0, 18.0], "red": [42.0, 18.0], "green": [42.0, 18.0], "suv": [45.0, 19.0], "van": [48.0, 18.0], "truck": [60.0, 21.0], "bus": [75.0, 22.0], "cop_car": [42.0, 18.0]}
class Car:
	var kind := "taxi"; var hl := 42.0; var hw := 18.0; var e := 0; var d := 1; var off := 0.0; var s := 0.0; var v := 100.0; var mx := 150.0
	var pos := Vector2.ZERO; var h := 0.0; var turn: PackedVector2Array; var tt := 0.0; var tl := 0.0; var ne := -1; var nd := 1; var no := 0.0
	var honk := 0.0; var scr := 0.0; var nm := 0.0; var parked := 0.0; var stopped := 0.0; var door := -1.0; var held := 0.0; var gap := 999.0; var brake := false; var dead := false
var r: Run
var cars: Array[Car] = []
var door_cd := 6.0
var van_cd := 4.0
func _init(run: Run) -> void: r = run

func target_n() -> int:
	var h := r.city.hood(r.pos); var k := 1.25 if h in ["Midtown", "Times Square", "Garment District"] else (0.7 if h in ["Harlem", "Central Park", "Battery Park City"] else 1.0)
	return int((15 + 15 * r.progress) * k * clampf(r.half.x * r.half.y / 129600.0, 0.6, 1.6))
func fill() -> void:
	for i in 80:
		if cars.size() >= target_n(): break
		_spawn(true)

func _pick_kind(e: City.Edge) -> String:
	var x := r.rng.randf()
	if e.w < 62: return ["taxi", "blue", "red", "green", "van"][r.rng.randi() % 5]
	if e.w >= 130 and x < 0.08: return "bus"
	if x < 0.14: return "truck"
	if x < 0.26: return "van"
	if x < 0.58: return "taxi"
	return ["blue", "red", "green", "suv"][r.rng.randi() % 4]
func _spawn(any: bool) -> void:
	var m := 150.0; var p := r.cam.position + Vector2(r.rng.randf_range(-1, 1) * (r.half.x + 420), r.rng.randf_range(-1, 1) * (r.half.y + 420))
	if any and p.distance_squared_to(r.pos) < 200 * 200: return
	if not any and off_screen(p, 110) < 0: return
	var q := r.city.nearest_edge(p, 1, true)
	if q.is_empty() or q.d > 220: return
	var e := r.city.edges[q.e]
	if e.length < 130 or r.events.edge_shut(q.e): return
	var ln: Vector2 = e.lanes[r.rng.randi() % e.lanes.size()]; var c := Car.new(); c.kind = _pick_kind(e); c.hl = KIND[c.kind][0]; c.hw = KIND[c.kind][1]; c.e = q.e; c.d = int(ln.y); c.off = ln.x
	c.s = clampf(q.s, e.x0 + 60, maxf(e.x0 + 60, e.length - e.x1 - 60)); c.mx = r.rng.randf_range(125, 180) * (0.8 if c.hl > 50 else 1.0); c.v = c.mx * 0.6; _place(c)
	if not any and off_screen(c.pos, 90) < 0: return
	for o in cars:
		if o.pos.distance_squared_to(c.pos) < pow(o.hl + c.hl + m * 0.2, 2): return
	cars.append(c)
## Negative inside the view plus margin.
func off_screen(p: Vector2, m: float) -> float: var d := (p - r.cam.position).abs() - r.half - Vector2(m, m); return maxf(d.x, d.y)
func _place(c: Car) -> void:
	c.pos = r.city.at(r.city.edges[c.e], c.s, c.off); c.h = r.city.dir.angle() + (0.0 if c.d > 0 else PI)

## Choose the next street at a junction: mostly straight on, sometimes a turn, never the wrong way.
func _choose(c: Car, n: int) -> bool:
	var j := r.city.nodes[n]; var head := Vector2.from_angle(c.h); var w := []; var sum := 0.0
	for l in j.legs:
		if not l.cars or l.e == c.e or r.events.edge_shut(l.e): continue
		var e := r.city.edges[l.e]; var d := 1 if l.end == 0 else -1; var ok := false
		if e.length < 60 or (c.hl > 70 and e.w < 130): continue
		for q: Vector2 in e.lanes: ok = ok or int(q.y) == d
		if not ok: continue
		var a := absf(wrapf(l.ang - c.h, -PI, PI))
		if a > 2.5: continue
		var k := 6.0 if a < 0.5 else (1.6 if a < 1.0 else 0.9); w.append([l, d, k]); sum += k
	if w.is_empty(): return false
	var x := r.rng.randf() * sum; var g: Array = w[0]
	for q: Array in w:
		x -= q[2]
		if x <= 0: g = q; break
	var e := r.city.edges[g[0].e]; var best := 1e9; c.ne = e.i; c.nd = g[1]
	for q: Vector2 in e.lanes:
		if int(q.y) != c.nd: continue
		var df := absf(q.x * c.nd - c.off * c.d) if absf(wrapf(g[0].ang - c.h, -PI, PI)) < 0.5 else (-q.x * c.nd if wrapf(g[0].ang - c.h, -PI, PI) > 0 else q.x * c.nd)
		if df < best: best = df; c.no = q.x
	return true
func _begin_turn(c: Car) -> void:
	var e := r.city.edges[c.ne]; var s := minf(e.x0 + 20, e.length * 0.45) if c.nd > 0 else e.length - minf(e.x1 + 20, e.length * 0.45); var p1 := r.city.at(e, s, c.no); var d1 := r.city.dir * c.nd; var p0 := c.pos; var d0 := Vector2.from_angle(c.h); var l := p0.distance_to(p1) * 0.42
	c.turn = PackedVector2Array([p0, p0 + d0 * l, p1 - d1 * l, p1]); c.tl = maxf(20, p0.distance_to(p1) * (1.0 + 0.1 * absf(d0.angle_to(d1)))); c.tt = 0; c.s = s

func step(dt: float) -> void:
	if cars.size() < target_n():
		for i in 3: _spawn(false)
	door_cd -= dt; van_cd -= dt
	if van_cd <= 0: van_cd = r.rng.randf_range(4, 9); _park_van()
	var tick := r._tick; var ix := 0
	for c in cars:
		ix += 1; c.honk -= dt; c.held -= dt
		if off_screen(c.pos, 620) > 0: c.dead = true; continue
		if c.parked > 0: c.parked -= dt; c.v = 0; _hit(c); if r.over: return
		if c.parked > 0: continue
		_drive(c, dt, (tick + ix) % 3 == 0); _hit(c)
		if r.over: return
		_doors(c, dt)
	cars = cars.filter(func(c: Car) -> bool: return not c.dead)

func _drive(c: Car, dt: float, think: bool) -> void:
	var f := Vector2.from_angle(c.h); var sd := Vector2(-f.y, f.x); var gap := 999.0; var turning := c.ne >= 0 and not c.turn.is_empty()
	if think:
		c.gap = 999.0
		for o in cars:      # whoever is ahead
			if o == c: continue
			var q := o.pos - c.pos
			if absf(q.x) > 260 or absf(q.y) > 260: continue
			var a := q.dot(f)
			if a <= 0 or absf(q.dot(sd)) > c.hw + o.hw * (1.0 + absf(sin(o.h - c.h))) - 2: continue
			if turning and absf(wrapf(o.h - c.h, -PI, PI)) > 1.0 and c.get_instance_id() < o.get_instance_id(): continue
			c.gap = minf(c.gap, a - c.hl - (o.hl if absf(cos(o.h - c.h)) > 0.7 else o.hw) - 12)
		if c.v > 5:
			for k in 2:
				for d: Crowd.Ped in r.crowd.around(c.pos + f * (c.hl + 30 + k * 60)):
					if d.st == Crowd.SHOVED: continue
					var q := d.pos - c.pos; var a := q.dot(f) - c.hl
					if a > -4 and a < 110 and absf(q.dot(sd)) < c.hw + 9: c.gap = minf(c.gap, a - 14)
	gap = c.gap
	# the rider
	var q := r.pos - c.pos; var a := q.dot(f) - c.hl; var lat := q.dot(sd); var see := 230.0 if r.parts.has("hivis") else 150.0
	if a > 0 and a < see and r.vel.dot(f) < 90:
		var pt := clampf(a / maxf(c.v, 60), 0, 0.7); var lf := lat + r.vel.dot(sd) * pt
		if absf(lat) < c.hw + 9 or (a > 14 and absf(lf) < c.hw + 12):
			gap = minf(gap, a - 24)
			if c.honk <= 0 and c.v > 20 and a < 100 and r.rng.randf() < 0.3: c.honk = 6; Sound.play("horn_bus" if c.kind in ["bus", "truck"] else ("horn1" if c.hw < 19 else "horn2"), -9); r.pop(c.pos + Vector2(0, -28), ["HONK!", "MOVE IT!", "BEEEP", "GET OUTTA THE ROAD!"][r.rng.randi() % 4], UI.YEL)
	if c.held > 0: gap = 0
	var e := r.city.edges[c.e]
	if not turning:
		var n := e.b if c.d > 0 else e.a; var ex := e.x1 if c.d > 0 else e.x0; var cw := e.cw1 if c.d > 0 else e.cw0; var left := (e.length - c.s if c.d > 0 else c.s) - c.hl; var stop := left - (cw + 18 if cw > 0 else ex + 4)
		if c.ne < 0 and stop < 160:
			if not _choose(c, n):
				if off_screen(c.pos, 80) > 0: c.dead = true; return
				gap = minf(gap, maxf(0, left - 20)); c.stopped += dt
				if c.stopped > 7: c.d = -c.d; c.stopped = 0; for ln: Vector2 in e.lanes: c.off = ln.x if int(ln.y) == c.d else c.off
		if c.ne >= 0:
			if stop > -14:
				var li := r.city.light(n, e.group[1 if c.d > 0 else 0]); var can := stop > c.v * c.v / 1040.0 - 2
				var full := false
				if li == 0 and stop < 60 and think: full = _box_full(c, n)
				if li == 2 or (li == 1 and can) or r.events.node_shut(n): gap = minf(gap, maxf(0, stop))
				elif full: gap = minf(gap, maxf(0, stop)); c.held = 0.15
			if (e.length - c.s if c.d > 0 else c.s) <= maxf(ex, 1) + 6: _begin_turn(c); turning = true
	var tv := clampf(gap * 2.1, 0, c.mx * (0.62 if turning and absf(wrapf((c.turn[3] - c.turn[2]).angle() - c.h, -PI, PI)) > 0.4 else 1.0)); var nv := c.v + clampf(tv - c.v, -520 * dt, 130 * dt); c.brake = nv < c.v - 0.5 or nv < 6; c.v = nv
	if turning:
		c.tt += c.v * dt / c.tl; var u := minf(c.tt, 1.0); var p := c.turn[0].bezier_interpolate(c.turn[1], c.turn[2], c.turn[3], u); var dv := c.turn[0].bezier_derivative(c.turn[1], c.turn[2], c.turn[3], u)
		if dv.length_squared() > 1 and c.v > 1: c.h = dv.angle()
		c.pos = p
		if c.tt >= 1: c.e = c.ne; c.d = c.nd; c.off = c.no; c.ne = -1; c.turn = PackedVector2Array(); _place(c)
	else: c.s += c.d * c.v * dt; c.s = clampf(c.s, 0, e.length); _place(c)
	if c.v > 25:
		for d: Crowd.Ped in r.crowd.around(c.pos + f * (c.hl + 12)):
			var o := d.pos - c.pos; var al := o.dot(f); var b := o.dot(sd)
			if al > 10 and al < c.hl + c.v * 0.2 + 8 and absf(b) < c.hw + 5 and not (d.st == Crowd.SHOVED and d.t > 0.45): r.crowd.shove(d, f * 0.35 + sd * (1.0 if b >= 0 else -1.0), 165, 0.7)
## Do not enter a junction when the far side has no room.
func _box_full(c: Car, n: int) -> bool:
	var e := r.city.edges[c.ne]; var s := e.x0 + c.hl + 30 if c.nd > 0 else e.length - e.x1 - c.hl - 30; var p := r.city.at(e, clampf(s, 0, e.length), c.no)
	for o in cars:
		if o != c and o.v < 60 and o.pos.distance_squared_to(p) < pow(o.hl + c.hl * 0.6, 2): return true
	return false

func _park_van() -> void:
	var n := 0
	for c in cars: n += int(c.parked > 0)
	if n >= 2 + int(r.progress * 3): return
	var p := r.cam.position + Vector2(r.rng.randf_range(-1, 1), r.rng.randf_range(-1, 1)) * (r.half + Vector2(300, 300)); var q := r.city.nearest_edge(p, 1, true)
	if q.is_empty(): return
	var e := r.city.edges[q.e]
	if not e.has_bike or e.length < 340 or r.events.edge_shut(q.e): return
	var s := clampf(q.s, e.x0 + 110, e.length - e.x1 - 110); var at := r.city.at(e, s, e.bike)
	if off_screen(at, 100) < 0: return
	for j in r.jobs + r.calls:
		if at.distance_squared_to(j.at) < 150 * 150: return
	for o in cars:
		if o.pos.distance_squared_to(at) < 120 * 120: return
	var c := Car.new(); c.kind = "van" if r.rng.randf() < 0.75 else "truck"; c.hl = KIND[c.kind][0]; c.hw = KIND[c.kind][1]; c.e = q.e; c.d = int((e.lanes[0] as Vector2).y); c.off = e.bike; c.s = s; c.parked = 9999; c.v = 0; _place(c); cars.append(c)
## A cab stopped beside the bike lane sometimes opens its door, after a warning blink.
func _doors(c: Car, dt: float) -> void:
	if c.door >= 0:
		c.door += dt; c.held = 0.3
		if c.door > 1.0 and c.door < 3.2 and r.down <= 0 and r.inv <= 0:
			var f := Vector2.from_angle(c.h); var hinge := c.pos + f * 8 - Vector2(-f.y, f.x) * (c.hw + 9)
			if r.pos.distance_squared_to(hinge) < 24 * 24 and r.speed > 90: r.crash(-r.vel * 0.4, 8); r.pop(r.pos + Vector2(0, -56), "DOORED!", UI.RED)
		if c.door > 3.6: c.door = -1; c.held = 0
	elif door_cd <= 0 and c.v < 5 and c.kind in ["taxi", "blue", "suv"] and r.city.edges[c.e].has_bike and c.off * signf(r.city.edges[c.e].bike) > -30 and c.turn.is_empty():
		if r.pos.distance_to(c.pos) < 420: c.door = 0; door_cd = r.rng.randf_range(7, 14)

func _hit(c: Car) -> void:
	var q := r.pos - c.pos
	if absf(q.x) > 130 or absf(q.y) > 130: return
	var f := Vector2.from_angle(c.h); var sd := Vector2(-f.y, f.x); var rh := Vector2.from_angle(r.heading); var sp := r.vel.length()
	for t: float in [-12.0, 4.0, 22.0]:
		var o := q + rh * t; var a := o.dot(f); var b := o.dot(sd); var ox := c.hl + 6 - absf(a); var oy := c.hw + 6 - absf(b)
		if ox > 0 and oy > 0:
			var n := f * signf(a) if ox < oy else sd * signf(b); var cv := f * c.v; var into := (cv - r.vel).dot(n)
			if into > 95 and r.inv <= 0 and r.down <= 0 and c.v < 45:      # riding into a stopped car is a bump, not a crash
				r.speed *= 0.15; r.vel = n * 60; r.inv = 0.9; r.shake = 5; Sound.play("scrape"); r.pop(r.pos + Vector2(0, -30), "OOF", UI.RED); r.hurt(5 if into > 160 else 3, "car")
				if r.over: return
			elif into > 95 and r.inv <= 0 and r.down <= 0: r.crash(n * 170 + cv * 0.4, 15 if into > 190 else 10); if r.over: return
			elif r.down <= 0:
				r.speed *= 1 - minf(1, 1.0 / 60 * 2.2)
				if c.scr < r.t and (r.vel - cv).length() > 120: c.scr = r.t + 1.5; Sound.play("scrape"); r.pop(r.pos + Vector2(0, -30), "SCRAPE!", UI.YEL)
			var np := r.pos + n * minf(ox, oy)
			if r.city.clearance(np.x, np.y) > 9: r.pos = np
			return
		elif r.down <= 0 and sp > 140 and ox > -13 and oy > -13 and c.parked <= 0 and c.v + sp > 190 and c.nm < r.t: c.nm = r.t + 3; r.near_miss(4); r.pop(r.pos + Vector2(0, -30), "CLOSE ONE!", UI.GRN)
	if r.parts.has("skitch") and c.v > 60 and r.down <= 0:
		var a := q.dot(f) + c.hl
		if a < -14 and a > -60 and absf(q.dot(sd)) < 20 and rh.dot(f) > 0.8: r.tow = 0.25; r._hint("tow", "FREE RIDE!")
