"""Turn the street graph into the game's city: data/city.json, data/chunks.bin, data/terrain.png, data/sdf.png, data/minimap.png.
Usage: python3 city.py OVERTURE_DIR DATA_DIR"""
import collections, json, math, pickle, random, struct, sys, time, zlib
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon, MultiPolygon, box
from shapely.ops import polygonize, unary_union
from shapely.affinity import affine_transform
from PIL import Image, ImageDraw
from graph import *
T = dict(water=0, solid=1, road=2, bike=3, walk=4, plaza=5, path=6, grass=7, trail=8, lot=9, stairs=10, cobble=11, rubble=12, drive=13, median=14)
CELL, CH = 8, 1024
t0 = time.time()
def log(*a): print(f"[{time.time() - t0:5.1f}s]", *a, flush=True)
def polys(g):
    if g is None or g.is_empty: return []
    if g.geom_type == "Polygon": return [g]
    return [p for q in getattr(g, "geoms", []) for p in polys(q)]
def seedof(*a): return random.Random(zlib.crc32(repr(a).encode()))
def ang(p, q): return math.atan2(q[1] - p[1], q[0] - p[0])
def adiff(a, b): return abs((a - b + math.pi) % (2 * math.pi) - math.pi)

# ---------------------------------------------------------------- street widths
Y14 = 14800    # south of about 14th St the lanes narrow
def widths(E):
    one = [k for k, e in enumerate(E) if e["ow"] and RANK[e["kind"]] >= 3]
    tree = shapely.STRtree([E[k]["g"] for k in one])
    for k, e in enumerate(E):
        kd, ow = e["kind"], e["ow"]; my = e["g"].interpolate(.5, normalized=True).y; r = RANK[kd]
        w, nf, nb, bf, bb, walk, lw = 88, 1, 0, 0, 0, 24, 46
        if kd == "pedestrian": w, nf, walk = 104, 0, 26
        elif kd == "greenway": w, nf, walk = 40, 0, 0
        elif kd == "drive": w, nf, walk = 76, 0, 0
        elif r >= 3 and ow:
            gaps = []
            for f in (.25, .5, .75):
                m = e["g"].interpolate(f, normalized=True); m2 = e["g"].interpolate(min(1, f + .02), normalized=True); d = ang((m.x, m.y), (m2.x, m2.y))
                best = 999
                for j in tree.query(m.buffer(150)):
                    o = E[one[j]]
                    if o is e or o["name"] != e["name"]: continue
                    s = o["g"].project(m); q = o["g"].interpolate(s); q2 = o["g"].interpolate(min(o["g"].length, s + 8)); q1 = o["g"].interpolate(max(0, s - 8))
                    if adiff(ang((q1.x, q1.y), (q2.x, q2.y)), d) > 2.5: best = min(best, m.distance(q))
                gaps.append(best)
            gap = sorted(gaps)[1]
            if gap < 140: w, nf, walk = (92, 2, 28) if gap > 84 else (max(50, min(60, gap + 6)), 1, 28); e["twin"] = 1
            else: w, nf, bf, walk = 132, 2, 1, 32
        elif r >= 4: w, nf, nb, walk = (176, 2, 2, 30) if r == 5 or my < Y14 else (100, 1, 1, 26)
        elif r == 3: w, nf, nb, walk = 100, 1, 1, 26
        elif not ow: w, nf, nb, walk = 96, 1, 1, 22
        elif r == 1 or my > Y14: w, nf, walk = 60, 1, 18
        else: bf = 1
        e.update(w=w, nf=nf, nb=nb, bf=bf, bb=bb, walk=walk)

def lanes(e):
    """Lane centre offsets, positive = to the right of the street's drawing direction: [(offset, direction)], bike lane (offset, width)"""
    w, nf, nb = e["w"], e["nf"], e["nb"]; out = []; bike = None
    if e["bf"]: bike = (-w / 2 + 19.5, 35); lo = -w / 2 + 39
    else: lo = -w / 2 if not nb else 0
    if nf: s = (w / 2 - lo) / nf; out += [(lo + s * (k + .5), 1) for k in range(nf)]
    if nb: s = (w / 2) / nb; out += [(-s * (k + .5), -1) for k in range(nb)]
    return out, bike

