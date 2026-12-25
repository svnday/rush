# RUSH technical spec (contract between the parts)

Godot 4.8, GDScript with static types, `gl_compatibility` renderer, 2D only. Everything is seen from straight above:
roofs only, never building fronts or side-drawn characters. Nobody dies. PC (Windows) first, for Steam. Single-player.

## Units and rendering
- 1 world unit = 1 art pixel. x grows east, y grows south. The world is Manhattan rotated so avenues run straight up and down.
- Angles: radians, clockwise on screen, 0 = facing right (+x). Sprite `name_K` with N steps is K = round(angle/TAU*N) mod N.
- The game renders at about 640x360 art pixels and is scaled up by a whole number (nearest neighbour). UI lives in the same pixel grid.
- Light: from the upper left. Shadows fall down-right, colour (16,12,30) with alpha, baked into sprites. Ink outline (26,20,36).

## Layout
    project.godot, export_presets.cfg
    game/            all GDScript and scenes
    assets/          generated art and sound (committed); data/ generated map (committed)
    tools/           python generators: mapgen/ (Overture data -> data/), art/, audio/
    tests/           headless tests:  godot --headless --script tests/run.gd
    docs/            PLAN.md, SPEC.md

## Sprites
Atlas = PNG + JSON `{"name":[x,y,w,h,ax,ay]}`; ax,ay = anchor inside the sprite, in pixels. Both atlases at most 4096x4096.
- `assets/player.png/.json`: `r{rider 0-3}_{road|trail}_{cube|big|hot|rack}_{step 0-1}_{angle 0-31}`; anchor = bike centre as in top.py (64,64 of the 128 canvas).
  `trailer_{0-31}` is separate (articulated): anchor = hitch point, body extends behind (-x at angle 0).
- `assets/sprites.png/.json`: everything else.
  - Riders, 2 steps x 32 angles: `rival{step}_{a}`, `rivalb{step}_{a}`, `rivalc{step}_{a}` (different box colours, never red), `ebike{step}_{a}` (fat e-bike, insulated blue bag).
  - Pedestrians, 16 angles, frames 0,1 walk, 2 shoved: `p{0-19}_{f}_{a}`. First 12 as in the prototype; add suits, phone zombies, headphones, elderly with cane, parent with stroller-like shapes that fit 40x40.
  - `cheer{0-3}_{f 0-1}_{a}` arms up. `march{0-3}_{f 0-1}_{a}` parade band (drum, horn, baton, flag). `protest{0-3}_{f}_{a}` with placards seen from above. `riot{0-3}_{f}_{a}` hooded, agitated. `reader_{a}` person holding an open newspaper.
  - `cop_{f}_{a}` traffic cop. `float{0-1}_{0-31}` parade floats, about 150x60.
  - Street characters, 16 angles, frames 0,1 (2 = shoved): `sprinter`, `king` (person pushing an overloaded shopping cart), `squeegee`, `mascot` (generic scruffy furry costume in orange/purple; must not resemble any existing character), `walker` (dog walker); dogs separately: `dog{0-2}_{f}_{0-15}`.
  - Vehicles, 32 angles: `taxi blue van red green suv cop_car bus truck` as `{name}_{a}`. Cars about 84x36, bus about 150x44, truck about 120x42. `{taxi,blue,suv}_door_{a}` same with the left (kerb-side when parked) door open.
  - Animals: `rat_{0-7}`, `pg_{0-7}`, `pf_{0-7}` as in the prototype.
  - Props without angle: `tower ac sky garden hatch tree0-tree3 bush hyd trash cart(umbrella) halal bench planter fountain statue rock0-rock2 dumpster newsbox subway(entrance seen from above) bikedock cone barrel sawhorse pothole0-1 steam0-3 manhole crate rubble0-1 coffee_spill0-1 bagel paper drain crane solar pool`.
  - Icons, 20x20, anchor 0,0: `i_{id}` for every id in the item list below, plus `i_heart i_bolt i_box i_clock i_tip i_star i_lock i_wrench i_cross i_bodega i_radio`.
- `assets/font.png/.fnt`: BMFont, 5x7 capitals from tools/art/font57.py plus matching lower case, digits and punctuation, line height 11, advance 6. `assets/fontbig.png/.fnt`: a bold display face about 14 px tall for titles.

## Item ids
gear: bell shove whistle bagel news coffee | evolved: airhorn subway trafficcop everything sunday bodega_special
parts: loudspeaker elbow hivis basket thermos narrow brakes helmet skitch
bike: knobby suspension reinforced slick | bag: bigbag hotbag rack trailer | one-off: sandwich

## Sounds (`assets/audio/*.wav`, 44.1 kHz mono 16-bit; music may be .ogg if an encoder exists, else .wav loop)
hit brush crash scrape pickup drop levelup evolve click deny horn1 horn2 horn_bus honk_far shove whistle airhorn coffee paper bagel squeak coo bark radio late siren_far crowd_loop riot_loop parade_loop city_loop skid pothole door bike_loop(quiet freewheel) heal cash map_open map_close
music_title music_shift1 music_shift2 (busier layer of the same tempo and key) music_rush
No sound that repeats constantly may be shrill: the player asked for the bell to be silent. There is no bell sound.

# Part 2: code contract

## Screen
Window stretch is off. World zoom = clamp(round(h/540*2)/2 * user zoom, 1, 6): about 540 art px from top to bottom. The UI lives on CanvasLayers whose
`scale` is `UI.scale_now()` = max(1, floor(h/360)), so UI code works in "UI pixels": 640x360 at 1080p, 640x360 at 720p. Size it from `UI.size()`, never from constants.
Nearest filtering everywhere. World layers: ground z0, shadow z1, roofs z2, actors z3+.

