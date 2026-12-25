class_name Dispatch extends RefCounted
## Jobs: what dispatch offers, deadlines, pickups, drop-offs, and the shops around the rider.

const FOOD := [["PAD THAI", "NOODLE BAR"], ["HOT SOUP", "CORNER DELI"], ["PIZZA", "SLICE HOUSE"], ["DUMPLINGS", "DUMPLING HOUSE"], ["RAMEN", "RAMEN COUNTER"], ["TACOS", "TACO WINDOW"], ["CURRY", "CURRY KITCHEN"], ["PASTRAMI", "PASTRAMI KING"], ["JERK CHICKEN", "ISLAND GRILL"], ["HALAL PLATE", "HALAL SPOT"]]
const COLD := [["BAGELS", "BAGEL SHOP"], ["SUSHI", "SUSHI BAR"], ["CONTRACTS", "LAW OFFICE"], ["BLUEPRINTS", "ARCHITECT"], ["FLOWERS", "FLOWER STAND"], ["RECORDS", "RECORD STORE"], ["SAMPLES", "FASHION STUDIO"], ["X-RAYS", "CLINIC"], ["KEYS", "LOCKSMITH"], ["CAKE", "BAKERY"]]
const BIG := [["OFFICE LUNCH", "CATERING KITCHEN"], ["PARTY PLATTERS", "PARTY CATERER"], ["WEDDING CAKE", "CAKE STUDIO"]]
const HUGE := [["A SOFA", "FURNITURE STORE"], ["A CELLO", "MUSIC SHOP"], ["STAGE LIGHTS", "THEATER SUPPLY"], ["SIX TIRES", "BIKE WAREHOUSE"]]
var r: Run
var next_call := 1.5
var serial := 0
var used: Dictionary = {}
func _init(run: Run) -> void: r = run

func _door(from: Vector2, lo: float, hi: float, wide: bool) -> int:
	for tries in 60:
		var a := r.rng.randf() * TAU; var d := r.rng.randf_range(lo, hi); var p := from + Vector2(cos(a), sin(a)) * d; var l: Variant = r.city.door_grid.get(Vector2i(p / City.GRID))
		if l == null: continue
		var i: int = l[r.rng.randi() % l.size()]; var e := r.city.edges[int(r.city.doors[i][2])]; var q := r.city.door_pos(i)
		if (wide and e.w < 86) or r.events.blocked(q) != "" or r.events.near_closed(q, 200) or q.distance_to(from) < lo * 0.8: continue
		return i
	return -1
func _make() -> Dictionary:
	var k := r.progress; var size := 1; var cap := r.capacity; var x := r.rng.randf()
	if cap >= 8 and x < 0.35: size = 6
	elif cap >= 5 and x < 0.45: size = 3
	var hot := size == 1 and r.rng.randf() < 0.6; var f: Array = (HUGE if size == 6 else (BIG if size == 3 else (FOOD if hot else COLD))); var g: Array = f[r.rng.randi() % f.size()]
	var a := _door(r.pos, 350, 900 + 900 * k, size == 6)
	if a < 0: return {}
	var far := lerpf(2000, 5600, minf(1, k * 1.1 + r.done * 0.03)); var b := _door(r.city.door_pos(a), far * 0.6, far * 1.35, size == 6)
	if b < 0: return {}
	var p := r.city.door_pos(a); var q := r.city.door_pos(b); r.city.route(r.pos, p); var l1 := r.city.last_len; r.city.route(p, q); var l2 := r.city.last_len
	if l1 > 1e6 or l2 > 1e6: return {}
	var pay: float = (4.0 + l2 / 420.0) * {1: 1.0, 3: 2.4, 6: 4.2}[size] * (1.15 if hot else 1.0) * (1.4 if hot and r.bag == "hotbag" else 1.0) * (1.0 + 0.08 * r.perks.get("pay", 0)); serial += 1
	return {"id": serial, "food": g[0], "shop": g[1], "size": size, "hot": hot, "stage": "pickup", "at": p, "to": q, "from_addr": r.city.address(a), "to_addr": r.city.address(b), "left": 0.0, "total": 0.0, "pay": roundi(pay), "late": false, "ttl": 20.0, "dist": l1 + l2, "drop_len": l2, "fits": true}

