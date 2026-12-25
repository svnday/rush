"""Second stage: draw the city into chunk meshes, collision rasters, the paper map and city.json.
Usage: python3 bake.py OVERTURE_DIR DATA_DIR   (after city.py)"""
import os, re
from scipy import ndimage
from city import *
INK = (26, 20, 36)
ROOFS = [(157, 84, 74), (172, 142, 100), (86, 112, 134), (98, 124, 96), (108, 92, 124), (132, 74, 94), (178, 128, 98), (120, 116, 124), (146, 106, 86), (92, 104, 116)]
# what a roof is likely to be: warm masonry on low blocks, cool glass and gravel on towers, pale membrane where the satellite sees white
WARM = [(157, 84, 74), (172, 142, 100), (132, 74, 94), (178, 128, 98), (146, 106, 86), (186, 104, 78)]; COOL = [(86, 112, 134), (108, 92, 124), (92, 104, 116), (120, 116, 124), (74, 118, 128)]; PALE = [(196, 188, 180), (178, 184, 190)]; GREENS = [(98, 124, 96), (106, 138, 92)]
AWN = [((58, 140, 92), (240, 234, 220)), ((224, 142, 52), (240, 234, 220)), ((66, 114, 190), (240, 234, 220)), ((140, 58, 104), (240, 234, 220)), ((206, 68, 58), (240, 234, 220))]
C = dict(void=(24, 48, 78), yard=(52, 46, 62), walk=(151, 145, 153), kerb=(196, 190, 188), road=(66, 61, 76), bike=(48, 118, 82), grass=(84, 128, 74), campus=(94, 130, 84), wood=(68, 110, 66), dirt=(150, 118, 82), path=(168, 158, 148),
         drive=(82, 78, 90), plaza=(172, 160, 150), lot=(122, 108, 92), rubble=(112, 100, 96), rock=(134, 130, 138), line=(222, 218, 208), yellow=(222, 176, 72), wall=(94, 88, 98), brick=(156, 112, 98), sand=(200, 180, 130), pier=(120, 104, 92))
PNAMES = "tower ac sky garden hatch solar pool tree0 tree1 tree2 tree3 bush hyd trash cart halal bench planter fountain statue rock0 rock1 rock2 dumpster newsbox subway bikedock cone barrel sawhorse pothole0 pothole1 steam0 manhole crate rubble0 rubble1 crane drain".split()
PI = {n: i for i, n in enumerate(PNAMES)}
HOODS = [("Harlem", -73.948, 40.8085), ("East Harlem", -73.9385, 40.7965), ("Morningside Heights", -73.9625, 40.8085), ("Manhattan Valley", -73.9655, 40.7985), ("Upper West Side", -73.976, 40.786), ("Upper East Side", -73.957, 40.7735), ("Yorkville", -73.949, 40.777), ("Lincoln Square", -73.984, 40.774), ("Hell's Kitchen", -73.992, 40.764), ("Midtown", -73.978, 40.756), ("Sutton Place", -73.963, 40.758), ("Turtle Bay", -73.968, 40.753), ("Times Square", -73.9865, 40.758), ("Garment District", -73.991, 40.7535), ("Hudson Yards", -74.001, 40.754), ("Murray Hill", -73.977, 40.747), ("Kips Bay", -73.978, 40.7415), ("Chelsea", -74.000, 40.746), ("Flatiron", -73.990, 40.741), ("Gramercy", -73.984, 40.737), ("Stuyvesant Town", -73.977, 40.7315), ("West Village", -74.005, 40.735), ("Greenwich Village", -73.998, 40.732), ("East Village", -73.984, 40.727), ("Alphabet City", -73.978, 40.7245), ("SoHo", -74.002, 40.7235), ("Nolita", -73.995, 40.7225), ("Lower East Side", -73.986, 40.716), ("Little Italy", -73.9975, 40.719), ("Chinatown", -73.997, 40.7145), ("Tribeca", -74.008, 40.718), ("Civic Center", -74.003, 40.713), ("Two Bridges", -73.993, 40.711), ("Battery Park City", -74.016, 40.712), ("Financial District", -74.010, 40.7065), ("Central Park", -73.9655, 40.7825)]

def clip(g, *r):
    try:
        q = shapely.clip_by_rect(g, *r)
        return q if q.is_valid else g.intersection(box(*r))
    except shapely.errors.GEOSException: return g.intersection(box(*r))