## Autoloads
- `Save` (game/save.gd): `data: Dictionary`, `flush()`, `bank`, `perk(id) -> int`, `settings: Dictionary` keys `music sfx zoom fullscreen shake map_pause shift_len`. File `user://rush.json`, written to a temp file then renamed; bad file -> backed up, defaults. Env `RUSH_SAVE` overrides the path (tests).
- `Sound` (game/sound.gd): `play(name, db := 0.0, vary := 0.06)`, `loop(name, on, db := 0.0)`, `music(name)` ("" stops, 1 s crossfade), `ui(name)`. Never errors on a missing name. Limits: the same sound at most every 60 ms; airhorn and whistle at most every 20 s.
- `UI` (game/ui.gd): `scale_now()`, `size()`, `font`, `big` (bitmap fonts), `icon(canvas, id, pos)`, `panel(canvas, rect)` (dark (32,27,46) with gold (206,166,96) 1 px border), `text(canvas, pos, string, color, big := false)`, `text_w(string, big)`. Colours CREAM fffaec, YEL ffdc5a, GRN 8ce296, RED ff8f7a, INK 1a1424.

## Classes
- `City` (game/city.gd): the map. `City.get_city()`; `terrain(x,y) -> int`, `clearance(x,y) -> float`, `edges`, `nodes`, `doors`, `edge_name(i)`, `nearest_edge(p) -> {e,s,off,d}`, `street_name(p)`, `address(door_i)`, `hood(p)`, `route(a,b,closed) -> PackedVector2Array`, `minimap: Texture2D` (1 px = 16 world px), `size`.
- `Items` (game/items.gd): static `GEAR PARTS BIKE BAG EVOLVE BLOCK_KEY` tables: id -> {name, max, desc:[...]}; `Items.title(id)`, `Items.desc(id, level)`, `Items.kind(id)`.
- `Run` (game/run.gd, Node2D): one shift. Created by Main with `Run.new()`, `run.setup(cfg)`; cfg `{length: seconds, hood: String, rider: 0-3, bike: "road"|"trail", perks: Dictionary, seed: int}`.
  State the UI reads each frame: `t length hp hp_max flow flow_need level tips done missed max_missed combo`, `pos: Vector2`, `heading: float`, `speed: float`,
  `gear: {id: level}`, `parts: {id: level}`, `bike: {id: 1}`, `bag: String`, `injuries: Array[String]` (ids `wrist ankle ribs head wheel`),
  `capacity: int`, `load_now: int`,
  `jobs: Array[Dictionary]` {id, food, shop, size, hot, stage:"pickup"|"drop", at: Vector2, to: Vector2, from_addr, to_addr, left, total, pay, late: bool},
  `calls: Array[Dictionary]` dispatch offers {same job fields, ttl, dist: px of street route, fits: bool},
  `offer: Array[String]` upgrade ids to choose from ([] = none), `offer_why: String`, `radio: {text, t}`,
  `closures: Array[Dictionary]` {kind:"party"|"parade"|"protest"|"riot", rect: Rect2, edges: PackedInt32Array, name, open: bool, left}, `services: Array` {kind:"bodega"|"clinic"|"shop", at}, `frozen: bool`.
  Calls: `accept(i)`, `decline(i)`, `take(i)` (upgrade), `reroll()` if `rerolls > 0`, `abandon()`. Signals: `ended(result: Dictionary)` {why, tips, done, missed, level, t, hits, near, best_combo, dist, gear, parts}, `offered`, `called`.
  `run.input_dir: Vector2` and `run.control = "bot"` let tests drive; otherwise Run reads actions `left right up down`.
- `Hud` (game/hud.gd, CanvasLayer): shift HUD, reads `run`. `BigMap` (game/bigmap.gd, CanvasLayer). `Menus` (game/menus.gd, CanvasLayer): title, shift setup, pause, settings, bike shop, results, upgrade choice.
- `Main` (game/main.gd, Main.tscn): owns Run + Hud + BigMap + Menus; `start_shift(cfg)`, `end_to_title()`.

## Input actions (project.godot): keyboard and gamepad
left right up down (WASD, arrows, left stick, d-pad), ok (Enter, Space, A), back (Esc, B), map (Tab, M, Y), pause (Esc, P, Start), call1 call2 call3 (1 2 3; on pad: X cycles calls, A accepts), decline (X key, LB), pick1..3 share 1 2 3.

## Tuning (Run uses these)
| | |
|---|---|
| Top speed road bike 228 px/s; trail bike 212 | terrain factor: road 1, bike 1.07, greenway 1.12, drive 1.1, walk .78, plaza .9, cobble .9, paved path .95; grass .5 (knobby .95), dirt trail .5 (knobby 1.02), lot .27 (knobby 1.05), rubble .2 (knobby .6, + reinforced 1.0) |
| Central Park grass and trails | closed to a road bike without knobbies: solid edge with the message NEED KNOBBY TIRES |
| Health 100; person head-on -4, wall -3, rival -6, door -8, pothole -2, car -12/-18, runner -5 | injury at each 25 lost |
| Flow only while carrying: riding .9/s (1.5 clean > 6 s), near person 1.7, near car 4, fast drop .6 x need | need 26 x 1.17^level x (length/1200)^.5 |
| Peds about 100 -> 200 in view by the end, x neighbourhood factor .5-1.4; cars 15 -> 30 | |
| Closures: first at 15 % of the shift, then every 100-160 s, at most 3 at once, last 150-240 s | riot only after 55 % |
