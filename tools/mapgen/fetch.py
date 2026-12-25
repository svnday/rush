"""Download the slices of Overture Maps (OpenStreetMap-derived) that the map is built from. Usage: fetch.py OUTDIR"""
import os, sys
import pyarrow.compute as pc, pyarrow.dataset as ds, pyarrow.fs as fs, pyarrow.parquet as pq
RELEASE = "overturemaps-us-west-2/release/2026-12-16.0/"
X0, X1, Y0, Y1 = -74.03, -73.92, 40.695, 40.825
WANT = {
    "transportation/segment": ["id", "names", "subtype", "class", "subclass", "access_restrictions", "level_rules", "road_surface", "connectors", "geometry"],
    "buildings/building": ["id", "names", "height", "num_floors", "class", "geometry", "is_underground"],
    "base/water": ["id", "names", "subtype", "class", "geometry"],
    "base/land_use": ["id", "names", "subtype", "class", "geometry"],
    "base/land": ["id", "names", "subtype", "class", "geometry"],
    "addresses/address": ["number", "street", "geometry"],
}
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    s3 = fs.S3FileSystem(anonymous=True, region="us-west-2", proxy_options=os.environ.get("HTTPS_PROXY"))
    box = (pc.field("bbox", "xmin") < X1) & (pc.field("bbox", "xmax") > X0) & (pc.field("bbox", "ymin") < Y1) & (pc.field("bbox", "ymax") > Y0)
    for key, cols in WANT.items():
        theme, typ = key.split("/")
        t = ds.dataset(f"{RELEASE}theme={theme}/type={typ}/", filesystem=s3, format="parquet").to_table(columns=cols, filter=box)
        pq.write_table(t, f"{out}/{typ}.parquet"); print(typ, t.num_rows, flush=True)
