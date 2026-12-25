class_name City extends RefCounted
## The map: collision rasters, street graph, addresses, lights and routing. One shared instance.

const CELL := 8
const CH := 1024
const GRID := 512
enum T {WATER, SOLID, ROAD, BIKE, WALK, PLAZA, PATH, GRASS, TRAIL, LOT, STAIRS, COBBLE, RUBBLE, DRIVE, MEDIAN}
enum K {TRUNK, PRIMARY, SECONDARY, TERTIARY, RESIDENTIAL, UNCLASSIFIED, LIVING, PEDESTRIAN, DRIVE, GREENWAY}
const GO := 9.0
const YELLOW := 1.2
const HALF := 11.8
const WALK := 3.6      # people step off the kerb only in the first seconds of their light

class Edge:
	var i: int; var name: String; var kind: int; var pts: PackedVector2Array; var cum: PackedFloat32Array; var length: float
	var w: float; var walk: float; var a: int; var b: int; var x0: float; var x1: float; var cw0: float; var cw1: float
	var lanes: Array; var inner: bool; var oneway: bool; var bike: float; var has_bike: bool; var group := [0, 0]
class Leg:
	var e: int; var end: int; var ang: float; var group: int; var cars: bool
class Junction:
	var pos: Vector2; var legs: Array[Leg]; var signal_on: bool; var phase: float

static var _one: City
var size: Vector2
var tw: int
var th: int
var ter: PackedByteArray
var sdf: PackedByteArray
var edges: Array[Edge] = []
var nodes: Array[Junction] = []
var doors: Array = []
var hoods: Array = []
var parks: Array = []
var lots: Array = []
var props: Array = []
var credit := ""
var cp: Rect2
var minimap: Texture2D
var grid: Dictionary = {}
var by_name: Dictionary = {}
var door_grid: Dictionary = {}
var astar: Router
var dir := Vector2.RIGHT     # set by at()
var clock := 0.0             # traffic light time

class Router extends AStar2D:
	var cost: Dictionary = {}
	var closed: Dictionary = {}       # edge pairs shut by an event
	var shut: Dictionary = {}         # junctions shut by a parade
	func _compute_cost(u: int, v: int) -> float:
		var k := u * 65536 + v
		return cost.get(k, 1e9) + (1e7 if closed.has(k) or shut.has(v) or shut.has(u) else 0.0)
	func _estimate_cost(u: int, v: int) -> float: return get_point_position(u).distance_to(get_point_position(v)) * 0.98

static func get_city() -> City:
	if _one == null: _one = City.new(); _one._load()
	return _one