# ---------------------------------------------------------------- junctions
def junctions(E):
    car = [e for e in E if e["nf"]]; at = collections.defaultdict(list); P = {}
    for e in E:
        P[e["a"]] = e["p"][0]; P[e["b"]] = e["p"][-1]
    for k, e in enumerate(E):
        if e["nf"]: at[e["a"]].append(k); at[e["b"]].append(k)
    group = {v: v for v in P}; members = {v: [v] for v in P}
    def ext(vs):
        a = np.array([P[v] for v in vs]); return max(np.ptp(a[:, 0]), np.ptp(a[:, 1]))
    for k in sorted((k for k, e in enumerate(E) if e["nf"] and e["g"].length < 150), key=lambda k: E[k]["g"].length):
        e = E[k]; a, b = group[e["a"]], group[e["b"]]
        if len(at[e["a"]]) < 3 or len(at[e["b"]]) < 3: 
            if e["g"].length > 60: continue
        if a == b: continue
        lim = 100 if e["g"].length < 70 else 150
        if ext(members[a] + members[b]) > max(lim, 150): continue
        members[a] += members.pop(b)
        for v in members[a]: group[v] = a
    J = []; jid = {}
    for v, m in members.items():
        c = np.mean([P[q] for q in m], axis=0); jid[v] = len(J); J.append(dict(x=float(c[0]), y=float(c[1]), legs=[]))
    inner = set()
    for k, e in enumerate(E):
        a, b = jid[group[e["a"]]], jid[group[e["b"]]]; e["ja"], e["jb"] = a, b
        if a == b and e["g"].length < 300: inner.add(k); e["inner"] = 1
        else: J[a]["legs"].append((k, 0)); J[b]["legs"].append((k, 1))
    return J, inner

def leg_exits(E, J):
    """How far along each street the crossing streets' roadway reaches, so crosswalks and stop lines sit clear of it."""
    for e in E: e["x0"] = e["x1"] = 0.0
    for j in J:
        L = []
        for k, end in j["legs"]:
            e = E[k]
            if not e["nf"]: continue
            g = e["g"] if not end else shapely.reverse(e["g"]); q = g.interpolate(min(60, g.length)); L.append((k, end, g, ang(g.coords[0], (q.x, q.y))))
        for k, end, g, a in L:
            far = 0.0; e = E[k]
            for k2, end2, g2, a2 in L:
                if k2 == k or adiff(a, a2) < .5: continue
                if adiff(a, a2) > 2.75: continue
                part = shapely.ops.substring(g2, 0, min(320, g2.length)); o = part.buffer(E[k2]["w"] / 2 + 1, cap_style="square")
                h = shapely.ops.substring(g, 0, min(260, g.length))
                for f in np.arange(0, h.length, 6):
                    if o.contains(h.interpolate(f)): far = max(far, f + 6)
            far = min(far, g.length * .42)
            if end: e["x1"] = far
            else: e["x0"] = far

# ---------------------------------------------------------------- meshes
PAL = []; PIX = {}
def col(c):
    c = tuple(int(max(0, min(255, v))) for v in c)
    if len(c) == 3: c += (255,)
    if c not in PIX:
        if len(PAL) >= 256:
            return min(PIX.values(), key=lambda i: sum(abs(a - b) for a, b in zip(PAL[i], c)) + 900 * (PAL[i][3] != c[3]))
        PIX[c] = len(PAL); PAL.append(c)
    return PIX[c]
