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
