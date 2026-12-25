extends SceneTree
## Fast rule checks: godot --headless --path . --script tests/run.gd
var bad := 0
var n := 0
func _initialize() -> void: OS.set_environment("RUSH_SAVE", "user://test.json"); _go.call_deferred()
func ok(name: String, c: bool, extra: Variant = "") -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", name, " ", extra)
func mk(c := {}) -> Node2D:
	var d := {"seed": 9, "length": 1200.0, "hood": "Midtown", "bike": "road"}; d.merge(c, true); var r: Node2D = load("res://game/run.gd").new(); r.setup(d); root.add_child(r); r.set_physics_process(false); r.control = "bot"; r.events.next = 1e9; r.foes.next_rider = 1e9; r.foes.next_char = 1e9; return r
func done(r: Node2D) -> void: root.remove_child(r); r.free()
func ride(r: Node2D, dir: Vector2, secs: float) -> void:
	r.input_dir = dir
	for i in int(secs * 60): r._ride(1.0 / 60); r.t += 1.0 / 60; r.inv = maxf(0, r.inv - 1.0 / 60)
func ped(r: Node2D, off: Vector2, st := 0) -> RefCounted:
	var x: RefCounted = load("res://game/crowd.gd").Ped.new(); x.pos = r.pos + off; x.home = x.pos; x.st = 4 if st == 0 else st; x.e = r.edge_now.e; r.crowd.peds.append(x); return x
func empty(r: Node2D) -> void: r.crowd.peds.clear(); r.crowd.hash_.clear(); r.traffic.cars.clear(); r.foes.foes.clear(); r.world.solid.clear(); r.edge_now = r.city.nearest_edge(r.pos)