def mul(c, f): return tuple(v * f for v in c)
def q8(c): return tuple(round(v / 9) * 9 for v in c)
def tris(p):
    try: return shapely.constrained_delaunay_triangles(p).geoms
    except shapely.errors.GEOSException: pass
    out = []
    for q in polys(p.buffer(-.2).buffer(.2, join_style="mitre")):
        try: out += list(shapely.constrained_delaunay_triangles(q).geoms)
        except shapely.errors.GEOSException: out += list(shapely.constrained_delaunay_triangles(q.convex_hull).geoms)
    return out
class Mesh:
    def __init__(s): s.v = []; s.c = []; s.i = []; s.n = 0
    def quad(s, a, b, c, d, k): s.v += [a, b, c, d]; s.c += [k] * 4; n = s.n; s.i += [n, n + 1, n + 2, n, n + 2, n + 3]; s.n += 4
    def poly(s, g, k):
        for p in polys(g):
            if p.area < 1: continue
            if not p.interiors and len(p.exterior.coords) <= 5:
                c = list(p.exterior.coords)[:-1]
                if len(c) == 3: n = s.n; s.v += c; s.c += [k] * 3; s.i += [n, n + 1, n + 2]; s.n += 3; continue
                if p.convex_hull.area < p.area * 1.0001: s.quad(*c, k); continue
            idx = {}
            for t in tris(p):
                for v in t.exterior.coords[:3]:
                    if v not in idx: idx[v] = s.n; s.v.append(v); s.c.append(k); s.n += 1
                    s.i.append(idx[v])
    def strip(s, pts, off, w, k):
        """A band of width w running along a polyline at a sideways offset."""
        L = shift(pts, off - w / 2); R = shift(pts, off + w / 2)
        for a, b, c, d in zip(L, L[1:], R[1:], R): s.quad(a, b, c, d, k)
def shift(p, off):
    p = [tuple(map(float, q)) for q in p]; out = []
    for i, q in enumerate(p):
        a = p[max(0, i - 1)]; b = p[min(len(p) - 1, i + 1)]
        d1 = (q[0] - a[0], q[1] - a[1]) if i else (b[0] - q[0], b[1] - q[1]); d2 = (b[0] - q[0], b[1] - q[1]) if i < len(p) - 1 else d1
        l1 = math.hypot(*d1) or 1; l2 = math.hypot(*d2) or 1; n1 = (-d1[1] / l1, d1[0] / l1); n2 = (-d2[1] / l2, d2[0] / l2)
        m = (n1[0] + n2[0], n1[1] + n2[1]); f = 2 / max(.7, m[0] ** 2 + m[1] ** 2); out.append((q[0] + m[0] * f * off, q[1] + m[1] * f * off))
    return out
def part(g, a, b):
    """Points of the line between two distances."""
    s = shapely.ops.substring(g, max(0, a), max(a + .5, min(b, g.length))); return list(s.coords)

def link_greenways(E):
    """Join the riverside paths to the streets that end beside them."""
    ends = collections.Counter(v for e in E if RANK[e["kind"]] > 0 for v in (e["a"], e["b"])); P = {}
    for e in E: P[e["a"]] = e["p"][0]; P[e["b"]] = e["p"][-1]
    nid = max(P) + 1 if all(isinstance(v, int) for v in P) else 10 ** 9; new = []
    for e in [e for e in E if e["kind"] == "greenway"]:
        cuts = []
        for v, n in ends.items():
            d = e["g"].distance(Point(P[v])); s = e["g"].project(Point(P[v]))
            if n >= 3 and 25 < d < 330 and 60 < s < e["g"].length - 60: cuts.append((d, s, v))
        keep = []
        for d, s, v in sorted(cuts):
            if all(abs(s - q[0]) > 330 for q in keep): keep.append((s, v))
        if not keep: new.append(e); continue
        at, last = 0.0, e["a"]
        for s, v in sorted(keep) + [(e["g"].length, None)]:
            g = shapely.ops.substring(e["g"], at, s); end = e["b"] if v is None else nid; new.append({**e, "a": last, "b": end, "g": g, "p": list(g.coords)}); at, last = s, end
            if v is not None:
                g2 = LineString([P[v], g.coords[-1]]); new.append({**e, "a": v, "b": nid, "g": g2, "p": list(g2.coords)}); nid += 1
    E[:] = [e for e in E if e["kind"] != "greenway"] + new

