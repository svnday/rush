"""Can a rider reach everything? Flood-fills the collision map from Midtown and lists doors and streets left outside.
Usage: python3 check.py DATA_DIR"""
import json, sys, zlib, numpy as np
from scipy import ndimage
d = json.load(open(sys.argv[1] + "/city.json")); w, h = d["grid"]; rd = lambda n: np.frombuffer(zlib.decompress(open(f"{sys.argv[1]}/{n}.bin", "rb").read()), np.uint8).reshape(h, w)
sdf = rd("sdf"); ok = sdf >= 16; lab, n = ndimage.label(ok); size = np.bincount(lab.ravel()); size[0] = 0; main = size.argmax()
near = ndimage.maximum_filter(lab == main, 5); bad = [q for q in d["doors"] if not near[int(q[1]) // 8, int(q[0]) // 8]]
st = [e["n"] for e in d["edges"] if not e["i"] and not near[int(e["p"][len(e["p"]) // 4 * 2 + 1]) // 8, int(e["p"][len(e["p"]) // 4 * 2]) // 8]]
print("areas", n, "main area share %.4f" % (size[main] / size.sum()), "doors cut off", len(bad), bad[:5], "streets cut off", len(st), st[:12]); sys.exit(bool(bad))
