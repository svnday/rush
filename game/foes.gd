class_name Foes extends RefCounted
## Rival couriers, e-bikes, the street characters, rats and pigeons.

class Foe:
	var kind := ""; var pos: Vector2; var h := 0.0; var v := 0.0; var t := 0.0; var out := 0.0; var ph := 0.0; var e := 0; var d := 1; var off := 0.0; var s := 0.0; var skin := ""; var cd := 0.0; var st := 0; var to := Vector2.ZERO; var fling := Vector2.ZERO; var dogs := []; var dead := false
class Critter:
	var pos: Vector2; var rat := false; var h := 0.0; var fly := false; var t := 0.0; var done := false
var r: Run
var foes: Array[Foe] = []
var crit: Array[Critter] = []
var next_rider := 14.0
var next_char := 22.0
func _init(run: Run) -> void: r = run

func step(dt: float) -> void:
	next_rider -= dt; next_char -= dt
	if next_rider <= 0: next_rider = lerpf(20, 8, r.progress) * r.rng.randf_range(0.7, 1.3); spawn_rider()
	if next_char <= 0: next_char = lerpf(22, 11, r.progress) * r.rng.randf_range(0.7, 1.3); spawn_char(_local())
	for x in foes:
		x.t += dt; x.cd -= dt; x.ph += dt * 6
		if r.traffic.off_screen(x.pos, 500) > 0: x.dead = true; continue
		if x.out > 0: x.out -= dt; x.h += 9 * dt; x.pos = _slide(x.pos, x.fling * dt); x.fling *= exp(-3 * dt); if x.out <= 0 and x.kind in ["rival", "ebike"]: x.dead = true
		if x.out > 0: continue
		match x.kind:
			"rival", "ebike": _ride(x, dt)
			"sprinter": _sprint(x, dt)
			"king": x.s += x.d * 30 * dt; _on_edge(x)
			"squeegee": _squeegee(x, dt)
			"mascot": _mascot(x, dt)
			"walker": _walker(x, dt)
		if x.kind != "rival" and x.kind != "ebike" and r.city.edges[x.e].length > 0 and (x.s < 40 or x.s > r.city.edges[x.e].length - 40) and x.kind in ["king", "walker"]: x.d = -x.d; x.s = clampf(x.s, 41, r.city.edges[x.e].length - 41)
		_touch(x)
		if r.over: return
	foes = foes.filter(func(x: Foe) -> bool: return not x.dead); _critters(dt)
func _slide(p: Vector2, v: Vector2) -> Vector2: var n := p + v; return n if r.city.clearance(n.x, n.y) > 8 else p
func _on_edge(x: Foe) -> void: x.pos = r.city.at(r.city.edges[x.e], x.s, x.off); x.h = r.city.dir.angle() + (0.0 if x.d > 0 else PI)
func _local() -> String:
	var h := r.city.hood(r.pos); var l := ["sprinter", "king", "squeegee", "walker"]
	if h in ["Times Square", "Midtown", "Garment District", "Hell's Kitchen"]: l += ["mascot", "mascot", "mascot"]
	if h in ["Upper West Side", "Upper East Side", "West Village", "Central Park"]: l += ["walker", "walker"]
	return l[r.rng.randi() % l.size()]

## Riders come up from behind, or against you, in the bike lane.
func spawn_rider() -> void:
	if r.edge_now.is_empty(): return
	var q := r.edge_now; var e := r.city.edges[q.e]; var x := Foe.new(); x.kind = "ebike" if r.rng.randf() < 0.45 else "rival"; x.skin = "ebike" if x.kind == "ebike" else ["rival", "rivalb", "rivalc"][r.rng.randi() % 3]
	var back := r.rng.randf() < 0.65; r.city.at(e, q.s); var with := 1 if r.city.dir.dot(Vector2.from_angle(r.heading)) > 0 else -1; x.d = with if back else -with; x.e = q.e; x.off = e.bike if e.has_bike else (e.w * 0.3 * x.d); x.v = 250.0 if x.kind == "ebike" else 225.0; x.s = q.s - with * (r.half.length() + 80) * (1 if back else -1)
	if x.s < 10 or x.s > e.length - 10:
		if e.length < 700: return
		x.s = clampf(x.s, 10, e.length - 10)
	_on_edge(x)
	if r.traffic.off_screen(x.pos, 10) < 0 or r.events.blocked(x.pos) != "": return
	foes.append(x)
	if back and x.kind == "rival": r.say("RIVAL COURIER ON YOUR TAIL!")