func _raw(n: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://data/%s.bin" % n).decompress(tw * th, FileAccess.COMPRESSION_DEFLATE)

func _load() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	size = Vector2(d.size[0], d.size[1]); tw = int(d.grid[0]); th = int(d.grid[1]); ter = _raw("terrain"); sdf = _raw("sdf")
	hoods = d.hoods; parks = d.parks; lots = d.lots; props = d.props; credit = d.credit; doors = d.doors
	cp = Rect2(d.cp[0], d.cp[1], d.cp[2] - d.cp[0], d.cp[3] - d.cp[1])
	if ResourceLoader.exists("res://data/minimap.png"): minimap = load("res://data/minimap.png")
	for q: Dictionary in d.edges:
		var e := Edge.new(); e.i = edges.size(); e.name = short(q.n); e.kind = int(q.k); var l := 0.0
		for k in range(0, (q.p as Array).size(), 2):
			var p := Vector2(q.p[k], q.p[k + 1])
			if e.pts.size() > 0: l += p.distance_to(e.pts[-1])
			e.pts.append(p); e.cum.append(l)
		e.length = maxf(l, 0.1); e.w = q.w; e.walk = q.s; e.a = int(q.a); e.b = int(q.b); e.x0 = q.x[0]; e.x1 = q.x[1]; e.cw0 = q.c[0]; e.cw1 = q.c[1]
		e.inner = q.i == 1; e.oneway = q.o == 1; e.has_bike = not (q.y as Array).is_empty(); e.bike = q.y[0] if e.has_bike else 0.0
		for o: Array in q.l: e.lanes.append(Vector2(o[0], o[1]))
		# leave a rider's width of room beside the cars on narrow streets
		if e.lanes.size() == 1 and e.w < 70: e.lanes[0].x = e.w * 0.5 - 20
		elif e.lanes.size() == 2 and not e.oneway and e.w < 110: for z in 2: e.lanes[z].x = 20.0 * signf(e.lanes[z].x)
		if not by_name.has(e.name): by_name[e.name] = PackedInt32Array()
		by_name[e.name].append(e.i); edges.append(e); var s := 0.0; var seen := {}
		while s <= e.length + 199.0:
			var p := at(e, minf(s, e.length)); var key := Vector2i(int(p.x) / GRID, int(p.y) / GRID)
			if not seen.has(key):
				seen[key] = true
				if not grid.has(key): grid[key] = PackedInt32Array()
				grid[key].append(e.i)
			s += 200.0
	astar = Router.new(); astar.reserve_space(d.nodes.size())
	for q: Array in d.nodes:
		var j := Junction.new(); j.pos = Vector2(q[0], q[1]); var n := nodes.size(); astar.add_point(n, j.pos); var cars := 0
		for l: Array in q[2]:
			var g := Leg.new(); g.e = int(l[0]); g.end = int(l[1]); var e := edges[g.e]; var o := at(e, minf(70.0, e.length * 0.5) if g.end == 0 else maxf(e.length - 70.0, e.length * 0.5)) - at(e, 0.0 if g.end == 0 else e.length)
			g.ang = o.angle(); g.cars = not e.lanes.is_empty(); cars += int(g.cars); j.legs.append(g)
		j.legs.sort_custom(func(u: Leg, v: Leg) -> bool: return u.ang < v.ang); j.signal_on = cars >= 3
		var base := 0.0; var bw := 0.0
		for g in j.legs:
			if g.cars and edges[g.e].w > bw: bw = edges[g.e].w; base = g.ang
		for g in j.legs:
			var df := absf(wrapf((g.ang - base) * 2.0, -PI, PI)) * 0.5; g.group = 0 if df < PI / 4 else 1; edges[g.e].group[g.end] = g.group
		j.phase = fposmod(j.pos.y / 190.0 + j.pos.x / 330.0, HALF * 2); nodes.append(j)
	for e in edges:
		if e.inner or e.a == e.b: continue
		var k := e.a * 65536 + e.b
		if e.length < astar.cost.get(k, 1e9): astar.cost[k] = e.length; astar.cost[e.b * 65536 + e.a] = e.length
		if not astar.are_points_connected(e.a, e.b): astar.connect_points(e.a, e.b)
	for i in doors.size():
		var key := Vector2i(int(doors[i][0]) / GRID, int(doors[i][1]) / GRID)
		if not door_grid.has(key): door_grid[key] = PackedInt32Array()
		door_grid[key].append(i)

static var _rx: RegEx
static func short(s: String) -> String:
	s = s.to_upper()
	for q: Array in [["AVENUE OF THE AMERICAS", "6TH AVE"], ["AVENUE", "AVE"], ["STREET", "ST"], ["BOULEVARD", "BLVD"], ["WEST ", "W "], ["EAST ", "E "], ["PLACE", "PL"], ["SQUARE", "SQ"], ["PARKWAY", "PKWY"], ["FREDERICK DOUGLASS", "FRED DOUGLASS"], ["ADAM CLAYTON POWELL JR.", "A C POWELL"], ["DOCTOR ", "DR "], ["MARTIN LUTHER KING JR.", "M L KING"]]: s = s.replace(q[0], q[1])
	return s

func terrain(x: float, y: float) -> int:
	var i := int(x) >> 3; var j := int(y) >> 3
	return ter[j * tw + i] if i >= 0 and j >= 0 and i < tw and j < th else 0
## Distance to the nearest wall or water, up to 255.
func clearance(x: float, y: float) -> float:
	var u := x / CELL - 0.5; var v := y / CELL - 0.5; var i := int(floorf(u)); var j := int(floorf(v))
	if i < 0 or j < 0 or i >= tw - 1 or j >= th - 1: return 0.0
	var fx := u - i; var fy := v - j; var k := j * tw + i
	return maxf(0.0, lerpf(lerpf(sdf[k], sdf[k + 1], fx), lerpf(sdf[k + tw], sdf[k + tw + 1], fx), fy) - 4.0)
func push_dir(x: float, y: float) -> Vector2:
	var g := Vector2(clearance(x + 6, y) - clearance(x - 6, y), clearance(x, y + 6) - clearance(x, y - 6))
	return g.normalized()

## The point at distance s along a street; also sets `dir`.
func at(e: Edge, s: float, off := 0.0) -> Vector2:
	var k := 1; var n := e.pts.size()
	while k < n - 1 and e.cum[k] < s: k += 1
	var a := e.pts[k - 1]; var b := e.pts[k]; var l := e.cum[k] - e.cum[k - 1]; dir = (b - a) / l if l > 0.01 else Vector2.RIGHT
	return a + dir * (s - e.cum[k - 1]) + Vector2(-dir.y, dir.x) * off
## Closest street to a point: {e: index, s: along, off: sideways, d: distance}, or {} if none is near.
func nearest_edge(p: Vector2, reach := 1, cars_only := false) -> Dictionary:
	var cx := int(p.x) / GRID; var cy := int(p.y) / GRID; var best := 1e9; var r := {}
	for i in range(cx - reach, cx + reach + 1):
		for j in range(cy - reach, cy + reach + 1):
			var c: Variant = grid.get(Vector2i(i, j))
			if c == null: continue
			for q: int in c:
				var e := edges[q]
				if e.inner or (cars_only and e.lanes.is_empty()): continue
				for k in range(1, e.pts.size()):
					var a := e.pts[k - 1]; var ab := e.pts[k] - a; var l2 := ab.length_squared()
					if l2 < 0.01: continue
					var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0); var o := p - a - ab * t; var dd := o.length_squared()
					if dd < best: best = dd; r = {"e": q, "s": e.cum[k - 1] + sqrt(l2) * t, "off": signf(ab.cross(o)) * sqrt(dd), "d": sqrt(dd)}
	return r
