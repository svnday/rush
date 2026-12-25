class_name Bot extends RefCounted
## A robot rider. It reads the same street graph a person reads off the map, takes jobs, and rides them.

var r: Run
var path := PackedVector2Array()
var k := 0
var goal := Vector2.INF
var last := Vector2.ZERO
var still := 0.0
var stuck: Array = []
var replan := 0.0
var wiggle := 0.0
var danger := 0.0
func _init(run: Run) -> void: r = run; r.control = "bot"; last = r.pos

func _plan(g: Vector2) -> void:
	var city := r.city; goal = g; r.events._apply(); city.route(r.pos, g); path = PackedVector2Array(); k = 0; var ids := city.last_nodes; var prev := r.pos
	var here := city.nearest_edge(r.pos, 2); var there := city.nearest_edge(g, 2)
	for i in ids.size():      # keep near the middle of each street, bending at the corners
		path.append(city.nodes[ids[i]].pos)
		if i + 1 < ids.size():
			for l in city.nodes[ids[i]].legs:
				var e := city.edges[l.e]
				if (e.b if l.end == 0 else e.a) == ids[i + 1]:
					var way := 1.0 if l.end == 0 else -1.0; var off: float = e.bike if e.has_bike else (0.0 if e.lanes.is_empty() else (way * (e.w * 0.5 - 5) if not e.oneway else -(e.w * 0.5 - 13)))
					var a := minf(e.x0 + 30, e.length * 0.4); var b := e.length - minf(e.x1 + 30, e.length * 0.4); var n := maxi(1, int((b - a) / 160)); var pts := []
					for q in n + 1: pts.append(city.at(e, lerpf(a, b, float(q) / n), off))
					if l.end == 1: pts.reverse()
					path.append_array(PackedVector2Array(pts)); break
	if not here.is_empty() and not path.is_empty(): path.insert(0, city.at(city.edges[here.e], here.s))
	if not there.is_empty(): path.append(city.at(city.edges[there.e], there.s))
	path.append(g)

func think(dt: float) -> void:
	replan -= dt
	if not r.offer.is_empty(): r.take(r.rng.randi() % r.offer.size()); return
	for i in range(r.calls.size() - 1, -1, -1):
		if r.jobs.size() < 2 and r.load_now + int(r.calls[i].size) <= r.capacity: r.accept(i)
	if r.jobs.is_empty(): r.input_dir = Vector2.ZERO; still = 0; return
	var j: Dictionary = r.jobs[0]
	if goal != j.at or replan <= 0: _plan(j.at); replan = 4.0
	while k < path.size() - 1 and r.pos.distance_squared_to(path[k]) < 50 * 50: k += 1
	while k < path.size() - 1 and (path[k + 1] - path[k]).dot(r.pos - path[k]) > 0 and r.pos.distance_to(path[k]) < 160: k += 1
	# skip ahead when a later point is already closer
	for i in range(k + 1, mini(k + 3, path.size())):
		if r.pos.distance_squared_to(path[i]) < r.pos.distance_squared_to(path[k]): k = i
	var d := (path[k] - r.pos).normalized()
	d = _steer(d)
	var ne := r.edge_now; var hold := false
	if not ne.is_empty():      # wait at a red light like a careful rider
		var e := r.city.edges[ne.e]; r.city.at(e, ne.s); var fw := 1 if r.city.dir.dot(d) > 0 else 0; var cw := e.cw1 if fw else e.cw0; var to: float = (e.length - ne.s if fw else ne.s) - cw - 17
		if cw > 0 and to > -4 and to < 46 and r.city.light(e.b if fw else e.a, e.group[fw]) == 2: hold = true
	if hold: r.input_dir = Vector2.ZERO; still = 0; return
	still += dt
	if r.pos.distance_to(last) > 60: last = r.pos; still = 0
	if still > 3.0 and wiggle <= 0: wiggle = 0.9
	if wiggle > 0: wiggle -= dt; d = d.rotated(2.2)
	if still > 14.0 and OS.has_environment("RUSH_DEBUG"): print("  stuck at ", r.pos.round(), " next ", path[k].round(), " clear ", r.city.clearance(r.pos.x, r.pos.y), " cars ", r.traffic.cars.filter(func(c: Traffic.Car) -> bool: return c.pos.distance_to(r.pos) < 130).map(func(c: Traffic.Car) -> Array: return [(c.pos - r.pos).round(), c.kind, int(c.v), c.parked > 0, int(c.gap)]), " blocked ", r.blocked(r.pos + (path[k] - r.pos).normalized() * 14), " prop ", r.world.prop_hit(r.pos, 14))
	if still > 14.0: stuck.append([r.pos.round(), goal, r.t]); still = 0; r.pos = path[mini(k + 1, path.size() - 1)]; last = r.pos
	r.input_dir = Vector2.ZERO if danger > 190 and r.speed > 95 else d

## Look a second ahead in several directions and take the clearest one close to the way it wants to go.
func _steer(d: Vector2) -> Vector2:
	var best := d; var bs := 1e9; var v := maxf(r.speed, 110)
	for a: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7]:
		var u := d.rotated(a); var cost := absf(a) * 40
		for i: float in [0.15, 0.3, 0.5, 0.75, 1.0]:
			var p := r.pos + u * v * i; var w := 1.4 - i
			if r.city.clearance(p.x, p.y) < 12: cost += 130 * w
			if r.world.prop_hit(p, 10).z > 0: cost += 110 * w
			for c in r.traffic.cars:
				if absf(c.pos.x - r.pos.x) > 420 or absf(c.pos.y - r.pos.y) > 420: continue
				var f := Vector2.from_angle(c.h); var q := p - (c.pos + f * c.v * i)
				if absf(q.dot(f)) < c.hl + 24 and absf(q.cross(f)) < c.hw + 13: cost += 260 * w
			for x: Crowd.Ped in r.crowd.around(p):
				if x.st != Crowd.SHOVED and x.pos.distance_squared_to(p) < 20 * 20: cost += 45 * w
			for x in r.foes.foes:
				if x.pos.distance_squared_to(p) < 34 * 34: cost += 70 * w
		if cost < bs: bs = cost; best = u
	danger = bs
	return best
