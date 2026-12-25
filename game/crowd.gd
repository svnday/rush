class_name Crowd extends RefCounted
## Pedestrians: they keep to sidewalks, wait for the light, cross at crosswalks, and get pushed aside, never hurt.

enum {WALK, WAIT, CROSS, SHOVED, STAND, READ, JOG, DARE, FOLLOW, MAD_AT, FILM}
## Who you meet depends on where you are: indices of the 20 looks in sprites.png.
const LOOKS := {"suits": [12, 13, 12, 13, 2, 11, 18], "tourists": [1, 7, 1, 7, 4, 10, 8], "families": [17, 16, 5, 0, 9, 17], "locals": [0, 3, 5, 6, 9, 11, 14, 15, 18, 19], "shoppers": [4, 10, 4, 10, 8, 15, 2]}
const AREA := {"Financial District": ["suits", "suits", "locals"], "Civic Center": ["suits", "locals"], "Midtown": ["suits", "tourists", "locals", "shoppers"], "Times Square": ["tourists", "tourists", "tourists", "locals"], "SoHo": ["shoppers", "shoppers", "locals"], "Upper West Side": ["families", "locals"], "Upper East Side": ["families", "shoppers", "suits"], "Central Park": ["tourists", "families", "locals"], "Chinatown": ["locals", "shoppers", "tourists"]}
const SAY := ["EXCUSE YOU!", "HEY!", "RUDE!", "WHOA!", "MY COFFEE!", "SERIOUSLY?"]
const MAD := ["HEY!", "WATCH IT!", "YO!", "I'M WALKIN' HERE!", "BIKE LANE?!", "ARE YOU KIDDING ME?"]
class Ped:
	var pos: Vector2; var h := 0.0; var st := WALK; var was := WALK; var look := 0; var e := 0; var side := 1; var d := 1; var s := 0.0; var jit := 0.0; var spd := 34.0; var t := 0.0; var vel := Vector2.ZERO
	var near := 0.0; var ph := 0.0; var idle := false; var to := Vector2.ZERO; var n := 0; var group := 0; var skin := "p"; var home := Vector2.ZERO; var corner := false; var dead := false; var lead: Ped = null; var slot := Vector2.ZERO; var angry := false
var r: Run
var peds: Array[Ped] = []
var hash_: Dictionary = {}
var scene_cd := 0.0
var area := ""
func _init(run: Run) -> void: r = run

func density() -> float:
	var h := r.city.hood(r.pos)
	if h in ["Times Square"]: return 1.4
	if h in ["Midtown", "SoHo", "Chinatown", "Garment District", "Greenwich Village"]: return 1.2
	if h in ["Central Park", "Harlem", "Battery Park City", "Stuyvesant Town", "East Harlem"]: return 0.6
	return 0.9
func target_n() -> int: return int((100 + 100 * r.progress) * density() * clampf(r.half.x * r.half.y / 129600.0, 0.6, 1.5))
func fill() -> void:
	for i in 700:
		if peds.size() >= target_n(): break
		_spawn(true)
func around(p: Vector2) -> Array:
	var c := Vector2i(floori(p.x / 48), floori(p.y / 48)); var out := []
	for i in range(c.x - 1, c.x + 2):
		for j in range(c.y - 1, c.y + 2): var l: Variant = hash_.get(Vector2i(i, j)); if l != null: out.append_array(l)
	return out

func _look() -> int:
	var a: Array = AREA.get(area, ["locals", "locals", "families", "shoppers"]); var l: Array = LOOKS[a[r.rng.randi() % a.size()]]; return l[r.rng.randi() % l.size()]
func _add(p: Vector2, st: int, h: float, like: Ped = null) -> Ped:
	if not r.city.terrain(p.x, p.y) in [City.T.WALK, City.T.PLAZA, City.T.PATH] or r.city.clearance(p.x, p.y) < 4: return null
	var x := Ped.new(); x.look = _look(); x.pos = p; x.home = p; x.st = st; x.was = st; x.h = h; x.spd = r.rng.randf_range(30, 44); x.ph = r.rng.randf() * 9; x.jit = r.rng.randf_range(-1, 1)
	if like: x.e = like.e; x.side = like.side; x.s = like.s; x.d = like.d
	peds.append(x); return x
