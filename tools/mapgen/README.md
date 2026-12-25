Map pipeline (needs numpy, scipy, shapely 2.1+, pyarrow, Pillow):

    python3 fetch.py GEO            # Overture Maps slices for Manhattan
    python3 city.py GEO ../../data  # streets, junctions, blocks
    python3 bake.py GEO ../../data  # chunks.bin, city.json, terrain/sdf/minimap/palette
    python3 preview.py ../../data X Y W H out.png [SCALE]

Map data © OpenStreetMap contributors, Overture Maps Foundation (ODbL). The credit must stay visible in the game.

fetch_extra.py GEO (needs rasterio) runs after fetch.py: real street furniture, plus roof tones from a clear Sentinel-2 pass.
Contains modified Copernicus Sentinel data 2026.
