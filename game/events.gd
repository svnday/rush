class_name Events extends RefCounted
## Block parties, parades, protests and riots: whole areas that shut until they are over or the rider can open them.

var r: Run
var next := 0.0
var pushing := false
func _init(run: Run) -> void: r = run; next = r.length * 0.15

func step(dt: float) -> void:
	pushing = false; next -= dt; var changed := false
	for c in r.closures:
		c.left -= dt; c.open = r.opens(c.kind)
		if c.left <= 0: changed = true; r.say("%s IS OVER. STREETS ARE OPEN." % c.name)
	if changed: r.closures = r.closures.filter(func(c: Dictionary) -> bool: return c.left > 0); _apply()
	var n := near(r.pos)
	if not n.is_empty() and n.open: pushing = true
	if next <= 0: next = 0.05 if not _start() else r.rng.randf_range(100, 160) * clampf(r.length / 1200.0, 0.4, 1.0)

func _apply() -> void:
	var all := {}; var shut := {}
	for c in r.closures:
		if not r.opens(c.kind):
			for e: int in c.edges: all[e] = 1
			for n: int in c.nodes: shut[n] = 1
	r.city.set_closed(all, shut)

func _start() -> bool:
	if r.closures.size() >= 3: return true
	var kinds := ["party", "party", "parade", "parade", "protest", "protest"]
	if r.progress > 0.55: kinds += ["riot", "riot", "riot"]
	return start(kinds[r.rng.randi() % kinds.size()])
## Try to shut an area on or near the way the rider is going. Returns false if no fair place was found.
func start(kind: String, force_at := Vector2.INF) -> bool:
	for tries in (12 if force_at != Vector2.INF else 1):      # one try per frame keeps the game smooth
		var target := r.pos + Vector2.from_angle(r.rng.randf() * TAU) * 3500
		if not r.jobs.is_empty(): target = r.jobs[0].at
		var c := r.pos.lerp(target, r.rng.randf_range(0.35, 0.75)) + Vector2(r.rng.randf_range(-900, 900), r.rng.randf_range(-900, 900))
		if force_at != Vector2.INF: c = force_at
		var h: Vector2 = {"party": Vector2(800, 1250), "parade": Vector2(260, 3000), "protest": Vector2(1500, 1700), "riot": Vector2(1500, 1700)}[kind]; var rect := Rect2(c - h, h * 2); var edges := PackedInt32Array(); var nodes := {}; var name := ""
		if kind == "parade":
			var ne := r.city.nearest_edge(c, 2, true)
			if ne.is_empty(): continue
			name = r.city.edges[ne.e].name
			for z: int in r.city.by_name[name]:
				var e := r.city.edges[z]
				if not e.lanes.is_empty() and rect.grow_individual(900, 0, 900, 0).has_point(e.pts[0]): edges.append(e.i); nodes[e.a] = 1; nodes[e.b] = 1
			if edges.size() < 6: continue
		else:
			for z: int in r.city.edges_in(rect):
				var e := r.city.edges[z]
				if e.kind < City.K.GREENWAY and e.kind != City.K.DRIVE and rect.has_point(e.pts[0]) and rect.has_point(e.pts[-1]): edges.append(e.i); nodes[e.a] = int(nodes.get(e.a, 0)) + 1; nodes[e.b] = int(nodes.get(e.b, 0)) + 1
			if edges.size() < 10: continue
			for n: int in nodes.keys():
				if nodes[n] < r.city.nodes[n].legs.size(): nodes.erase(n)
			name = r.city.hood(c).to_upper()
		var q := {"kind": kind, "rect": rect, "edges": edges, "set": {}, "nodes": nodes, "name": "%s ON %s" % [Items.BLOCK_NAME[kind], name] if kind == "parade" else "%s IN %s" % [name, Items.BLOCK_NAME[kind]], "open": r.opens(kind), "left": r.rng.randf_range(150, 240)}
		if kind != "parade": q.name = "%s IN %s" % [Items.BLOCK_NAME[kind], name]
		for e in edges: q.set[e] = 1
		if force_at == Vector2.INF and not _fair(q): continue
		r.closures.append(q); _apply(); r.say("%s. %s" % [q.name, "YOU CAN PUSH THROUGH." if q.open else "FIND ANOTHER WAY."]); Sound.play("siren_far", -8)
		for j in r.jobs:      # a closure on the way buys time
			if j.stage == "drop": var was: float = j.left; r.city.route(r.pos, j.at); j.left = maxf(was, minf(r.city.last_len, 30000) / 135.0 + 12); j.total = maxf(j.total, j.left)
		return true
	return false
func _fair(q: Dictionary) -> bool:
	if distance(q, r.pos) < r.half.x * 1.6 + 300: return false
	for j in r.jobs:
		if near_of(q, j.at, 260) or near_of(q, j.to, 260): return false
	for c in r.calls:
		if near_of(q, c.at, 260) or near_of(q, c.to, 260): return false
	var keep := r.closures.duplicate(); r.closures.append(q); _apply(); var ok := true
	for j in r.jobs + r.calls:
		for p: Vector2 in [j.at, j.to]:
			r.city.route(r.pos, p)
			if r.city.last_len > 1e6: ok = false
	r.closures = keep; _apply(); return ok

func distance(q: Dictionary, p: Vector2) -> float:
	if q.kind == "parade":
		var d := 1e9
		for e: int in q.edges: d = minf(d, Geometry2D.get_closest_point_to_segment(p, r.city.edges[e].pts[0], r.city.edges[e].pts[-1]).distance_to(p))
		return d
	var c := p.clamp(q.rect.position, q.rect.end); return c.distance_to(p)
func near_of(q: Dictionary, p: Vector2, m: float) -> bool:
	if q.kind != "parade": return (q.rect as Rect2).grow(m).has_point(p)
	return (q.rect as Rect2).grow(900 + m).has_point(p) and distance(q, p) < 110 + m * 0.3
func near_closed(p: Vector2, m: float) -> bool:
	for q in r.closures:
		if near_of(q, p, m): return true
	return false
func inside(q: Dictionary, p: Vector2, ne := {}) -> bool:
	if not (q.rect as Rect2).grow(900 if q.kind == "parade" else 60).has_point(p): return false
	if ne.is_empty(): ne = r.city.nearest_edge(p)
	if ne.is_empty(): return false
	var e := r.city.edges[ne.e]
	if ne.d > e.w * 0.5 + e.walk + 6: return q.kind != "parade" and (q.rect as Rect2).has_point(p) and r.city.terrain(p.x, p.y) in [City.T.LOT, City.T.RUBBLE, City.T.GRASS, City.T.PLAZA, City.T.PATH]
	if ne.s < maxf(e.x0 + 30, 20) and ne.s < e.length * 0.5: return q.nodes.has(e.a) and (q.kind != "parade" or ne.s < e.x0 + 4 or q.set.has(ne.e))
	if e.length - ne.s < maxf(e.x1 + 30, 20): return q.nodes.has(e.b) and (q.kind != "parade" or e.length - ne.s < e.x1 + 4 or q.set.has(ne.e))
	return q.set.has(ne.e)
## Which event contains this point, opened or not.
func near(p: Vector2) -> Dictionary:
	for q in r.closures:
		if inside(q, p): return q
	return {}
func blocked(p: Vector2) -> String:
	for q in r.closures:
		if not q.open and inside(q, p): return q.kind
	return ""
func edge_shut(e: int) -> bool:
	for q in r.closures:
		if q.set.has(e): return true
	return false
func node_shut(n: int) -> bool:
	for q in r.closures:
		if q.nodes.has(n): return true
	return false
