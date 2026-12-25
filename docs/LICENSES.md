# Map data licenses and a paid Steam release

A reading of the published licenses, made on 25 December 2026. It is not legal advice. Have a lawyer confirm it before the game is sold.

## What the map is made from

| Data | Used for | Terms |
|---|---|---|
| OpenStreetMap, through Overture Maps release 2026-12-16 | streets, buildings, parks, water, street furniture | Open Database License (ODbL) 1.0 |
| Microsoft ML Buildings and TomTom, through Overture | some buildings and streets | ODbL 1.0, as marked in Overture |
| USGS lidar, through Overture | building heights | US public domain |
| City of New York addresses, through Overture | house numbers on the 20,338 doors | **to settle, see below** |
| Copernicus Sentinel-2, 12 August 2026 | how bright, warm or green each roof is | free to use and adapt, with a credit |

Sources: [ODbL](https://opendatacommons.org/licenses/odbl/1-0/), [OSM license FAQ](https://osmfoundation.org/wiki/Licence_and_Legal_FAQ), [OSM attribution guideline](https://osmfoundation.org/wiki/Attribution), [Overture attribution](https://docs.overturemaps.org/attribution), [Sentinel license](https://ewds.climate.copernicus.eu/licences/ec-sentinel).

## What it means

1. **Selling the game is allowed.** The OSM license covers commercial use and there is no fee.
2. **Credit is required.** The title screen, the big map and the Credits screen carry it. Keep them.
3. **The map database must be shared, not the game.** Everything in `data/` except the palette is treated here as a database derived from OpenStreetMap, so it is offered under the ODbL. Anyone who has the game may ask for it, and downloading it must be free. The scripts in `tools/mapgen/` rebuild it.
4. **Code, art, sound and the name RUSH are separate works.** On this reading they do not fall under the ODbL and stay the author's.
5. **Copy protection must not be the only way to the map.** If a release locks its files, an unlocked copy of `data/` has to be available at no extra cost. A public download link in the credits covers this and point 3.

## Before release

- [ ] Settle the house numbers. Overture marks the New York City address source as "LicenseRef-Proprietary", and NYC Open Data only points to the general NYC.gov terms, which were not clear about resale. Ask the city, or replace them with numbers the game makes up along each street. Nothing else depends on them.
- [ ] Put a public download of `data/` and `tools/mapgen/` online and add its address to the Credits screen.
- [x] Ship Godot's own license text and its bundled libraries' licenses. `tools/licenses.gd` writes the file and the builds include it.
