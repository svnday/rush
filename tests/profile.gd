extends SceneTree
## Which part of the game causes the longest pause? Times each part of a robot shift. -- --seed=4 --len=240
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var r: Node2D = load("res://game/run.gd").new(); r.setup({"seed": 4, "length": 1200.0, "hood": "Midtown"}); root.add_child(r); r.set_physics_process(false); var bot: RefCounted = load("res://tests/bot.gd").new(r); var sum := {}; var top := {}; var dt := 1.0 / 60; var n := 0
	var time := func(k: String, f: Callable) -> void:
		var u := Time.get_ticks_usec(); f.call(); u = Time.get_ticks_usec() - u; sum[k] = sum.get(k, 0) + u; top[k] = maxi(top.get(k, 0), u)
	while n < 14400 and not r.over:
		n += 1; bot.think(dt); r.t += dt; r.city.clock += dt; r._tick += 1; r.hp = 100; r.injuries.clear(); r.missed = 0; r.inv = maxf(0, r.inv - dt); r.pops.clear(); r.fx.clear(); r.offers_waiting.clear(); r.offer.clear()
		time.call("edge", func() -> void: r.edge_now = r.city.nearest_edge(r.pos)); time.call("ride", func() -> void: r._ride(dt)); r.cam.position = r.pos
		time.call("world", func() -> void: r.world.update_view(r.pos, r.half)); time.call("traffic", func() -> void: r.traffic.step(dt)); time.call("crowd", func() -> void: r.crowd.step(dt)); time.call("foes", func() -> void: r.foes.step(dt)); time.call("gear", func() -> void: r.gearsys.step(dt)); time.call("events", func() -> void: r.events.step(dt)); time.call("dispatch", func() -> void: r.dispatch.step(dt)); time.call("services", func() -> void: r._services(dt))
		OS.delay_usec(300)
	for k: String in sum: print("%-9s mean %.2f ms  worst %.1f ms" % [k, sum[k] / 1000.0 / n, top[k] / 1000.0])
	quit()
