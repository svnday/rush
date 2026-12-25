class_name WorldView extends Node2D
## Streams the baked map meshes around the camera, and answers which solid props stand near a point.

const RADIUS := {"tree0": 8, "tree1": 8, "tree2": 8, "tree3": 8, "hyd": 6, "trash": 8, "cart": 17, "halal": 24, "bench": 9, "planter": 13, "fountain": 32, "statue": 16, "rock0": 16, "rock1": 16, "rock2": 16, "dumpster": 20, "newsbox": 10, "subway": 20, "bikedock": 16, "barrel": 9, "crate": 11, "crane": 14}
const CANOPY := ["tree0", "tree1", "tree2", "tree3", "cart", "crane"]
const ROOF := ["tower", "ac", "sky", "garden", "hatch", "solar", "pool"]
var index: Dictionary
var file: FileAccess
var mat: ShaderMaterial
var live: Dictionary = {}
var solid: Dictionary = {}       # Vector2i(128 px cell) -> Array of Vector3(x, y, radius)
var hazards: Dictionary = {}     # chunk -> Array of [name, pos]
var city: City
var jobs: Dictionary = {}       # chunk -> [task id, result]
var queue: Array = []           # finished pieces waiting for the renderer, one per frame
var lock := Mutex.new()
static var atlas: Texture2D
static var spr: Dictionary = {}

static func load_atlas() -> void:
	if atlas: return
	atlas = load("res://assets/sprites.png"); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	for k: String in d: var q: Array = d[k]; spr[k] = [Rect2(q[0], q[1], q[2], q[3]), Vector2(q[4], q[5])]

func _init() -> void:
	city = City.get_city(); load_atlas(); index = JSON.parse_string(FileAccess.get_file_as_string("res://data/chunks.json")); file = FileAccess.open("res://data/chunks.bin", FileAccess.READ)
	var sh := Shader.new(); mat = ShaderMaterial.new(); mat.shader = sh
	sh.code = "shader_type canvas_item;
varying vec2 w;
uniform float walk_u;
uniform float road_u;
void vertex() { w = VERTEX; }
float h(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec4 c = texture(TEXTURE, UV); vec2 p = floor(w); vec2 q = mod(p, 1024.);
	float n = h(q), m = h(floor(q / 3.) + 7.);
	float k = 1. + (n - .5) * .045 + step(.985, m) * -.07 + step(.992, h(floor(q / 2.) + 31.)) * .08;
	if (abs(UV.x - walk_u) < .001) { if (mod(p.x, 26.) < 1. || mod(p.y, 26.) < 1.) k *= .9; }
	COLOR = vec4(c.rgb * (c.a > .9 ? k : 1.), c.a);
}"
	var pj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/palette.json")); mat.set_shader_parameter("walk_u", (pj.walk + 0.5) / 256.0); mat.set_shader_parameter("road_u", (pj.road + 0.5) / 256.0)

func update_view(c: Vector2, half: Vector2, budget := 2) -> void:
	var m := 420.0; var a := Vector2i(((c - half) - Vector2(m, m)) / 1024.0); var b := Vector2i(((c + half) + Vector2(m, m)) / 1024.0); var want: Array[Vector2i] = []
	for x in range(maxi(a.x, 0), b.x + 1):
		for y in range(maxi(a.y, 0), b.y + 1):
			var k := Vector2i(x, y)
			if not live.has(k) and index.has("%d,%d" % [x, y]): want.append(k)
	want.sort_custom(func(u: Vector2i, v: Vector2i) -> bool: return (Vector2(u) * 1024 + Vector2(512, 512)).distance_squared_to(c) < (Vector2(v) * 1024 + Vector2(512, 512)).distance_squared_to(c))
	if budget > 20:
		for k in want: _load_chunk(k)
		while not queue.is_empty(): _hand_over(queue.pop_front())
	else:
		for k in want:
			if not jobs.has(k) and jobs.size() < 6: _request(k)
		for k: Vector2i in jobs.keys():
			if WorkerThreadPool.is_task_completed(jobs[k][0]): WorkerThreadPool.wait_for_task_completion(jobs[k][0]); _finish(k); break
		if not queue.is_empty(): _hand_over(queue.pop_front())
	for k: Vector2i in live.keys():
		if k.x < a.x - 1 or k.x > b.x + 1 or k.y < a.y - 1 or k.y > b.y + 1: _drop(k)