## Small street scenes just out of view: a queue at a food cart, a ring round a street dancer, a tour group in tow, a train letting out.
func _scene() -> void:
	var p := r.cam.position + Vector2(r.rng.randf_range(-1, 1), r.rng.randf_range(-1, 1)) * (r.half + Vector2(330, 330))
	if r.traffic.off_screen(p, 60) < 0: return
	var q := r.city.nearest_edge(p)
	if q.is_empty() or q.d > 220 or r.events.edge_shut(q.e): return
	var e := r.city.edges[q.e]
	if e.walk < 22 or e.length < 260: return
	var x := Ped.new(); x.e = q.e; x.side = 1 if r.rng.randf() < 0.5 else -1; x.s = clampf(q.s, e.x0 + 60, e.length - e.x1 - 60); x.d = 1 if r.rng.randf() < 0.5 else -1; var k := r.rng.randf(); var at := _line(x, e); var along := r.city.dir
	if r.traffic.off_screen(at, 60) < 0: return
	if k < 0.3:      # a queue, one behind the other, along the building side
		x.jit = 0.9; at = _line(x, e)
		for i in r.rng.randi_range(4, 7): _add(at + along * i * 19.0, STAND, (-along).angle(), x)
	elif k < 0.5:    # people round a dancer
		var mid := _add(at, STAND, 0, x)
		if mid: mid.angry = true; mid.t = 1e9
		for i in 7: var a := i * TAU / 7; _add(at + Vector2.from_angle(a) * 27, STAND, a + PI, x)
	elif k < 0.75:   # a tour group behind its guide
		var g := _add(at, WALK, along.angle(), x)
		if g:
			g.look = 1; g.spd = 30
			for i in r.rng.randi_range(4, 7): var y := _add(at - along * x.d * (20.0 + i * 13), FOLLOW, g.h, x); if y: y.lead = g; y.slot = Vector2(-20 - i * 13, -8 if i % 2 else 8); y.look = LOOKS.tourists[i % 7]; y.spd = 52
	else:            # a train just arrived: a burst of commuters all walking the same way
		for i in r.rng.randi_range(6, 10): var y := _add(at + along * r.rng.randf_range(-40, 40), WALK, along.angle(), x); if y: y.spd = r.rng.randf_range(44, 60); y.side = x.side
func _spawn(any: bool) -> void:
	var m := Vector2(170, 170); var p := r.cam.position + Vector2(r.rng.randf_range(-1, 1), r.rng.randf_range(-1, 1)) * (r.half + m)
	if not any and r.traffic.off_screen(p, 30) < 0: return
	var q := r.city.nearest_edge(p)
	if q.is_empty() or q.d > 260 or r.events.edge_shut(q.e): return
	var e := r.city.edges[q.e]; var x := Ped.new(); x.look = _look(); x.e = q.e; x.side = 1 if r.rng.randf() < 0.5 else -1; x.d = 1 if r.rng.randf() < 0.5 else -1; x.spd = r.rng.randf_range(26, 48); x.ph = r.rng.randf() * 9; x.jit = r.rng.randf_range(-1, 1)
	x.s = clampf(q.s, 0, e.length)
	if e.lanes.is_empty() and e.kind != City.K.PEDESTRIAN:
		if r.rng.randf() < 0.45: return
		x.st = JOG; x.spd = r.rng.randf_range(45, 85); x.jit = r.rng.randf_range(0, 7)
	elif r.rng.randf() < 0.14: x.st = STAND
	x.pos = _line(x, e); x.home = x.pos
	if x.st == STAND: x.h = r.rng.randf() * TAU
	if (not any and r.traffic.off_screen(x.pos, 20) < 0) or r.city.clearance(x.pos.x, x.pos.y) < 3: return
	var tr := r.city.terrain(x.pos.x, x.pos.y)
	if x.st != JOG and tr != City.T.WALK and tr != City.T.PLAZA and tr != City.T.PATH: return
	peds.append(x)
	if x.st == STAND:
		for i in r.rng.randi_range(1, 2):
			var y := Ped.new(); y.look = _look(); y.e = x.e; y.side = x.side; y.s = x.s; y.st = STAND; y.pos = x.pos + Vector2.from_angle(r.rng.randf() * TAU) * 17; y.home = y.pos; y.h = (x.pos - y.pos).angle(); x.h = (y.pos - x.pos).angle()
			if r.city.terrain(y.pos.x, y.pos.y) in [City.T.WALK, City.T.PLAZA]: peds.append(y)