func _ride(x: Foe, dt: float) -> void:
	var e := r.city.edges[x.e]; x.s += x.d * x.v * dt
	for c in r.traffic.cars:      # swing around whatever is in the lane
		if c.v < 40 and c.pos.distance_squared_to(x.pos) < 120 * 120 and absf(c.off - x.off) < 24 and c.e == x.e and (c.s - x.s) * x.d > 0: x.cd = 0.6
	if x.st == 0: x.st = 1 if r.rng.randf() < 0.35 else 2      # one in three picks a fight
	var gp := (r.pos - x.pos).dot(Vector2.from_angle(x.h))
	if x.st == 2 and gp > 0 and gp < 170 and absf((r.pos - x.pos).cross(Vector2.from_angle(x.h))) < 36: x.cd = 0.5
	var want: float = (e.bike if e.has_bike else e.w * 0.3 * x.d) + (34.0 * (-signf(e.bike) if e.has_bike else -x.d) if x.cd > 0 else 0.0); x.off = move_toward(x.off, want, 70 * dt)
	if x.s < 0 or x.s > e.length:
		var end := 1 if x.s > e.length else 0; var j := r.city.nodes[e.b if end else e.a]; var best := 9.0; var g: City.Leg = null
		for l in j.legs:
			var o := r.city.edges[l.e]; var a := absf(wrapf(l.ang - x.h, -PI, PI))
			if l.e != x.e and a < best and not o.inner and not r.events.edge_shut(l.e): best = a; g = l
		if g == null: x.dead = true; return
		var p := x.pos; x.e = g.e; x.d = 1 if g.end == 0 else -1; x.s = 1.0 if g.end == 0 else r.city.edges[g.e].length - 1; var ne := r.city.edges[g.e]; x.off = clampf((p - r.city.at(ne, x.s)).dot(Vector2(-r.city.dir.y, r.city.dir.x)), -ne.w * 0.5, ne.w * 0.5)
	_on_edge(x)
	for s: Dictionary in r.gearsys.spills:
		if x.pos.distance_squared_to(s.p) < pow(s.r + 8, 2): wipe(x, "WIPEOUT!"); return
func wipe(x: Foe, word: String) -> void:
	if x.out > 0: return
	x.out = 1.6; x.fling = Vector2.from_angle(x.h) * x.v * 0.6; r.pop(x.pos + Vector2(0, -24), word, UI.GRN); Sound.play("crash", -6)
	if x.kind in ["rival", "ebike"]: r.gain_flow(8)

func spawn_char(kind: String) -> void:
	var f := Vector2.from_angle(r.heading); var p := r.pos + f * (r.half.x * absf(f.x) + r.half.y * absf(f.y) + r.rng.randf_range(80, 260)); var q := r.city.nearest_edge(p, 1, true)
	if q.is_empty() or q.d > 160 or r.events.edge_shut(q.e): return
	var e := r.city.edges[q.e]
	if e.length < 260: return
	var x := Foe.new(); x.kind = kind; x.skin = kind; x.e = q.e; x.s = clampf(q.s, e.x0 + 70, e.length - e.x1 - 70); x.d = 1 if r.rng.randf() < 0.5 else -1; var side := 1 if r.rng.randf() < 0.5 else -1
	match kind:
		"king": x.off = e.bike if e.has_bike else e.w * 0.5 - 24; x.v = 30
		"squeegee": x.off = 0; x.s = e.length - (e.cw1 if e.cw1 > 0 else 40) - 70
		"walker":
			x.off = side * (e.w * 0.5 + e.walk * 0.5); x.v = 34
			for i in 3: x.dogs.append(Vector2(r.rng.randf_range(26, 46), (i - 1) * 17.0))
		_: x.off = side * (e.w * 0.5 + e.walk * 0.45)
	_on_edge(x); x.st = side
	if r.traffic.off_screen(x.pos, 20) < 0 or r.city.clearance(x.pos.x, x.pos.y) < 8: return
	foes.append(x)
## The Sprinter shouts first, then bolts straight across the road.
func _sprint(x: Foe, dt: float) -> void:
	var e := r.city.edges[x.e]
	if x.v == 0:
		x.h = (r.pos - x.pos).angle()
		if x.pos.distance_to(r.pos) < 330 and x.cd <= 0 and x.to == Vector2.ZERO: x.to = r.city.at(e, x.s, -x.off); x.cd = 0.8; r.pop(x.pos + Vector2(0, -28), ["AAAAAAH!", "THEY'RE COMING!", "NOT TODAY!"][r.rng.randi() % 3], UI.YEL)
		elif x.to != Vector2.ZERO and x.cd <= 0: x.v = 235
	else:
		var g := x.to - x.pos; x.h = g.angle(); x.pos += g.limit_length(x.v * dt)
		for d: Crowd.Ped in r.crowd.around(x.pos):
			if d.st != Crowd.SHOVED and d.pos.distance_squared_to(x.pos) < 300: r.crowd.shove(d, d.pos - x.pos, 120)
		if g.length() < 6: x.v = 0; x.off = -x.off; x.cd = 5; x.to = Vector2.ZERO
func _squeegee(x: Foe, dt: float) -> void:
	var e := r.city.edges[x.e]; var red := r.city.light(e.b, e.group[1]) == 2; var goal: float = 0.0 if red else signf(x.st) * (e.w * 0.5 + 10); x.off = move_toward(x.off, goal, 60 * dt); _on_edge(x); x.h += PI / 2 * signf(goal - x.off)
	if red and absf(x.off) < 4 and x.cd <= 0: x.cd = 6; r.pop(x.pos + Vector2(0, -26), "CLEAN YOUR WINDOWS?", UI.CREAM)