def split(g, x0, y0, size, out):
    """Cut a shape into world-grid squares by halving, which stays fast for very large shapes."""
    if g.is_empty: return
    if size == CH:
        for p in polys(g):
            if p.area > 2: out[(x0 // CH, y0 // CH)].append(p)
        return
    h = size // 2; b = g.bounds
    for i in (0, 1):
        for j in (0, 1):
            a, c = x0 + i * h, y0 + j * h
            if b[0] < a + h and b[2] > a and b[1] < c + h and b[3] > c: split(clip(g, a, c, a + h, c + h), a, c, h, out)
def tiles(g):
    out = collections.defaultdict(list)
    for p in polys(g):
        split(p.buffer(0), 0, 0, CH * 128, out)
    return out

def main(src, dst):
    os.makedirs(dst, exist_ok=True); D = pickle.load(open("/tmp/rush/work/city.pkl", "rb"))
    land, cp, E, J, W, H, ox, oy = (D[k] for k in ("land", "cp", "E", "J", "W", "H", "ox", "oy")); mv = lambda g: shapely.transform(g, lambda a: a - np.array([ox, oy]))
    road = D["road"].buffer(16, join_style="round", quad_segs=3).buffer(-16, quad_segs=3); corridor = D["corridor"]; drive, green, lots, pl, solid, inland = (D[k] for k in ("drive", "green", "lots", "pl", "solid", "inland"))
    road = road.intersection(land.buffer(60)); plaza_streets = unary_union([e["g"].buffer(e["w"] / 2) for e in E if e["kind"] == "pedestrian"]); carroad = road.difference(plaza_streets.difference(unary_union([e["g"].buffer(e["w"] / 2 + 1) for e in E if e["nf"]])))
    chunks = collections.defaultdict(lambda: (Mesh(), Mesh(), Mesh(), [])); at = lambda x, y: (int(x // CH), int(y // CH))
    TW, TH = W // CELL, H // CELL; ter = Image.new("L", (TW, TH), 0); td = ImageDraw.Draw(ter); mm = Image.new("RGB", (W // 16, H // 16), (30, 48, 78)); md = ImageDraw.Draw(mm)
    def fill(d, g, v, s):
        for p in polys(g):
            d.polygon([(x / s, y / s) for x, y in p.exterior.coords], fill=v)
    def fillh(g, v, mc=None):
        """Fill with holes respected: draw on a mask."""
        for p in polys(g):
            for d, s, val, img in ((td, CELL, v, ter), (md, 16, mc, mm)):
                if val is None: continue
                if not p.interiors: d.polygon([(x / s, y / s) for x, y in p.exterior.coords], fill=val); continue
                b = p.bounds; a0, b0 = int(b[0] / s) - 1, int(b[1] / s) - 1; m = Image.new("1", (int((b[2] - b[0]) / s) + 3, int((b[3] - b[1]) / s) + 3), 0); q = ImageDraw.Draw(m)
                q.polygon([(x / s - a0, y / s - b0) for x, y in p.exterior.coords], fill=1)
                for r in p.interiors: q.polygon([(x / s - a0, y / s - b0) for x, y in r.coords], fill=0)
                img.paste(val, (a0, b0), m)
    def ground(g, c):
        for k, ps in tiles(g).items():
            for p in ps: chunks[k][0].poly(p, c)
    # ---- ground
    ground(land.buffer(10, join_style="mitre"), col(C["wall"])); ground(land, col(C["plaza"])); fillh(land, T["plaza"], (88, 82, 100))
    camp = [];
    for g, bs in solid:
        cov = sum(b[0].area for b in bs) / max(1, g.area)
        if cov < .42 and g.area > 60000: camp.append(g); fillh(g, T["grass"], (92, 104, 96))
        elif not bs and g.area < 90000: fillh(g, T["plaza"], (110, 104, 116))
        else: ground(g, col(C["yard"])); fillh(g, T["solid"], (62, 56, 74))
    ground(unary_union(camp), col(C["campus"]))
    pk = unary_union([pl, cp]).buffer(0).difference(inland); ground(pk, col(C["grass"])); fillh(pk, T["grass"], (74, 122, 76))
    big = [e for e in E if e["kind"] == "greenway"]
    ground(corridor.difference(cp.buffer(-30)), col(C["walk"])); fillh(corridor.difference(cp.buffer(-30)), T["walk"], (104, 98, 112))
    land_r = rows(src, "land"); woods = unary_union([mv(geo(r["geometry"])).buffer(0) for r in land_r if r["class"] in ("wood", "scrub")]).intersection(pk).simplify(5); ground(woods, col(C["wood"]))
    ground(inland, col(C["void"])); fillh(inland, T["water"], (30, 48, 78)); log("base ground")
    # paths through parks
    segs = rows(src, "segment"); trail = []; paved = []
    bigpk = pk.buffer(4); shapely.prepare(bigpk); cpi = cp.buffer(6); shapely.prepare(cpi)
    for r in segs:
        if r["class"] not in ("footway", "path", "bridleway", "steps", "cycleway") or r["subclass"] in ("sidewalk", "crosswalk"): continue
        g = mv(geo(r["geometry"]))
        if g.length < 30 or not bigpk.intersects(g): continue
        g = g.intersection(bigpk).simplify(3)
        for q in getattr(g, "geoms", [g]):
            if q.geom_type != "LineString" or q.length < 12: continue
            (trail if cpi.contains(q.interpolate(.5, normalized=True)) else paved).append(q)
    trl = unary_union([q.buffer(13, quad_segs=2) for q in trail]).difference(inland).simplify(1.5); pav = unary_union([q.buffer(13, quad_segs=2) for q in paved]).difference(inland).difference(corridor).simplify(1.5)
    ground(trl, col(C["dirt"])); fillh(trl, T["trail"], (150, 124, 88)); ground(pav, col(C["path"])); fillh(pav, T["path"], (150, 142, 134)); log("park paths", len(trail), len(paved))
    # Central Park wall, open where a drive or a path meets the street
    openings = unary_union([drive.buffer(14), trl.buffer(4)]); ring = cp.boundary.buffer(7, join_style="mitre").difference(openings).difference(road); ground(ring, col(C["wall"])); fillh(ring.buffer(3), T["solid"])
    ground(green.buffer(6).intersection(land.buffer(40)), col(C["path"])); ground(green, col(C["bike"])); fillh(green, T["bike"], (96, 190, 128)); ground(drive.buffer(4), col(C["kerb"])); ground(drive, col(C["drive"])); fillh(drive, T["drive"], (222, 214, 196))
    # ---- streets
    ground(plaza_streets, col(C["plaza"])); fillh(plaza_streets, T["plaza"], (190, 180, 170)); ground(carroad.buffer(3), col(C["kerb"])); ground(carroad, col(C["road"])); fillh(carroad, T["road"])
    lc = col(C["line"]); yc = col(C["yellow"]); bc = col(C["bike"])
    for e in E:
        w = max(3, e["w"] / 16); c = (236, 226, 190) if RANK[e["kind"]] >= 4 or e["w"] >= 130 else (170, 162, 170)
        if e["nf"]: md.line([(x / 16, y / 16) for x, y in e["p"]], fill=c, width=int(round(w)))
    def band(g, a, b, off, w, c, step=700):
        while a < b - 1:
            f = min(b, a + step); pts = part(g, a, f); m = pts[len(pts) // 2]; chunks[at(*m)][1].strip(pts, off, w, c); a = f
    for e in E:
        g = e["g"]; Ln = g.length
        if e["kind"] in ("greenway", "drive"):
            for s in np.arange(30, Ln - 30, 90): band(g, s, s + 26, 0, 2.5, lc if e["kind"] == "greenway" else yc)
            continue
        if not e["nf"] or e.get("inner"): continue
        la, bk = lanes(e); e["lanes"] = la; e["bk"] = bk; ends = [(e["ja"], e["x0"], 0), (e["jb"], e["x1"], 1)]; a, b = 0.0, Ln; e["cw"] = [0, 0]
        for j, x, side in ends:
            n = len([1 for k, _ in J[j]["legs"] if E[k]["nf"]])
            if n < 3: continue
            free = Ln - e["x0"] - e["x1"]
            if free < 90 and side == 1 and e["cw"][0]: 
                b = Ln - x; continue
            c = x + 15; e["cw"][side] = round(c, 1); hw = e["w"] / 2
            for o in np.arange(-hw + 7, hw - 4, 12.0):
                s0, s1 = (c - 10, c + 10) if not side else (Ln - c - 10, Ln - c + 10); band(g, s0, s1, o, 6, lc)
            st = c + 17
            if not side: a = st
            else: b = Ln - st
            for o, d in la:      # stop line across the lanes that arrive here
                if (d > 0) == (side == 1):
                    q = b if side else a; lw = (hw / e["nf"]) * (2 if not e["nb"] and not bk else 1) - 2; band(g, q - 1.5, q + 1.5, o, min(lw, 60), lc)
        if b - a < 10: continue
        if bk: band(g, a, b, bk[0], bk[1], bc); band(g, a, b, bk[0] + bk[1] / 2 + 1, 2.5, lc)
        if e["nb"]:
            for o in (-2.5, 2.5): band(g, a, b, o, 2, yc)
        off = sorted({round((p[0] + q[0]) / 2, 1) for p, q in zip(sorted(la), sorted(la)[1:]) if p[1] == q[1]})
        for o in off:
            for s in np.arange(a + 12, b - 20, 48): band(g, s, s + 18, o, 2, lc)
    # terrain for bike lanes (drawn after the roadway)
    for e in E:
        if e.get("bk"):
            pts = shift(list(e["g"].coords), e["bk"][0]); td.line([(x / CELL, y / CELL) for x, y in pts], fill=T["bike"], width=4)
    log("streets")
    # ---- lots
    ok = []
    for g, k, a in lots:      # a lot must open onto a pavement at both ends
        g = g.buffer(12, join_style="mitre").intersection(unary_union([g, corridor])).buffer(0); touch = [p for p in polys(g.intersection(corridor)) if p.area > 250]
        if g.geom_type == "Polygon" and len(touch) >= 2 and max(p.distance(q) for p in touch for q in touch) > 60: ok.append((g, k, a))
        else: fillh(g.buffer(-13), T["solid"]); ground(g.buffer(-13), col(C["yard"]))
    lots[:] = ok; log("lots that go through", len(ok))
    for g, k, a in lots:
        ground(g, col(C[k])); fillh(g, T["rubble" if k == "rubble" else "lot"], (178, 134, 88)); c = g.centroid; rnd = seedof("lot", round(c.x)); b = g.bounds
        for _ in range(7):
            p = Point(rnd.uniform(b[0], b[2]), rnd.uniform(b[1], b[3]))
            if not g.buffer(-6).contains(p): continue
            chunks[at(p.x, p.y)][1].poly(p.buffer(rnd.uniform(5, 13), quad_segs=2).intersection(g), col(mul(C[k], rnd.choice((.86, .92, 1.08)))))
            chunks[at(p.x, p.y)][3].append((PI[rnd.choice(["rubble0", "rubble1", "barrel", "cone", "crate"] if k == "rubble" else ["bush", "crate", "bush", "rubble0", "dumpster"])], p.x, p.y)) if rnd.random() < .45 else None
    # ---- roofs
    import rasterio
    from rasterio.warp import transform as rwarp
    sat = rasterio.open(f"{src}/sat.tif"); px = sat.read().astype(np.float32); inv = ~sat.transform; back = math.cos(ROT), math.sin(ROT)
    def tone(x, y):
        """Satellite colour of a spot, as brightness 0-1, warmth and greenness."""
        a, b = (x + ox) / S, -(y + oy) / S; e = a * back[0] + b * back[1]; n = -a * back[1] + b * back[0]; return LON0 + e / KX, LAT0 + n / KY
    corr = corridor; near = corr.buffer(9); allb = [(b, h, k) for _, bs in solid for b0, h, k in bs for b in polys(b0.buffer(0)) if b.area > 190]; log("roofs", len(allb)); by = collections.defaultdict(list)
    for t in allb: c = t[0].centroid; by[at(c.x, c.y)].append(t)
    cs = [t[0].centroid for t in allb]; ll = [tone(c.x, c.y) for c in cs]; ex, ey = rwarp("EPSG:4326", sat.crs, [q[0] for q in ll], [q[1] for q in ll]); tones = {}
    bri = np.zeros(len(cs)); wrm = np.zeros(len(cs)); grn = np.zeros(len(cs))
    for i, (u, v) in enumerate(zip(ex, ey)):
        ci, cj = inv * (u, v); q = px[:, min(max(int(cj), 0), px.shape[1] - 1), min(max(int(ci), 0), px.shape[2] - 1)]; bri[i] = q.mean(); wrm[i] = q[0] - q[2]; grn[i] = q[1] - (q[0] + q[2]) / 2
    gcut = np.quantile(grn, .94); rank = lambda a: np.argsort(np.argsort(a)) / len(a); br, wr = rank(bri), rank(wrm)
    for i, c in enumerate(cs): tones[(round(c.x), round(c.y))] = (br[i], wr[i], grn[i])
    corrT = shapely.STRtree(corr_parts := [p for k, ps in tiles(near).items() for p in ps])
    for k, bs in by.items():
        gm, sm, rm, pr = chunks[k]; bs.sort(key=lambda t: t[1]); sh = []
        for p, h, kd in bs:
            d = min(34, 7 + h * .16); q = shapely.affinity.translate(p, d, d); c = list(p.exterior.coords); hull = [Polygon([a, b, (b[0] + d, b[1] + d), (a[0] + d, a[1] + d)]) for a, b in zip(c, c[1:])]; sh.append(unary_union([q, p] + [x for x in hull if x.is_valid]))
        sm.poly(unary_union(sh).simplify(1), col((16, 12, 30, 105)))
        for p, h, kd in bs:
            c = p.centroid; rnd = seedof(round(c.x), round(c.y)); fillh(p, T["solid"], tuple(int(v) for v in (62 + min(50, h * .5), 56 + min(46, h * .45), 74 + min(50, h * .5))))
            tb, tw_, tg = tones.get((round(c.x), round(c.y)), (.5, .5, 0)); pal_ = PALE if tb > .86 and rnd.random() < .7 else (GREENS if tg > gcut else (COOL if rnd.random() < (.2 + min(.5, h / 160) + (.5 - tw_) * .5) else WARM)); base = mul(rnd.choice(pal_), round((.8 + .22 * tb) / .06) * .06); rm.poly(p, col(INK)); size = math.sqrt(p.area); rings = 1 + (h > 12) + (h > 30) + (h > 70); cur = p
            cur = p.buffer(-2, join_style="mitre"); rm.poly(cur, col(q8(mul(base, 1.22)))); cur = cur.buffer(-4, join_style="mitre"); rm.poly(cur, col(q8(mul(base, .72)))); cur = cur.buffer(-2, join_style="mitre"); rm.poly(cur, col(q8(base)))
            for r in range(rings):
                n = cur.buffer(-10 - 6 * (h > 70), join_style="mitre")
                if n.is_empty or n.area < 700: break
                rm.poly(n, col(q8(mul(base, 1.18)))); n = n.buffer(-2, join_style="mitre"); rm.poly(n, col(q8(mul(base, 1 - .035 * (r + 1) if h < 70 else 1 + .05 * (r + 1))))); cur = n
            # things on the roof, kept clear of the edge
            inn = cur.buffer(-17)
            if not inn.is_empty:
                b = inn.bounds; put = []
                for _ in range(min(9, 1 + int(p.area / 5200))):
                    for _t in range(4):
                        q = Point(rnd.uniform(b[0], b[2]), rnd.uniform(b[1], b[3]))
                        if inn.contains(q) and all(math.hypot(q.x - u, q.y - v) > 52 for u, v in put):
                            n = rnd.choices(["tower", "ac", "sky", "garden", "hatch", "solar", "pool"], [5 if 15 < h < 90 else 1, 6, 4, 2 if inn.area > 900 else 0, 4, 2 if inn.area > 900 else 0, .3 if inn.area > 4000 else 0])[0]
                            put.append((q.x, q.y)); pr.append((PI[n], q.x, q.y)); break
            # awnings over the pavement
            co = list(p.exterior.coords)
            if p.exterior.is_ccw: co = co[::-1]
            for a, b in zip(co, co[1:]):
                l = math.hypot(b[0] - a[0], b[1] - a[1])
                if l < 44 or rnd.random() > .5: continue
                ux, uy = (b[0] - a[0]) / l, (b[1] - a[1]) / l; nx, ny = uy, -ux; m = ((a[0] + b[0]) / 2 + nx * 14, (a[1] + b[1]) / 2 + ny * 14)
                if p.contains(Point(m)): nx, ny = -nx, -ny; m = ((a[0] + b[0]) / 2 + nx * 14, (a[1] + b[1]) / 2 + ny * 14)
                pt = Point(m)
                if not any(corr_parts[i].contains(pt) for i in corrT.query(pt)): continue
                aw = min(l - 14, rnd.choice((40, 56, 72))); s = rnd.uniform(6, l - aw - 6) if l > aw + 14 else 7; c1, c2 = rnd.choice(AWN); dp = 11; P = lambda t, o: (a[0] + ux * t + nx * o, a[1] + uy * t + ny * o)
                rm.quad(P(s - 1, 0), P(s + aw + 1, 0), P(s + aw + 1, dp + 1), P(s - 1, dp + 1), col(INK)); n = int(aw // 8)
                for i in range(n): rm.quad(P(s + i * 8, 1), P(s + i * 8 + 8, 1), P(s + i * 8 + 8, dp), P(s + i * 8, dp), col(c1 if i % 2 else c2))
    log("roofs done, colours", len(PAL))
    # ---- street furniture
    ta = np.array(ter)
    def terr(x, y):
        i, j = int(x // CELL), int(y // CELL); return ta[j, i] if 0 <= i < TW and 0 <= j < TH else 0
    # real hydrants, bins, benches, bike docks, stations and street trees, moved onto the pavement they stand on
    real = [("tree" + str(i % 3), mv(geo(r["geometry"]))) for i, r in enumerate(land_r) if r["class"] == "tree"]; KINDS = dict(fire_hydrant="hyd", waste_basket="trash", bench="bench", bicycle_rental="bikedock", subway_station="subway", fountain="fountain", vending_machine="newsbox", post_box="newsbox")
    order = ["subway", "bikedock", "fountain", "hyd", "trash", "newsbox", "bench", "tree0", "tree1", "tree2"]; real += [(KINDS[r["class"]], mv(geo(r["geometry"]).centroid)) for r in rows(src, "infra") if r["class"] in KINDS]; real.sort(key=lambda q: order.index(q[0])); cars_i = [k for k, e in enumerate(E) if e["kind"] not in ("greenway", "drive") and not e.get("inner")]; ct = shapely.STRtree([E[k]["g"] for k in cars_i]); taken = collections.defaultdict(list); rc = collections.Counter(); WIDE = dict(subway=60, bikedock=60, bench=30, fountain=90, newsbox=34)
    for n, p in real:
        if not land.contains(p): continue
        if terr(p.x, p.y) in (T["grass"], T["plaza"], T["path"]) and not n.startswith("tree"):
            if n in ("bench", "trash", "fountain") and all(terr(p.x + u, p.y + v) in (T["grass"], T["plaza"]) for u, v in ((26, 0), (-26, 0), (0, 26), (0, -26))): chunks[at(p.x, p.y)][3].append((PI[n], p.x, p.y)); rc["park " + n] += 1
            continue
        k = cars_i[ct.nearest(p)]; e = E[k]; g = e["g"]
        if g.distance(p) > e["w"] / 2 + 150 or n == "fountain": continue
        s = max(e["x0"] + 46, min(g.length - e["x1"] - 46, g.project(p)))
        if s < e["x0"] + 40 or g.length < 100 or (e["walk"] < 22 and n not in ("hyd", "trash")): continue
        q = g.interpolate(s); q2 = g.interpolate(max(0, s - 2)); d = ang((q2.x, q2.y), (q.x, q.y)); sd = 1 if (p.x - q.x) * -math.sin(d) + (p.y - q.y) * math.cos(d) > 0 else -1; m = WIDE.get(n, 24)
        if any(abs(s - z) < m + w_ for z, w_ in taken[(k, sd)]): continue
        o = sd * (e["w"] / 2 + 10); x, y = q.x - math.sin(d) * o, q.y + math.cos(d) * o
        if terr(x, y) == T["walk"]: taken[(k, sd)].append((s, m)); chunks[at(x, y)][3].append((PI[n], x, y)); rc[n] += 1
    log("real street furniture", dict(rc))
    for k, e in enumerate(E):
        if e["kind"] in ("greenway", "drive") or e.get("inner"): continue
        g = e["g"]; Ln = g.length; rnd = seedof(e["name"], round(e["p"][0][0]), round(e["p"][0][1])); a0, b0 = e["x0"] + 46, Ln - e["x1"] - 46; av = e["w"] >= 130
        for sd in (-1, 1):
            if e.get("twin") and False: continue
            s = a0 + rnd.uniform(0, 60)
            while s < b0:
                q = g.interpolate(s); q2 = g.interpolate(s + 1) if s + 1 < Ln else q; d = ang((q.x, q.y), (q2.x, q2.y)); o = sd * (e["w"] / 2 + 10); x, y = q.x - math.sin(d) * o, q.y + math.cos(d) * o
                if any(abs(s - z) < 70 + w_ for z, w_ in taken[(k, sd)]): s += 60; continue
                n = rnd.choices(["tree0", "tree1", "tree2", "hyd", "trash", "newsbox", "planter", "bench", "bikedock", "cart", "halal", "subway"], [1, 1, 1, .5, .5, 1.6, 2, .3, 0, 1.4 if av else .3, .7 if av else 0, 0])[0]
                if e["walk"] < 22 and n in ("tree0", "tree1", "tree2", "bikedock", "halal", "subway", "cart", "bench", "newsbox", "planter"): n = rnd.choice(["hyd", "trash", ""])
                if n and terr(x, y) == T["walk"] and terr(x + 6, y) in (T["walk"], T["road"], T["bike"]): chunks[at(x, y)][3].append((PI[n], x, y))
                s += rnd.uniform(90, 190)
        for _ in range(int(Ln / 420)):
            s = rnd.uniform(a0, max(a0, b0)); q = g.interpolate(s); o = rnd.uniform(-.4, .4) * e["w"]; n = rnd.choices(["manhole", "pothole0", "pothole1", "steam0", "drain"], [6, 1.6, 1.6, 1, 0])[0]; x, y = q.x + (o if abs(math.sin(ang(e["p"][0], e["p"][-1]))) > .7 else 0), q.y + (o if abs(math.sin(ang(e["p"][0], e["p"][-1]))) <= .7 else 0)
            if terr(x, y) == T["road"]: chunks[at(x, y)][3].append((PI[n], x, y))
    rnd = random.Random(5); nt = 0
    for r in land_r:
        if r["class"] == "tree":
            p = mv(geo(r["geometry"]))
            if terr(p.x, p.y) == T["grass"]: chunks[at(p.x, p.y)][3].append((PI[f"tree{rnd.randrange(4)}"], p.x, p.y)); nt += 1
    for p in polys(woods):
        b = p.bounds
        for _ in range(int(p.area / 9000)):
            x, y = rnd.uniform(b[0], b[2]), rnd.uniform(b[1], b[3])
            if terr(x, y) == T["grass"] and p.contains(Point(x, y)): chunks[at(x, y)][3].append((PI[f"tree{rnd.randrange(4)}"], x, y)); nt += 1
    b = cp.bounds     # the survey has few trees in Central Park, so groves fill the space between paths
    for gx in np.arange(b[0], b[2], 46):
        for gy in np.arange(b[1], b[3], 46):
            x, y = gx + rnd.uniform(0, 40), gy + rnd.uniform(0, 40); v = math.sin(x / 310 + 1.7 * math.sin(y / 420)) + math.sin(y / 260 + 1.3 * math.sin(x / 510))
            if rnd.random() < .05 + max(0, v - .25) * .42 and all(terr(x + u, y + w) == T["grass"] for u, w in ((22, 0), (-22, 0), (0, 22), (0, -22), (0, 0))): chunks[at(x, y)][3].append((PI[rnd.choices(["tree0", "tree1", "tree2", "tree3", "bush"], [3, 3, 3, 2, 2])[0]], x, y)); nt += 1
    for g in camp:
        b = g.bounds
        for _ in range(int(g.area / 14000)):
            x, y = rnd.uniform(b[0], b[2]), rnd.uniform(b[1], b[3])
            if terr(x, y) == T["grass"] and all(terr(x + u, y + v) == T["grass"] for u, v in ((24, 0), (-24, 0), (0, 24), (0, -24))): chunks[at(x, y)][3].append((PI[rnd.choice(["tree0", "tree1", "tree2", "tree3", "bush", "bench"])], x, y)); nt += 1
    rocks = [mv(geo(r["geometry"])) for r in land_r if r["class"] in ("bare_rock", "stone")]
    for g in rocks:
        for p in polys(g):
            p = p.intersection(pk).difference(drive.buffer(6)).difference(trl)
            for z in polys(p):
                if z.area < 300: continue
                m = chunks[at(z.centroid.x, z.centroid.y)][1]; m.poly(z, col(INK)); m.poly(z.buffer(-2), col(C["rock"])); m.poly(shapely.affinity.translate(z.buffer(-9), -2, -2), col(mul(C["rock"], 1.12))); fillh(z, T["solid"])
    log("trees", nt)
    ta = np.array(ter); mm.save(f"{dst}/minimap.png")
    # ---- places: real house numbers moved to the pavement of the matching street
    def norm(s):
        s = re.sub(r"[^A-Z0-9 ]", "", s.upper()); s = re.sub(r"(\d+)(ST|ND|RD|TH)\b", r"\1", s)
        for a, b in (("STREET", "ST"), ("AVENUE", "AVE"), (" AV", " AVE"), ("EAST ", "E "), ("WEST ", "W "), ("PLACE", "PL"), ("BOULEVARD", "BLVD"), ("AVEE", "AVE"), ("LANE", "LN"), ("SQUARE", "SQ"), ("SOUTH", "S"), ("NORTH", "N")): s = re.sub(a + r"\b" if a != " AV" else r" AV\b", b, s)
        for a, b in (("1ST AVE", "1 AVE"), ("AVE OF THE AMERICAS", "6 AVE")): s = s.replace(a, b)
        for i, w in enumerate("FIRST SECOND THIRD FOURTH FIFTH SIXTH SEVENTH EIGHTH NINTH TENTH ELEVENTH TWELFTH".split()): s = re.sub(rf"\b{w}\b", str(i + 1), s)
        return " ".join(s.split())
    rd = [k for k, e in enumerate(E) if (e["nf"] or e["kind"] == "pedestrian") and not e.get("inner")]; names = collections.defaultdict(list)
    for k in rd: names[norm(E[k]["name"])].append(k)
    trees = {n: (shapely.STRtree([E[k]["g"] for k in ks]), ks) for n, ks in names.items()}; doors = []; used = collections.defaultdict(list); miss = collections.Counter()
    for r in rows(src, "address"):
        n = norm(r["street"] or ""); num = r["number"] or ""
        if n not in trees: miss[n] += 1; continue
        if not num[:1].isdigit(): continue
        p = mv(geo(r["geometry"]))
        if not land.bounds[1] < p.y < land.bounds[3]: continue
        t, ks = trees[n]; i = t.nearest(p); k = ks[i]; e = E[k]
        if e["g"].distance(p) > 420: continue
        s = e["g"].project(p); s = max(e["x0"] + 50, min(e["g"].length - e["x1"] - 50, s)); q = e["g"].interpolate(s); q2 = e["g"].interpolate(max(0, s - 2)); d = ang((q2.x, q2.y), (q.x, q.y)); sd = 1 if (p.x - q.x) * -math.sin(d) + (p.y - q.y) * math.cos(d) > 0 else -1
        if any(abs(s - z) < 105 for z in used[(k, sd)]): continue
        o = sd * (e["w"] / 2 + e["walk"] * .62); x, y = q.x - math.sin(d) * o, q.y + math.cos(d) * o
        if terr(x, y) not in (T["walk"], T["plaza"]): continue
        used[(k, sd)].append(s); doors.append([round(x), round(y), k, num.split("-")[0].split(" ")[0].title()])
    log("doors", len(doors), "unmatched", miss.most_common(8))
    solidm = (ta == T["solid"]) | (ta == T["water"]); dist = np.minimum(ndimage.distance_transform_edt(~solidm) * CELL, 255).astype(np.uint8); pack = lambda n, a: open(f"{dst}/{n}.bin", "wb").write(zlib.compress(np.asarray(a, np.uint8).tobytes(), 9)); pack("terrain", ta); pack("sdf", dist)
    pr = lambda lon, lat: [round(float(v)) for v in (project(np.array([[lon, lat]]))[0] - np.array([ox, oy]))]
    kinds = ["trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street", "pedestrian", "drive", "greenway"]
    ed = [dict(n=e["name"], k=kinds.index(e["kind"]) if e["kind"] in kinds else 4, p=[round(v) for q in e["p"] for v in q], w=round(e["w"]), s=e["walk"], a=e["ja"], b=e["jb"], x=[round(e["x0"]), round(e["x1"])], c=e.get("cw", [0, 0]), l=[[round(o, 1), d] for o, d in e.get("lanes", [])], i=1 if e.get("inner") else 0, o=1 if e["ow"] else 0, y=[round(e["bk"][0], 1), 1] if e.get("bk") else []) for e in E]
    pks = sorted(((g.area, nm, g) for _, nm, g in D["parks"] if nm and g.area > 150000), key=lambda t: -t[0])[:40]; seen = set(); pkl = []
    for a, nm, g in pks:
        if nm in seen: continue
        seen.add(nm); c = g.intersection(land).representative_point() if g.intersects(land) else None
        if c: pkl.append([nm, round(c.x), round(c.y), round(a)])
    json.dump(dict(size=[W, H], grid=[TW, TH], cp=[round(v) for v in cp.bounds], chunk=CH, cell=CELL, edges=ed, nodes=[[round(j["x"]), round(j["y"]), [[k, s] for k, s in j["legs"]]] for j in J], doors=doors, hoods=[[n] + pr(a, b) for n, a, b in HOODS], parks=pkl, lots=[[round(g.centroid.x), round(g.centroid.y)] for g, _, _ in lots], props=PNAMES,
                   credit="Map data © OpenStreetMap contributors, Overture Maps Foundation"), open(f"{dst}/city.json", "w"), separators=(",", ":"))
    # ---- chunks file: index then compressed blobs
    idx = {}; blob = b""; tot = 0
    with open(f"{dst}/chunks.bin", "wb") as f:
        pos_ = 0
        for k in sorted(chunks):
            g, s, r, p = chunks[k]
            if k[0] < 0 or k[1] < 0: continue
            raw = b""; heads = []
            for m in (g, s, r):
                v = np.array(m.v, np.float32).reshape(-1, 2); u = np.column_stack([(np.array(m.c, np.float32) + .5) / 256, np.full(len(m.c), .5, np.float32)]).astype(np.float32).reshape(-1, 2); i = np.array(m.i, np.int32); heads += [len(v), len(i)]; raw += v.tobytes() + u.tobytes() + i.tobytes(); tot += len(i) // 3
            q = np.array([(a, round(b), round(c)) for a, b, c in p], np.int32).reshape(-1, 3); heads.append(len(q)); raw += q.tobytes(); z = zlib.compress(raw, 9); f.write(z); idx[f"{k[0]},{k[1]}"] = [pos_, len(z), len(raw)] + heads; pos_ += len(z)
    json.dump(idx, open(f"{dst}/chunks.json", "w"), separators=(",", ":"))
    pal = Image.new("RGBA", (256, 1), (255, 0, 255, 255)); pal.putdata((PAL + [(255, 0, 255, 255)] * 256)[:256]); pal.save(f"{dst}/palette.png"); json.dump(dict(walk=col(C["walk"]), road=col(C["road"])), open(f"{dst}/palette.json", "w"))
    log("chunks", len(idx), "triangles", tot, "bytes", pos_, "colours", len(PAL))
if __name__ == "__main__": main(sys.argv[1], sys.argv[2])