## Reading and unpacking happens on worker threads; only handing the finished meshes to the renderer happens here.
func _load_chunk(k: Vector2i) -> void:
	if live.has(k): return
	if jobs.has(k): WorkerThreadPool.wait_for_task_completion(jobs[k][0]); _finish(k); return
	var o := {}; _unpack(k, o); jobs[k] = [-1, o]; _finish(k)
func _request(k: Vector2i) -> void:
	var o := {}; jobs[k] = [WorkerThreadPool.add_task(_unpack.bind(k, o)), o]
func _unpack(k: Vector2i, out: Dictionary) -> void:
	var r: Array = index["%d,%d" % [k.x, k.y]]; lock.lock(); file.seek(int(r[0])); var z := file.get_buffer(int(r[1])); lock.unlock()
	var b := z.decompress(int(r[2]), FileAccess.COMPRESSION_DEFLATE); var o := 0; var layers := []
	for i in 3:
		var nv := int(r[3 + i * 2]); var ni := int(r[4 + i * 2]); var parts := []
		if ni > 0:
			var v := b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; var u := b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; var t := b.slice(o, o + ni * 4).to_int32_array(); o += ni * 4
			var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = t; parts.append(arr)
		layers.append(parts)
	var pr := b.slice(o).to_int32_array(); var low := []; var high := []; var hz := []; var sol := {}
	for i in range(0, pr.size() - 2, 3):
		var n: String = city.props[pr[i]]; var p := Vector2(pr[i + 1], pr[i + 2])
		(high if n in CANOPY else low).append([n, p])
		if n.begins_with("pothole") or n.begins_with("steam") or n.begins_with("rubble"): hz.append([n, p])
		if RADIUS.has(n):
			var ck := Vector2i(p / 128.0)
			if not sol.has(ck): sol[ck] = []
			sol[ck].append(Vector3(p.x, p.y, RADIUS[n]))
	out.layers = layers; out.low = low; out.high = high; out.hz = hz; out.solid = sol
func _finish(k: Vector2i) -> void:
	var o: Dictionary = jobs[k][1]; jobs.erase(k); var root := Node2D.new(); var pal: Texture2D = load("res://data/palette.png"); live[k] = [root, o.solid.keys()]
	for ck: Vector2i in o.solid:
		if solid.has(ck): solid[ck].append_array(o.solid[ck])
		else: solid[ck] = o.solid[ck]
	hazards[k] = o.hz; add_child(root)
	for i in 3:
		for arr: Array in o.layers[i]: queue.append([root, i, arr, pal])
	queue.append([root, 3, o.low, null]); queue.append([root, 12, o.high, null])
func _hand_over(q: Array) -> void:
	if not is_instance_valid(q[0]): return
	if q[3] == null: var pl := PropLayer.new(); pl.items = q[2]; pl.z_index = q[1]; q[0].add_child(pl); return
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[2], [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var mi := MeshInstance2D.new(); mi.mesh = am; mi.texture = q[3]; mi.material = mat; mi.z_index = q[1]; q[0].add_child(mi)
func _exit_tree() -> void:
	for k: Vector2i in jobs: if jobs[k][0] >= 0: WorkerThreadPool.wait_for_task_completion(jobs[k][0])
	jobs.clear()
func _drop(k: Vector2i) -> void:
	for ck: Vector2i in live[k][1]: solid.erase(ck)
	(live[k][0] as Node).queue_free(); live.erase(k); hazards.erase(k)

func prop_hit(p: Vector2, r: float) -> Vector3:
	var c := Vector2i(p / 128.0)
	for i in range(c.x - 1, c.x + 2):
		for j in range(c.y - 1, c.y + 2):
			var l: Variant = solid.get(Vector2i(i, j))
			if l == null: continue
			for q: Vector3 in l:
				var d := r + q.z
				if absf(p.x - q.x) < d and absf(p.y - q.y) < d and p.distance_squared_to(Vector2(q.x, q.y)) < d * d: return q
	return Vector3.ZERO

class PropLayer extends Node2D:
	var items: Array = []
	func _draw() -> void:
		for q: Array in items:
			var s: Array = WorldView.spr[q[0]]; draw_texture_rect_region(WorldView.atlas, Rect2(q[1] - s[1], s[0].size), s[0])