func _off(x: Ped, e: City.Edge) -> float:
	if x.st == JOG: return x.side * (e.w * 0.5 - 8 - x.jit)
	if e.kind == City.K.PEDESTRIAN: return x.side * (e.w * 0.25 + x.jit * e.w * 0.2)
	return x.side * (e.w * 0.5 + 6 + (e.walk - 12) * (0.5 + 0.5 * x.jit))
func _line(x: Ped, e: City.Edge) -> Vector2: return r.city.at(e, clampf(x.s, 0, e.length), _off(x, e))

func shove(x: Ped, dir: Vector2, v: float, t := 0.75) -> void:
	if x.st != SHOVED: x.was = x.st
	x.st = SHOVED; x.t = t; x.vel = dir.normalized() * v; x.h = (-dir).angle(); x.angry = true

func step(dt: float) -> void:
	for i in 3:
		if peds.size() < target_n(): _spawn(false)
	area = r.city.hood(r.pos) if r._tick % 60 == 1 or area == "" else area; scene_cd -= dt
	if scene_cd <= 0 and peds.size() < target_n() * 1.35: scene_cd = 1.1; _scene()
	var old := hash_; hash_ = {}; var f := Vector2.from_angle(r.heading); var sd := Vector2(-f.y, f.x); var sp := r.vel.length(); var tick := r._tick; var ix := 0
	for x in peds:
		ix += 1; x.near -= dt; x.t -= dt; x.ph += dt * x.spd * 0.16; x.idle = false
		if (tick + ix) % 16 == 0 and r.traffic.off_screen(x.pos, 260) > 0: x.dead = true; continue
		match x.st:
			SHOVED:
				var np := x.pos + x.vel * dt
				if r.city.clearance(np.x, np.y) > 4: x.pos = np
				x.vel *= exp(-3.5 * dt)
				if x.vel.length_squared() > 4900:      # a hard shove topples into the next person, and the next
					var c: Variant = old.get(Vector2i(floori(x.pos.x / 48), floori(x.pos.y / 48)))
					if c != null:
						for y: Ped in c:
							if y != x and y.st != SHOVED and y.pos.distance_squared_to(x.pos) < 196: shove(y, y.pos - x.pos + x.vel * 0.05, x.vel.length() * 0.75, 0.45)
				if x.t <= 0:
					x.st = x.was if x.was in [STAND, JOG, CROSS, DARE, FOLLOW] else WALK
					if x.st in [STAND, WALK] and r.rng.randf() < 0.35: x.was = x.st; x.st = MAD_AT; x.t = r.rng.randf_range(0.8, 1.6)
			MAD_AT:      # turns round and lets you know
				x.idle = true; x.h += wrapf((r.pos - x.pos).angle() - x.h, -PI, PI) * minf(1, dt * 10)
				if x.t <= 0: x.st = x.was
			FILM:
				x.idle = true; x.h += wrapf((r.pos - x.pos).angle() - x.h, -PI, PI) * minf(1, dt * 7)
				if x.t <= 0: x.st = WALK
			FOLLOW:
				if x.lead == null or x.lead.dead: x.st = WALK
				else:
					var lf := Vector2.from_angle(x.lead.h); var g := x.lead.pos + lf * x.slot.x + lf.orthogonal() * x.slot.y - x.pos
					if g.length_squared() > 40: _go(x, g, minf(x.spd + 20, g.length() * 2 + 12), dt)
					else: x.idle = true; x.h = x.lead.h
			READ:
				x.idle = true
				if x.t <= 0: x.st = WALK
			STAND:
				var g := x.home - x.pos
				if g.length_squared() > 16: _go(x, g, 60, dt)
				elif x.t > 1e8: x.h += 5.5 * dt; x.idle = fmod(x.ph, 2.0) < 1      # the dancer
				else: x.idle = true; x.h += sin(r.t * 0.7 + x.ph) * 0.2 * dt
			_: _walk(x, dt, f, sd, sp)
		var k := Vector2i(floori(x.pos.x / 48), floori(x.pos.y / 48)); var l: Variant = hash_.get(k)
		if l == null: hash_[k] = [x]
		else: l.append(x)
	if tick % 16 == 0: peds = peds.filter(func(x: Ped) -> bool: return not x.dead)
	if r.down <= 0: _contacts(f, sd, sp)

