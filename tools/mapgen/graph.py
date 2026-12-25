"""Street graph: project, pick rideable streets, split at crossings, merge, and give every street a playable width."""
import math, collections, pickle, sys
import numpy as np, pyarrow.parquet as pq, shapely
from shapely import wkb
from shapely.geometry import LineString, Point, MultiPoint
from shapely.ops import linemerge, unary_union, substring
S = 5.0                       # art pixels per real metre
ROT = math.radians(29.0)      # Manhattan's avenues lean 29 degrees east of north
LON0, LAT0 = -73.98, 40.76
KX = 111320 * math.cos(math.radians(LAT0)); KY = 110950
def project(a):
    x = (a[:, 0] - LON0) * KX; y = (a[:, 1] - LAT0) * KY
    e = x * math.cos(ROT) - y * math.sin(ROT); n = x * math.sin(ROT) + y * math.cos(ROT)
    return np.column_stack([e * S, -n * S])
def geo(b): return shapely.transform(wkb.loads(b), project)
def rows(src, name): return pq.read_table(f"{src}/{name}.parquet").to_pylist()
def pname(r): return (r["names"] or {}).get("primary") or ""
CARS = {"trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
RANK = {"trunk": 5, "primary": 5, "secondary": 4, "tertiary": 3, "residential": 2, "unclassified": 1, "living_street": 1, "pedestrian": 0, "drive": 0, "greenway": 0}

DRIVES = {"West Drive", "East Drive", "Center Drive", "Terrace Drive", "102nd Street Crossing", "Lenox Avenue Approach", "72nd Street Transverse"}

def manhattan(src):
    land = [geo(r["geometry"]) for r in rows(src, "land") if pname(r) == "Manhattan Island"]
    land = max(land, key=lambda g: g.area)
    return max(land.geoms, key=lambda g: g.area) if land.geom_type == "MultiPolygon" else land

def build(src):
    land = manhattan(src); segs = rows(src, "segment")
    parks = {pname(r): geo(r["geometry"]) for r in rows(src, "land_use") if r["class"] == "park" and pname(r) in ("Central Park",)}
    cp = parks["Central Park"].buffer(0)
    y125 = [geo(r["geometry"]).centroid.y for r in segs if pname(r) in ("East 125th Street",)]
    top = np.median(y125) - 330
    bx = land.bounds; land = land.intersection(shapely.box(bx[0] - 9, top, bx[2] + 9, bx[3] + 9)).buffer(0)
    if land.geom_type == "MultiPolygon": land = max(land.geoms, key=lambda g: g.area)
    big = land.buffer(60); items = []
    for r in segs:
        if r["subtype"] != "road": continue
        c, nm = r["class"], pname(r)
        lift = sum((q["between"][1] - q["between"][0]) if q["between"] else 1 for q in (r["level_rules"] or []) if (q["value"] or 0) != 0)
        if lift > .45 and c != "cycleway" and nm not in DRIVES: continue
        if r["subclass"] in ("link", "parking_aisle", "driveway", "alley", "sidewalk", "crosswalk"): continue
        if ("Transverse" in nm and "72nd" not in nm) or "Tunnel" in nm or "Bridge" in nm or "Expressway" in nm or "F.D.R" in nm or "FDR" in nm: continue
        kind = None
        g = None
        if c in CARS: kind = c
        elif c == "pedestrian" and nm.startswith("Broadway"): kind = "pedestrian"
        elif c == "cycleway" and ("Greenway" in nm or "Bikeway" in nm or "Esplanade" in nm): kind = "greenway"
        elif c in ("service", "cycleway", "track") and ("Drive" in nm or "Loop" in nm): kind = "drive?"
        if nm in DRIVES: kind = kind or "drive?"
        if not kind: continue
        g = geo(r["geometry"])
        if not big.intersects(g): continue
        if cp.buffer(-40).contains(g.centroid):
            if nm in DRIVES and r["subclass"] != "sidewalk" and c in ("pedestrian", "service", "unclassified", "residential"): kind = "drive"
            else: continue
        elif kind == "drive?": continue
        if "Drive" in nm and kind in ("unclassified",) and cp.contains(g): kind = "drive"
        ow = 0
        for a in r["access_restrictions"] or []:
            w = a["when"] or {}
            if a["access_type"] == "denied" and w.get("heading") and not w.get("mode"): ow = 1 if w["heading"] == "backward" else -1
        surf = {q["value"] for q in (r["road_surface"] or [])}
        items.append(dict(g=g, kind=kind, name=nm, ow=ow, cobble=bool(surf & {"paving_stones"}) and c != "pedestrian", con=r["connectors"]))
    # split at shared connectors
    use = collections.Counter(q["connector_id"] for it in items for q in it["con"])
    pos = {}; E = []
    for it in items:
        L = it["g"].length; g = it["g"]
        if L < 1: continue
        at = sorted((q["at"], q["connector_id"]) for q in it["con"])
        cut = [q for q in at if use[q[1]] > 1 or q[0] in (0.0, 1.0)]
        if not cut or cut[0][0] > 0: cut.insert(0, (0.0, f"s{id(it)}"))
        if cut[-1][0] < 1: cut.append((1.0, f"e{id(it)}"))
        for (a, i), (b, j) in zip(cut, cut[1:]):
            if b - a < 1e-6: continue
            s = substring(g, a, b, normalized=True)
            if s.geom_type != "LineString" or s.length < .5: continue
            pos[i] = s.coords[0]; pos[j] = s.coords[-1]; p = list(s.coords)
            if it["ow"] == -1: i, j, p = j, i, p[::-1]
            E.append(dict(a=i, b=j, p=p, kind=it["kind"], name=it["name"], ow=1 if it["ow"] and it["kind"] not in ("drive", "greenway") else 0, cob=it["cobble"]))
    st = {}; dr = collections.Counter()
    for e in E:
        for v, p in ((e["a"], e["p"][0]), (e["b"], e["p"][-1])):
            if e["kind"] == "drive": dr[v] += 1; pos[v] = p
            else: st[v] = p
    ids = list(st); tree = shapely.STRtree([Point(st[i]) for i in ids]); dk = list(dr)
    for v in dk:
        if v in st: continue
        if dr[v] > 1: continue
        k = tree.nearest(Point(pos[v])); d = Point(pos[v]).distance(Point(st[ids[k]]))
        o = min((w for w in dk if w != v), key=lambda w: math.dist(pos[v], pos[w])); do = math.dist(pos[v], pos[o])
        if do < 90: E.append(dict(a=v, b=o, p=[pos[v], pos[o]], kind="drive", name="Park Drive", ow=0, cob=False))
        elif d < 420: E.append(dict(a=v, b=ids[k], p=[pos[v], st[ids[k]]], kind="drive", name="Park Drive", ow=0, cob=False))
    return land, cp, E, pos, top

def merge2(E):
    """Join street pieces that meet at a node nothing else touches."""
    while True:
        at = collections.defaultdict(list)
        for k, e in enumerate(E): at[e["a"]].append(k); at[e["b"]].append(k)
        dead = set(); n = 0
        for v, ks in at.items():
            if len(ks) != 2 or ks[0] == ks[1] or ks[0] in dead or ks[1] in dead: continue
            e, f = E[ks[0]], E[ks[1]]
            if e["ow"] != f["ow"] or (RANK[e["kind"]] > 0) != (RANK[f["kind"]] > 0) or (RANK[e["kind"]] == 0 and e["kind"] != f["kind"]): continue
            if e["ow"]:
                if e["b"] != v: e, f = f, e
                if e["b"] != v or f["a"] != v: continue
                p, q = e["p"], f["p"]; a, b = e["a"], f["b"]
            else:
                p = e["p"] if e["b"] == v else e["p"][::-1]; a = e["a"] if e["b"] == v else e["b"]
                q = f["p"] if f["a"] == v else f["p"][::-1]; b = f["b"] if f["a"] == v else f["a"]
            if a == b: continue
            lead = e if LineString(e["p"]).length > LineString(f["p"]).length else f
            E.append(dict(a=a, b=b, p=list(p) + list(q)[1:], kind=lead["kind"] if RANK[e["kind"]] == RANK[f["kind"]] else max(e, f, key=lambda z: RANK[z["kind"]])["kind"], name=lead["name"] or e["name"] or f["name"], ow=e["ow"], cob=e["cob"] and f["cob"]))
            dead |= set(ks); n += 1
        E = [e for k, e in enumerate(E) if k not in dead]
        if not n: return E

def trim(E, land):
    """Drop stubs, loops and pieces off the island."""
    ok = land.buffer(30)
    E = [e for e in E if ok.contains(Point(LineString(e["p"]).interpolate(.5, normalized=True)))]
    for _ in range(4):
        E = merge2(E); deg = collections.Counter()
        for e in E: deg[e["a"]] += 1; deg[e["b"]] += 1
        n = len(E)
        E = [e for e in E if e["a"] != e["b"] and not (min(deg[e["a"]], deg[e["b"]]) == 1 and LineString(e["p"]).length < (260 if RANK[e["kind"]] < 3 else 130))]
        if len(E) == n: break
    # keep the largest connected piece
    par = {}
    def f(x):
        par.setdefault(x, x)
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for e in E: par[f(e["a"])] = f(e["b"])
    c = collections.Counter(f(e["a"]) for e in E); r = c.most_common(1)[0][0]
    return [e for e in E if f(e["a"]) == r]

if __name__ == "__main__":
    src = sys.argv[1]; land, cp, E, pos, top = build(src); n0 = len(E); E = trim(E, land)
    print("edges", n0, "->", len(E), "land", [round(v) for v in land.bounds]); print(collections.Counter((e["kind"], e["ow"]) for e in E))
    L = [LineString(e["p"]).length for e in E]; print("len pct", np.percentile(L, [5, 25, 50, 75, 95]).round())
    pickle.dump((land, cp, E, pos, top), open("/tmp/rush/work/g1.pkl", "wb"))
    from PIL import Image, ImageDraw
    x0, y0, x1, y1 = land.bounds; k = 1 / 14; im = Image.new("RGB", (int((x1 - x0) * k) + 40, int((y1 - y0) * k) + 40), (30, 50, 80)); d = ImageDraw.Draw(im); T = lambda p: [((a - x0) * k + 20, (b - y0) * k + 20) for a, b in p]
    d.polygon(T(land.exterior.coords), fill=(60, 56, 72)); d.polygon(T(cp.exterior.coords if cp.geom_type == "Polygon" else cp.geoms[0].exterior.coords), fill=(50, 90, 60))
    C = dict(trunk="red", primary="orange", secondary="yellow", tertiary="white", residential=(170, 170, 190), unclassified="cyan", living_street="cyan", pedestrian="magenta", greenway="lime", drive=(120, 255, 120))
    for e in E: d.line(T(e["p"]), fill=C[e["kind"]], width=2 if e["ow"] else 3)
    im.save("/tmp/rush/work/g1.png"); print(im.size)