def main(src, dst):
    land, cp, E, pos, top = pickle.load(open("/tmp/rush/work/g1.pkl", "rb")) if "--cached" in sys.argv else build(src)
    if "--cached" not in sys.argv: E = trim(E, land)
    # move the origin to the top-left corner
    M = 700; bx = land.bounds; ox, oy = bx[0] - M, bx[1] - M; mv = lambda g: shapely.transform(g, lambda a: a - np.array([ox, oy]))
    land = mv(land); cp = mv(cp); W = int((bx[2] - bx[0] + 2 * M) // CH + 1) * CH; H = int((bx[3] - bx[1] + 2 * M) // CH + 1) * CH
    global Y14; Y14 = 14800 - oy
    for e in E:
        g = LineString([(x - ox, y - oy) for x, y in e["p"]]).simplify(1.5); e["g"] = g; e["p"] = list(g.coords)
    link_greenways(E); widths(E); J, inner = junctions(E); leg_exits(E, J); log("graph", len(E), "junctions", len(J), "world", W, H)
    cars = [e for e in E if e["nf"] or e["kind"] == "pedestrian"]
    road = unary_union([e["g"].buffer(e["w"] / 2, cap_style="round", join_style="round", quad_segs=4) for e in cars])
    corridor = unary_union([e["g"].buffer(e["w"] / 2 + e["walk"], cap_style="round", quad_segs=4) for e in cars])
    corridor = corridor.buffer(14, join_style="mitre").buffer(-14, join_style="mitre")
    drive = unary_union([e["g"].buffer(e["w"] / 2, quad_segs=4) for e in E if e["kind"] == "drive"]); green = unary_union([e["g"].buffer(e["w"] / 2, quad_segs=4) for e in E if e["kind"] == "greenway"])
    log("corridors")
    # parks and water
    lu = rows(src, "land_use"); parks = []
    for r in lu:
        if r["class"] in ("park", "village_green", "dog_park", "cemetery", "nature_reserve", "recreation_ground", "garden") or (r["class"] in ("playground", "plaza")):
            g = mv(geo(r["geometry"]).buffer(0))
            if g.area > (30000 if r["class"] != "garden" else 60000) and land.intersects(g): parks.append((r["class"], pname(r), g))
    water = [mv(geo(r["geometry"]).buffer(0)) for r in rows(src, "water") if r["class"] in ("lake", "pond", "water", "basin", "bay", "reservoir", "tidal_channel")]
    inland = unary_union([g.intersection(land) for g in water if g.area > 9000 and land.buffer(-60).contains(g.representative_point())])
    parkU = unary_union([g for _, _, g in parks]); log("parks", len(parks))
    yard = [mv(geo(r["geometry"]).buffer(0)) for r in lu if r["class"] in ("construction", "brownfield", "greenfield")]; yt = shapely.STRtree(yard)
    # faces between street centre lines, to map real buildings onto the narrowed blocks
    faces = list(polygonize(unary_union([e["g"] for e in cars] + [land.exterior]))); ft = shapely.STRtree(faces)
    B = []
    for r in rows(src, "building"):
        if r["is_underground"]: continue
        g = mv(geo(r["geometry"]))
        for p in polys(g):
            if p.area > 260 and land.contains(p.representative_point()): B.append((p, r["height"] or (r["num_floors"] or 4) * 3.4, r["class"] or ""))
    bt = shapely.STRtree([b[0].representative_point() for b in B]); log("buildings", len(B), "faces", len(faces))
    blocks = polys(land.difference(corridor)); out_b = []; solid = []; lots = []; parkland = []; medians = []; nb = 0
    for q in blocks:
        inner_q = q.buffer(-1)
        if inner_q.is_empty or q.buffer(-13).is_empty: medians.append(q); continue
        rp = q.representative_point(); inpark = q.intersection(parkU)
        rnd = seedof(round(rp.x), round(rp.y))
        if inpark.area > .62 * q.area: parkland.append(q); continue
        keep = q.difference(inpark.buffer(2)) if inpark.area > 9000 else q
        if inpark.area > 9000: parkland.append(q.intersection(inpark).buffer(0))
        shore = land.exterior.distance(q) < 60 and q.area > 50000
        f = [faces[k] for k in ft.query(rp) if faces[k].contains(rp)]
        if not f: solid.append((keep, [])); continue
        f = f[0]; mine = [B[k] for k in bt.query(f) if f.contains(bt.geometries[k])]
        rect = q.minimum_rotated_rectangle; c = list(rect.exterior.coords); a = ang(c[0], c[1]) % (math.pi / 2)
        if min(a, math.pi / 2 - a) < .05: a = 0
        ca, sa = math.cos(-a), math.sin(-a); Rm = [ca, -sa, sa, ca, 0, 0]; Ri = [ca, sa, -sa, ca, 0, 0]
        ql = affine_transform(keep, Rm); qb = ql.bounds; blist = []
        if mine:
            bl = [(affine_transform(p, Rm), h, k) for p, h, k in mine]; b = np.array([p.bounds for p, _, _ in bl]); rb = (np.percentile(b[:, 0], 1), np.percentile(b[:, 1], 1), np.percentile(b[:, 2], 99), np.percentile(b[:, 3], 99))
            if q.area > 1.5e6: rb = f.bounds if a == 0 else rb
            sx = (qb[2] - qb[0]) / max(1, rb[2] - rb[0]); sy = (qb[3] - qb[1]) / max(1, rb[3] - rb[1]); sx, sy = min(sx, 1.7), min(sy, 1.7)
            cx, cy = (rb[0] + rb[2]) / 2, (rb[1] + rb[3]) / 2; dx, dy = (qb[0] + qb[2]) / 2, (qb[1] + qb[3]) / 2
            blist = [(affine_transform(p, [sx, 0, 0, sy, dx - cx * sx, dy - cy * sy]), h, k) for p, h, k in bl]
        # a cut-through lot across the short side of the block
        lot = None; w, h = qb[2] - qb[0], qb[3] - qb[1]; long_x = w >= h
        real = sum(yard[k].intersection(f).area for k in yt.query(f)) > 6000
        if max(w, h) > 330 and 90 < min(w, h) < 420 and (real or rnd.random() < .13):
            t = rnd.uniform(.25, .75); d = 30
            s = box(qb[0] + w * t - d, qb[1] - 5, qb[0] + w * t + d, qb[3] + 5) if long_x else box(qb[0] - 5, qb[1] + h * t - d, qb[2] + 5, qb[1] + h * t + d)
            lot = s.intersection(ql).buffer(0)
            if lot.geom_type != "Polygon": lot = None
        body = ql.difference(lot) if lot else ql; bs = []
        for p, hh, k in blist:
            p = p.intersection(body)
            for z in polys(p):
                z = z.simplify(2.2)
                if z.area > 190 and z.geom_type == "Polygon": bs.append((affine_transform(z, Ri), hh, k)); nb += 1
        solid.append((affine_transform(body, Ri), bs))
        if lot: lots.append((affine_transform(lot, Ri), "rubble" if real and rnd.random() < .5 else "lot", a + (math.pi / 2 if long_x else 0)))
    log("blocks", len(blocks), "placed", nb, "lots", len(lots), "medians", len(medians))
    pl = unary_union(parkland).difference(corridor)
    pickle.dump(dict(land=land, cp=cp, E=E, J=J, W=W, H=H, ox=ox, oy=oy, road=road, corridor=corridor, drive=drive, green=green, parks=parks, inland=inland, solid=solid, lots=lots, pl=pl, medians=medians), open("/tmp/rush/work/city.pkl", "wb")); log("saved")
if __name__ == "__main__": main(sys.argv[1], sys.argv[2])