func _go(x: Ped, g: Vector2, v: float, dt: float) -> bool:
	var l := g.length()
	if l < 2: return true
	x.pos += g / l * minf(v * dt, l); x.h += wrapf(g.angle() - x.h, -PI, PI) * minf(1, dt * 9); return l <= v * dt + 2

func _walk(x: Ped, dt: float, f: Vector2, sd: Vector2, sp: float) -> void:
	# a person who sees the bike coming takes a step to the side
	var b := x.pos - r.pos; var bf := b.dot(f)
	if x.look % 4 and sp > 60 and bf > 10 and bf < sp * 0.5 and x.st != WAIT:
		var bl := b.dot(sd)
		if absf(bl) < 30:
			var np := x.pos + sd * (signf(bl) if bl != 0 else 1.0) * 38 * dt; var a := r.city.terrain(np.x, np.y); var o := r.city.terrain(x.pos.x, x.pos.y)
			if r.city.clearance(np.x, np.y) > 4 and (a == City.T.WALK or o != City.T.WALK): x.pos = np
			x.h += wrapf((-b).angle() - x.h, -PI, PI) * minf(1, dt * 8); return
	var e := r.city.edges[x.e]
	match x.st:
		WALK, JOG:
			if x.corner: if _go(x, x.to - x.pos, maxf(x.spd, 44), dt): x.corner = false
			if x.corner: return
			var lo := e.x0 + 15; var hi := e.length - e.x1 - 15
			if x.st == JOG: lo = 4; hi = e.length - 4
			x.s += x.d * x.spd * dt
			if (x.d > 0 and x.s >= hi) or (x.d < 0 and x.s <= lo): x.s = clampf(x.s, minf(lo, hi), maxf(lo, hi)); _corner(x, e); return
			var p := _line(x, e); _go(x, p - x.pos, x.spd + minf(40, p.distance_to(x.pos) * 2), dt)
			# a rare dare across the middle of the block, only when nothing is coming
			if x.look == 5 and x.st == WALK and not e.lanes.is_empty() and x.s > lo + 100 and x.s < hi - 100 and r.rng.randf() < dt * 0.02 and _clear(x.pos, 260): x.st = DARE; x.side = -x.side; x.to = _line(x, e)
		WAIT:
			x.idle = true; x.h += wrapf((x.to - x.pos).angle() - x.h, -PI, PI) * minf(1, dt * 6)
			if x.t < 0 and r.city.can_walk(x.n, x.group) and _clear(x.pos.lerp(x.to, 0.4), 70): x.st = CROSS
		CROSS, DARE:
			if _go(x, x.to - x.pos, maxf(x.spd, 66), dt): x.st = WALK; x.d = x.d if x.st == DARE else (1 if r.rng.randf() < 0.5 else -1); _face_away(x, e)
func _face_away(x: Ped, e: City.Edge) -> void: x.d = 1 if x.s < e.length * 0.5 else -1
func _clear(p: Vector2, d: float) -> bool:
	for c in r.traffic.cars:
		if c.v > 10 and c.pos.distance_squared_to(p) < pow(d + c.hl, 2): return false
	return true
