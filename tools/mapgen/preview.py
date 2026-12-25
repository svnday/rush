"""Draw part of the baked map to a PNG: python3 preview.py DATA_DIR X Y W H OUT [SCALE]"""
import json, sys, zlib, numpy as np
from PIL import Image, ImageDraw
d, x, y, w, h, out = sys.argv[1], *map(int, sys.argv[2:6]), sys.argv[6]; sc = float(sys.argv[7]) if len(sys.argv) > 7 else 1
idx = json.load(open(d + "/chunks.json")); f = open(d + "/chunks.bin", "rb"); pal = [tuple(c) for c in Image.open(d + "/palette.png").getdata()]; names = json.load(open(d + "/city.json"))["props"]
A = Image.open(d + "/../assets/sprites.png").convert("RGBA"); AJ = json.load(open(d + "/../assets/sprites.json"))
im = Image.new("RGB", (int(w * sc), int(h * sc)), (24, 48, 78)); dr = ImageDraw.Draw(im, "RGBA"); lay = []
for cy in range((y - 200) // 1024, (y + h + 200) // 1024 + 1):
    for cx in range((x - 200) // 1024, (x + w + 200) // 1024 + 1):
        r = idx.get(f"{cx},{cy}")
        if not r: continue
        f.seek(r[0]); b = zlib.decompress(f.read(r[1])); o = 0; q = r[3:]; m = []
        for i in range(3):
            nv, ni = q[i * 2], q[i * 2 + 1]; v = np.frombuffer(b, np.float32, nv * 2, o).reshape(-1, 2); o += nv * 8; u = np.frombuffer(b, np.float32, nv * 2, o).reshape(-1, 2); o += nv * 8; t = np.frombuffer(b, np.int32, ni, o); o += ni * 4; m.append((v, u, t))
        lay.append((m, np.frombuffer(b, np.int32, q[6] * 3, o).reshape(-1, 3)))
for k in range(3):
    for m, _ in lay:
        v, u, t = m[k]; p = (v - [x, y]) * sc; c = (u[:, 0] * 256).astype(int) if len(u) else []
        for a, b, e in t.reshape(-1, 3): dr.polygon([tuple(p[a]), tuple(p[b]), tuple(p[e])], fill=pal[c[a]])
for _, pr in lay:
    for n, a, b in pr:
        s = AJ[names[n]]; q = A.crop((s[0], s[1], s[0] + s[2], s[1] + s[3]))
        if sc != 1: q = q.resize((max(1, int(s[2] * sc)), max(1, int(s[3] * sc))))
        im.paste(q, (int((a - x - s[4]) * sc), int((b - y - s[5]) * sc)), q)
im.save(out)