func step(dt: float) -> void:
	next_call -= dt
	for c in r.calls: c.ttl -= dt; c.fits = r.load_now + int(c.size) <= r.capacity
	r.calls = r.calls.filter(func(c: Dictionary) -> bool: return c.ttl > 0)
	if next_call <= 0:
		if r.calls.size() < 3 and r.load_now < r.capacity:
			var j := _make()
			if not j.is_empty(): j.fits = r.load_now + int(j.size) <= r.capacity; r.calls.append(j); r.called.emit(); Sound.play("click", -10)
			next_call = 0.6 if r.jobs.is_empty() and r.calls.size() < 3 else r.rng.randf_range(5, 11)
		else: next_call = 2.0
	for j: Dictionary in r.jobs.duplicate():
		if j.stage == "drop":
			var was: float = j.left; j.left -= dt
			if was > 0 and j.left <= 0: j.late = true; r.strike("%s IS LATE. HALF PAY." % j.food)
			elif was > 10 and j.left <= 10: r.pop(r.pos + Vector2(0, -44), "%s: 10 SECONDS" % j.food, UI.RED)
			if r.over: return
		if r.down <= 0 and r.pos.distance_squared_to(j.at) < 44 * 44:
			if j.stage == "pickup": _pickup(j)
			else: _drop(j)
func accept(i: int) -> void:
	if i < 0 or i >= r.calls.size(): return
	var c := r.calls[i]
	if r.load_now + int(c.size) > r.capacity: Sound.play("deny"); r.pop(r.pos + Vector2(0, -40), "BAG IS FULL", UI.YEL); return
	r.calls.remove_at(i); r.jobs.append(c); Sound.play("cash", -8)
	if r.load_now >= r.capacity: r.calls.clear()
func decline(i: int) -> void:
	if i >= 0 and i < r.calls.size(): r.calls.remove_at(i); Sound.play("deny", -8)
func _pickup(j: Dictionary) -> void:
	j.stage = "drop"; j.at = j.to; var pace := 122.0 + minf(26, r.done * 1.2); var len := 0.0; var p := r.pos
	for o in r.jobs:      # the clock covers everything already on board, in the order it was taken
		if o.stage == "drop": r.city.route(p, o.at); len += minf(r.city.last_len, 40000); p = o.at
		if o == j: break
	r.city.route(r.pos, j.to); len = maxf(minf(r.city.last_len, 40000), len * 0.8); j.total = roundf(maxf(len, 700) / pace + 14 + 15 * (r.jobs.size() - 1)); j.left = j.total
	Sound.play("pickup"); r.pop(r.pos + Vector2(0, -40), "GOT THE " + str(j.food).trim_prefix("A "), UI.YEL)
func _drop(j: Dictionary) -> void:
	var fr: float = clampf(j.left / maxf(1, j.total), 0, 1); var tip := roundi(j.pay * 0.5) if j.late else roundi(j.pay * (1.0 + fr) * (1.0 + 0.05 * mini(r.combo, 10)))
	r.jobs.erase(j); r.tips += tip; r.done += 1; r.heal(10); r.helmet_ready = true; Sound.play("drop"); Sound.play("cash", -6); r.fx.append({"k": "drop", "p": j.at, "t": 1.2}); r.pop(r.pos + Vector2(0, -40), "+$%d" % tip, UI.GRN)
	if not j.late:
		r.combo += 1; r.best_combo = maxi(r.best_combo, r.combo); r.flow += 4
		if fr > 0.38: r.pop(r.pos + Vector2(0, -56), "FAST DROP!", UI.YEL); r.flow += r.flow_need * 0.35
		if fr > 0.38 and (r.done % 2 == 1 or not r.ready_to_evolve().is_empty()): r.offers_waiting.append("FAST DELIVERY")
	next_call = minf(next_call, 0.5)
## Bodegas, clinics and bike shops keep fixed addresses: every so-many-th door is one.
func find_services() -> void:
	var out := []; var c := Vector2i(r.pos / City.GRID)
	for x in range(c.x - 9, c.x + 10):
		for y in range(c.y - 9, c.y + 10):
			var l: Variant = r.city.door_grid.get(Vector2i(x, y))
			if l == null: continue
			for i: int in l:
				var h := (i * 7919) % 1000; var k := "bodega" if h < 34 else ("clinic" if h < 42 else ("shop" if h < 52 else ""))
				if k != "": var p := r.city.door_pos(i); out.append({"kind": k, "at": p, "used": used.get(p, -999.0)})
	r.services = out
