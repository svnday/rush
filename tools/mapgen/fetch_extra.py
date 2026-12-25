"""Extra real-city data: street furniture and roof properties from Overture, and roof tones from a clear Sentinel-2 satellite pass.
Usage: fetch_extra.py OUTDIR"""
import re, sys, urllib.request
import pyarrow.compute as pc, pyarrow.dataset as ds, pyarrow.parquet as pq
from fetch import *
S2 = "https://sentinel-cogs.s3.us-west-2.amazonaws.com/"
def ls(prefix):
    x = urllib.request.urlopen(f"{S2}?list-type=2&delimiter=/&prefix={prefix}").read().decode(); return re.findall(r"<Prefix>([^<]+)</Prefix>", x)[1:]
if __name__ == "__main__":
    out = sys.argv[1]; s3 = fs.S3FileSystem(anonymous=True, region="us-west-2", proxy_options=os.environ.get("HTTPS_PROXY"))
    box = (pc.field("bbox", "xmin") < X1) & (pc.field("bbox", "xmax") > X0) & (pc.field("bbox", "ymin") < Y1) & (pc.field("bbox", "ymax") > Y0)
    for key, cols, name in (("base/infrastructure", ["subtype", "class", "names", "geometry"], "infra"), ("buildings/building", ["id", "roof_color", "roof_material", "facade_color", "facade_material"], "roof")):
        theme, typ = key.split("/"); t = ds.dataset(f"{RELEASE}theme={theme}/type={typ}/", filesystem=s3, format="parquet").to_table(columns=cols, filter=box); pq.write_table(t, f"{out}/{name}.parquet"); print(name, t.num_rows, flush=True)
    import json, rasterio
    from rasterio.warp import transform_bounds
    best = None
    for y, m in ((2026, 9), (2026, 8), (2026, 7), (2026, 6), (2025, 9), (2025, 8), (2025, 7), (2025, 6)):
        for p in ls(f"sentinel-s2-l2a-cogs/18/T/WL/{y}/{m}/"):
            try: j = json.load(urllib.request.urlopen(S2 + p + p.rstrip("/").split("/")[-1] + ".json"))
            except Exception: continue
            c = j["properties"].get("eo:cloud_cover", 99); nd = j["properties"].get("s2:nodata_pixel_percentage", 0)
            if nd < 30 and (best is None or c < best[0]): best = (c, p)
        if best and best[0] < 1: break
    print("satellite pass", best, flush=True)
    with rasterio.open(S2 + best[1] + "TCI.tif") as f:
        b = transform_bounds("EPSG:4326", f.crs, X0, Y0, X1, Y1); w = f.window(*b).round_offsets().round_lengths(); a = f.read(window=w); prof = dict(driver="GTiff", width=a.shape[2], height=a.shape[1], count=3, dtype="uint8", crs=f.crs, transform=f.window_transform(w), compress="deflate")
        with rasterio.open(f"{out}/sat.tif", "w", **prof) as g: g.write(a)
        print("saved", a.shape)