func edges_in(q: Rect2) -> Array:
	var out := {}
	for x in range(int(q.position.x) / GRID, int(q.end.x) / GRID + 1):
		for y in range(int(q.position.y) / GRID, int(q.end.y) / GRID + 1):
			for i: int in grid.get(Vector2i(x, y), []): out[i] = true
	return out.keys()
func edge_name(i: int) -> String: return edges[i].name
func street_name(p: Vector2) -> String:
	var r := nearest_edge(p)
	if cp.has_point(p) and (r.is_empty() or r.d > 60): return "CENTRAL PARK"
	return "" if r.is_empty() or r.d > edges[r.e].w * 0.5 + 60 else edges[r.e].name
func door_pos(i: int) -> Vector2: return Vector2(doors[i][0], doors[i][1])
func address(i: int) -> String: return "%s %s" % [doors[i][3], edges[int(doors[i][2])].name]
func hood(p: Vector2) -> String:
	var best := 1e18; var n := ""
	for h: Array in hoods:
		if h[0] == "Central Park": continue
		var d := p.distance_squared_to(Vector2(h[1], h[2]))
		if d < best: best = d; n = h[0]
	return "Central Park" if cp.has_point(p) else n
func hood_pos(n: String) -> Vector2:
	for h: Array in hoods:
		if h[0] == n: return Vector2(h[1], h[2])
	return Vector2(hoods[9][1], hoods[9][2])

func set_closed(list: Dictionary, junctions := {}) -> void:
	astar.closed.clear(); astar.shut = junctions
	for i: int in list: var e := edges[i]; astar.closed[e.a * 65536 + e.b] = 1; astar.closed[e.b * 65536 + e.a] = 1
## Street route between two points, avoiding closed streets. `last_len` holds its length, 1e7 or more if only a closed way exists.
var last_len := 0.0
var last_nodes: PackedInt64Array
func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var ea := nearest_edge(a, 2); var eb := nearest_edge(b, 2); last_len = 1e9; last_nodes = []
	if ea.is_empty() or eb.is_empty(): return PackedVector2Array([a, b])
	if ea.e == eb.e: last_len = a.distance_to(b); return PackedVector2Array([a, b])
	var A := edges[ea.e]; var B := edges[eb.e]
	for u: Array in [[A.a, ea.s], [A.b, A.length - ea.s]]:
		for v: Array in [[B.a, eb.s], [B.b, B.length - eb.s]]:
			var ids := astar.get_id_path(u[0], v[0])
			if ids.is_empty() and u[0] != v[0]: continue
			var l: float = u[1] + v[1]
			for k in range(1, ids.size()): l += astar._compute_cost(ids[k - 1], ids[k])
			if l < last_len: last_len = l; last_nodes = ids
	var out := PackedVector2Array([a])
	for n in last_nodes: out.append(nodes[n].pos)
	out.append(b); return out

## Traffic light for a street group at a junction: 0 go, 1 yellow, 2 red.
func light(n: int, group: int) -> int:
	var j := nodes[n]
	if not j.signal_on: return 0
	var t := fposmod(clock + j.phase, HALF * 2); var g := 0 if t < HALF else 1; t = fmod(t, HALF)
	if g != group: return 2
	return 0 if t < GO else (1 if t < GO + YELLOW else 2)
## People may start crossing a street of this group: its cars are stopped and the other light has just turned green.
func can_walk(n: int, group: int) -> bool:
	var j := nodes[n]
	if not j.signal_on: return true
	var t := fposmod(clock + j.phase, HALF * 2); var g := 0 if t < HALF else 1
	return g != group and fmod(t, HALF) < WALK
