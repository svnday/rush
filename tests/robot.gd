extends SceneTree
## Rides a robot through every way across every junction with the real riding code, and lists places it cannot get through.
## godot --headless --path . --script tests/robot.gd [-- --from=0 --to=99999]

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var R: GDScript = load("res://game/run.gd"); var r: Node2D = R.new(); r.setup({"seed": 3, "bike": "road", "hood": "Midtown"}); root.add_child(r); r.frozen = true; r.control = "bot"; r.traffic.cars.clear(); r.crowd.peds.clear(); r.crowd.hash_.clear()
	var city: RefCounted = r.city; var a := 0; var b: int = city.nodes.size(); var bad := []; var trips := 0
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--from="): a = int(s.substr(7))
		if s.begins_with("--to="): b = mini(b, int(s.substr(5)))
	for n in range(a, b):
		var j: RefCounted = city.nodes[n]; r.world.update_view(j.pos, Vector2(300, 300), 99)
		for u: RefCounted in j.legs:
			for v: RefCounted in j.legs:
				if u == v or j.legs.size() < 2: continue
				var p0 := _pt(city, u, 1); var p1 := _pt(city, v, 0); trips += 1; r.pos = p0; r.vel = Vector2.ZERO; r.speed = 0; r.hp = 1e6; r.injuries.clear(); r.down = 0; r.heading = (j.pos - p0).angle(); var ok := false; var mid: Vector2 = j.pos; var stage := 0; var best := 1e9; var since := 0
				for i in 900:
					var to := mid if stage == 0 else p1
					if stage == 0 and r.pos.distance_to(mid) < 60: stage = 1
					r.input_dir = (to - r.pos).normalized(); r.inv = 1; r.t += 1.0 / 30; r.edge_now = {}; r._ride(1.0 / 30)
					var d: float = r.pos.distance_to(p1)
					if d < 40: ok = true; break
					if d < best - 1 or stage == 0 and i < 200: best = d; since = 0
					else: since += 1
					if since > 90: break
				if not ok: bad.append([n, city.edges[u.e].name, city.edges[v.e].name, r.pos.round(), p1.round()])
		r.pops.clear(); r.fx.clear()
	print("junctions %d-%d trips %d failed %d" % [a, b, trips, bad.size()])
	for q: Array in bad.slice(0, 60): print(q)
	quit(1 if bad.size() else 0)
func _pt(city: RefCounted, l: RefCounted, _in: int) -> Vector2:
	var e: RefCounted = city.edges[l.e]; var d := minf(maxf(e.x0 if l.end == 0 else e.x1, 0) + 60, e.length * 0.5); return city.at(e, d if l.end == 0 else e.length - d)