func _go() -> void:
	var I: GDScript = load("res://game/items.gd")
	# riding
	var r := mk(); empty(r); var d0 := Vector2.from_angle(r.heading); ride(r, d0, 1.6); ok("reaches top speed", r.speed > 215, r.speed); ride(r, Vector2.ZERO, 3); ok("stops", r.speed < 5); done(r)
	var v := {}
	for b: String in ["", "slick", "knobby"]:
		r = mk(); empty(r); if b: r.give(b)
		v[b] = r._factor(6); r.surface = 2; r.world.solid.clear(); ride(r, Vector2.from_angle(r.heading), 1.6); v[b + "v"] = r.speed; done(r)
	ok("slicks are faster, knobbies slower on the road", v["slickv"] > v["v"] and v["knobbyv"] < v["v"], v)
	r = mk(); var T := {"grass": 7, "trail": 8, "lot": 9, "rubble": 12}
	for k: String in T: v[k] = r._factor(T[k])
	r.give("knobby")
	for k: String in T: ok("knobbies help on " + k, r._factor(T[k]) > v[k] * 1.5)
	done(r)
	# Central Park is shut to a road bike and open to knobbies or the trail bike
	r = mk(); var c: Vector2 = r.city.cp.get_center(); var g := Vector2.INF
	for i in 400: var p := c + Vector2(i * 9, i * 5); if r.city.terrain(p.x, p.y) == 7: g = p; break
	ok("park shut for road bike", r.blocked(g) == "park"); r.give("knobby"); ok("park open with knobbies", r.blocked(g) == ""); done(r); r = mk({"bike": "trail"}); ok("park open for trail bike", r.blocked(g) == ""); done(r)
	# each part does something
	r = mk(); r.give("reinforced"); for i in 5: r.hurt(18, "car")
	ok("reinforced wheels never bend", not "wheel" in r.injuries); done(r)
	r = mk(); r.give("helmet"); r.crash(Vector2.ZERO, 15); ok("helmet saves the first crash", r.hp == r.hp_max); r.crash(Vector2.ZERO, 15); ok("but not the second", r.hp < r.hp_max); done(r)
	r = mk(); empty(r); r.give("thermos"); r.hp = 50; ride(r, Vector2.ZERO, 4); ok("thermos heals", r.hp > 51); done(r)
	r = mk(); r.hurt(26, "car"); ok("losing health injures", r.injuries.size() == 1, r.injuries); r.hurt(200, "car"); ok("no health ends the shift", r.over); done(r)
	r = mk(); r.injuries.assign(["wrist"]); empty(r); var h: float = r.heading; r.speed = 200; ride(r, Vector2.from_angle(h + 1.5), 0.15); var a1 := absf(wrapf(r.heading - h, -PI, PI)); done(r); r = mk(); empty(r); r.speed = 200; ride(r, Vector2.from_angle(h + 1.5), 0.15); ok("sore wrist steers slower", absf(wrapf(r.heading - h, -PI, PI)) > a1 * 1.2); done(r)
	for b: String in ["bigbag", "hotbag", "rack", "trailer"]: r = mk(); r.give(b); ok(b + " capacity", r.capacity == I.BAG[b].cap); done(r)
	# gear moves people and never removes them
	for k: String in ["bell", "shove", "airhorn", "subway"]:
		r = mk(); empty(r); r.gear = {k: 1}; var f := Vector2.from_angle(r.heading); var x := ped(r, f * 28 + f.orthogonal() * 12); r.crowd.step(1.0 / 60); x.st = 4; r.gearsys.step(1.0 / 60); ok(k + " pushes people", x.st == 3); ok(k + " keeps them alive", r.crowd.peds.has(x)); done(r)
	for k: String in ["news", "sunday"]:
		r = mk(); empty(r); r.gear = {k: 1}; var f := Vector2.from_angle(r.heading); r.vel = f * 200; var x := ped(r, f * 130); r.gearsys.step(1.0 / 60); ok(k + " makes readers", x.st == 5); done(r)
	for k: String in ["whistle", "trafficcop"]:
		r = mk(); r.traffic.fill(); r.gear = {k: 1}; var car: RefCounted = r.traffic.cars[0]; car.pos = r.pos + Vector2(100, 0); car.v = 120; r.gearsys.step(1.0 / 60); ok(k + " stops cars", car.held > 0); done(r)
	for k: String in ["bagel", "everything"]:
		r = mk(); empty(r); r.gear = {k: 1}; var f := Vector2.from_angle(r.heading); var x := ped(r, f * 120); r.crowd.step(1.0 / 60)
		for i in 60: x.home = x.pos; r.gearsys.step(1.0 / 60)
		ok(k + " moves its target", x.st == 3 or r.gearsys.cd.bagel > 0 and x.vel != Vector2.ZERO); done(r)
	for k: String in ["coffee", "bodega_special"]:
		r = mk(); empty(r); r.gear = {k: 1}; r.vel = Vector2(200, 0); r.gearsys.step(1.0 / 60); var x: RefCounted = load("res://game/foes.gd").Foe.new(); x.kind = "rival"; x.skin = "rival"; x.e = r.edge_now.e; x.s = r.city.edges[x.e].length * 0.5; x.v = 0; r.foes._on_edge(x); r.gearsys.spills[0].p = x.pos; x.pos = r.gearsys.spills[0].p; x.off = r.city.edges[x.e].bike; r.foes._on_edge(x); r.gearsys.spills[0].p = x.pos; r.foes._ride(x, 0.001); ok(k + " wipes out rivals", x.out > 0); done(r)
	# every blocked street stops a rider without its opener and lets one through with it
	for k: String in I.BLOCK_KEY:
		r = mk(); empty(r); var at: Vector2 = r.city.nodes[r.city.edges[r.edge_now.e].b].pos
		if k == "parade": for e2: RefCounted in r.city.edges: if e2.name == "5TH AVE" and e2.pts[0].distance_to(r.pos) < 2500: at = r.city.at(e2, e2.length * 0.5)
		ok(k + " starts", r.events.start(k, at)); var q: Dictionary = r.closures[0]; var e: RefCounted = r.city.edges[q.edges[q.edges.size() / 2]]; var p: Vector2 = r.city.at(e, e.length * 0.5); ok(k + " blocks", r.blocked(p) == k, r.blocked(p)); var gear: String = I.BLOCK_KEY[k]
		r.gear = {gear: 3}; ok(k + " needs the part too", not r.opens(k)); r.parts[I.EVOLVE[gear].part] = 1; r.events.step(1.0 / 60); ok(k + " opens at level 3 with its part", r.opens(k) and r.blocked(p) == ""); r.gear = {I.EVOLVE[gear].id: 1}; ok(k + " opens when evolved", r.opens(k)); done(r)
	# blocked streets started by the game itself are always fair
	for sd in 8:
		r = mk({"seed": 40 + sd}); r.t = 800; for i in 3: r.calls.append(r.dispatch._make())
		r.calls = r.calls.filter(func(j: Dictionary) -> bool: return not j.is_empty())
		if not r.calls.is_empty(): r.accept(0)
		for i in 300: if r.closures.size() < 3: r.events._start()
		for j: Dictionary in r.jobs: for p: Vector2 in [j.at, j.to]: ok("stops stay open", r.blocked(p) == ""); r.city.route(r.pos, p); ok("a way round exists", r.city.last_len < 1e6)
		ok("never on top of the rider", r.blocked(r.pos) == ""); done(r)
	# evolving
	r = mk(); r.gear = {"bell": 5}; r.parts = {"loudspeaker": 1}; ok("ready to evolve", r.ready_to_evolve() == ["airhorn"]); r._open_offer("FAST DELIVERY"); ok("evolution offered", "airhorn" in r.offer); r.take(r.offer.find("airhorn")); ok("evolved", r.gear == {"airhorn": 1}); done(r)
	# one whole delivery, on time and late
	r = mk(); empty(r); var j: Dictionary = r.dispatch._make(); r.calls.append(j); r.accept(0); r.pos = j.at; r.dispatch.step(1.0 / 60); ok("picked up", j.stage == "drop" and j.left > 10); r.pos = j.to; r.dispatch.step(1.0 / 60); ok("delivered", r.done == 1 and r.tips > 0 and r.jobs.is_empty()); done(r)
	r = mk(); j = r.dispatch._make(); r.calls.append(j); r.accept(0); r.pos = j.at; r.dispatch.step(1.0 / 60); j.left = 0.01; r.pos += Vector2(500, 0); r.dispatch.step(1.0 / 60); ok("late is a strike", r.missed == 1 and j.late); done(r)
	r = mk(); for i in 3: r.strike_cd = 0; r.strike("X")
	ok("three strikes end it", r.over); done(r)
	# traffic obeys the lights
	r = mk(); r.traffic.fill(); var ran := 0; var seen := 0
	for i in 3600:
		r.city.clock += 1.0 / 60; r._tick += 1; var was := {}
		for car: RefCounted in r.traffic.cars: was[car] = car.turn.is_empty()
		r.pos = Vector2(-9999, -9999); r.traffic.step(1.0 / 60)
		for car: RefCounted in r.traffic.cars:
			if was.get(car, false) and not car.turn.is_empty(): seen += 1; var e: RefCounted = r.city.edges[car.e]; ran += int(r.city.light(e.b if car.d > 0 else e.a, e.group[1 if car.d > 0 else 0]) == 2)
	ok("cars drove through junctions", seen > 10, seen); ok("almost none on red", ran <= seen * 0.15, [ran, seen]); done(r)
	print("%d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