func _mascot(x: Foe, dt: float) -> void:
	var g := r.pos - x.pos
	if g.length() < 260 and x.t < 22:
		x.h = g.angle(); x.pos = _slide(x.pos, g.normalized() * 95 * dt)
		if x.cd <= 0: x.cd = 4; r.pop(x.pos + Vector2(0, -30), ["PHOTO? FIVE BUCKS!", "TIP YOUR HERO!", "SMILE!"][r.rng.randi() % 3], UI.CREAM)
	else: x.h += sin(r.t) * dt
func _walker(x: Foe, dt: float) -> void: x.s += x.d * x.v * dt; _on_edge(x)
func dog_pos(x: Foe, i: int) -> Vector2:
	var f := Vector2.from_angle(x.h); var o: Vector2 = x.dogs[i]; return x.pos + f * (o.x + sin(x.ph * 0.5 + i) * 5) + Vector2(-f.y, f.x) * (o.y + cos(x.ph * 0.4 + i * 2) * 7)

func _touch(x: Foe) -> void:
	if r.down > 0: return
	var q := x.pos - r.pos; var d := q.length(); var sp := r.vel.length()
	if x.kind == "walker" and d < 70 and r.inv <= 0 and sp > 70:
		for i in x.dogs.size():
			var c := Geometry2D.get_closest_point_to_segment(r.pos, x.pos, dog_pos(x, i))
			if c.distance_to(r.pos) < 10: r.speed *= 0.3; r.vel *= 0.3; r.inv = 1.0; Sound.play("bark"); r.pop(r.pos + Vector2(0, -32), "TANGLED IN THE LEASH!", UI.YEL); r.hurt(2, "leash"); x.cd = 1; return
	var rad := 34.0 if x.kind in ["rival", "ebike"] else (28.0 if x.kind == "king" else 20.0)
	if d >= rad or r.inv > 0: return
	match x.kind:
		"rival", "ebike": r.speed *= 0.35; r.inv = 1; r.shake = 5; Sound.play("hit"); r.pop(r.pos + Vector2(0, -34), "OUTTA MY WAY!", UI.RED); x.off += signf(x.off - 0.01) * -14; r.hurt(5, "rival")
		"king": r.speed *= 0.3; r.vel = -q.normalized() * 40; r.inv = 0.8; Sound.play("scrape"); r.pop(x.pos + Vector2(0, -30), "MIND THE KINGDOM!"); if sp > 120: r.hurt(4, "king")
		"mascot": r.speed *= 0.45; r.inv = 0.8; Sound.play("brush"); r.pop(x.pos + Vector2(0, -30), "NO TIP?!"); x.out = 0.5; x.fling = q.normalized() * 120; x.t = 99
		_: r.speed *= 0.4; r.inv = 1; r.shake = 4; Sound.play("hit"); r.pop(x.pos + Vector2(0, -26), "HEY!"); x.out = 0.6; x.fling = q.normalized() * 130; r.hurt(5 if x.kind == "sprinter" else 4, x.kind)

func _critters(dt: float) -> void:
	if crit.size() < 20:
		var p := r.cam.position + Vector2(r.rng.randf_range(-1.6, 1.6) * r.half.x, r.rng.randf_range(-1.6, 1.6) * r.half.y); var q := r.city.terrain(p.x, p.y)
		if q in [City.T.ROAD, City.T.BIKE, City.T.LOT, City.T.GRASS, City.T.PLAZA] and r.traffic.off_screen(p, 10) > 0: var c := Critter.new(); c.pos = p; c.rat = r.rng.randf() < 0.45; c.h = r.rng.randf() * TAU; crit.append(c)
	var sp := r.vel.length()
	for c in crit:
		var d := c.pos.distance_to(r.pos)
		if not c.fly and d < 44 and sp > 40 and r.rng.randf() < 0.2: scare(c)
		if c.fly:
			c.t += dt; c.pos += Vector2.from_angle(c.h) * (120 if c.rat else 190) * dt
			if c.rat and c.t > 1: c.fly = false; c.t = 0
		else:
			if r.rng.randf() < dt: c.h = r.rng.randf() * TAU
			c.pos += Vector2.from_angle(c.h) * (22 if c.rat else 7) * dt
			if d < 13 and sp > 60 and r.down <= 0 and not c.done: c.done = true; scare(c); r.speed *= 0.8; Sound.play("squeak" if c.rat else "coo", -4); r.pop(c.pos + Vector2(0, -14), "SQUEAK!" if c.rat else "COO!")
		if c.rat and r.city.clearance(c.pos.x, c.pos.y) < 3: c.h += PI
	crit = crit.filter(func(c: Critter) -> bool: return c.t < 4 and r.traffic.off_screen(c.pos, 190) < 0)
func scare(c: Critter) -> void:
	if not c.fly: c.fly = true; c.t = 0; c.h = (c.pos - r.pos).angle() + r.rng.randf_range(-0.8, 0.8)