## At the end of a block: cross this street, or go round the corner.
func _corner(x: Ped, e: City.Edge) -> void:
	var end := 1 if x.d > 0 else 0; var n := e.b if end == 1 else e.a; var j := r.city.nodes[n]; var cw := e.cw1 if end == 1 else e.cw0
	if x.st == JOG or j.legs.size() < 2: x.d = -x.d; return
	if cw > 0 and not e.lanes.is_empty() and r.rng.randf() < 0.5:
		x.side = -x.side; x.s = e.length - cw if end == 1 else cw; x.to = _line(x, e); x.n = n; x.group = e.group[end]; x.st = WAIT; x.t = r.rng.randf_range(0, 0.7)
		var o := -x.side * (e.w * 0.5 + 6 + absf(x.jit) * 9); x.pos = x.pos.lerp(r.city.at(e, x.s + x.jit * 8, o), 0.0); return
	var k := -1
	for i in j.legs.size():
		if j.legs[i].e == x.e and j.legs[i].end == end: k = i
	var right := x.side * (1 if end == 0 else -1) > 0; var m := j.legs.size()
	for q in range(1, m):
		var l := j.legs[posmod(k + (q if right else -q), m)]; var o := r.city.edges[l.e]
		if r.events.edge_shut(l.e): continue
		if o.lanes.is_empty() and o.kind != City.K.PEDESTRIAN: continue
		var gap := absf(wrapf(l.ang - j.legs[k].ang, -PI, PI))
		if gap > 2.7 and cw <= 0: pass
		x.e = l.e; x.side = (-1 if right else 1) * (1 if l.end == 0 else -1); x.d = 1 if l.end == 0 else -1; x.s = minf(o.x0 + 16, o.length * 0.4) if l.end == 0 else o.length - minf(o.x1 + 16, o.length * 0.4); x.to = _line(x, o)
		if x.to.distance_to(x.pos) > 260: break
		x.corner = true; return
	x.d = -x.d

func _contacts(f: Vector2, sd: Vector2, sp: float) -> void:
	var reach := 10.5 if r.parts.has("narrow") else (15.5 if r.bag == "bigbag" else 14.0)
	for x: Ped in around(r.pos):
		var b := x.pos - r.pos; var t := clampf(b.dot(f), -16, 25); var q := (b - f * t).length()
		if q > 30: continue
		if q < reach and x.st != SHOVED:
			var lat := absf(b.dot(sd))
			if x.st == READ and lat > 4: shove(x, b, 60, 0.3); continue
			if r.inv <= 0 and sp > 45 and (sp < 125 or lat > 8):
				r.speed *= 0.9 if r.parts.has("elbow") else 0.8; r.inv = 0.3; Sound.play("brush", -6)
				if r.rng.randf() < 0.3: r.pop(x.pos + Vector2(0, -22), SAY[r.rng.randi() % SAY.size()])
			elif r.inv <= 0 and sp > 45:
				r.speed *= 0.32; r.vel *= 0.4; r.inv = 1; r.shake = 4; Sound.play("hit"); r.pop(x.pos + Vector2(0, -22), MAD[r.rng.randi() % MAD.size()]); r.hurt(3, "ped")
				if r.over: return
			shove(x, b + f * 8, 130); x.near = 2
		elif q < 28 and sp > 135 and x.near <= 0 and x.st != SHOVED: x.near = 3; r.near_miss(1.2); r.fx.append({"k": "near", "p": x.pos, "t": 0.35})
func sweep(p: Vector2, rad: float) -> void:
	for x: Ped in around(p):
		if x.st != SHOVED and x.pos.distance_squared_to(p) < rad * rad: shove(x, x.pos - p, 90, 0.5)
## After a crash the nearest people stop and get their phones out.
func gawk() -> void:
	var n := 0
	for x in peds:
		if x.st in [WALK, STAND] and x.pos.distance_squared_to(r.pos) < 190 * 190 and n < 9: x.st = FILM; x.corner = false; x.t = r.rng.randf_range(2.5, 4.5); n += 1
	if n > 2: r.pop(r.pos + Vector2(0, -62), ["YOU OKAY?", "I GOT THAT ON VIDEO!", "OHHHH!"][r.rng.randi() % 3])
