# RUSH: feature and map plan

RUSH is a top-down, single-player bike messenger game set in Manhattan from 125th Street down. You survive a shift instead of a horde: nobody dies, you push through the crowd, avoid what you can, and pick a route from the map. It is built in Godot 4.8 for PC and is meant for Steam.

## The rules every feature must respect

1. Nobody and nothing is killed. People get pushed aside and carry on.
2. Hitting someone or something slows you, costs health, or both. Lost health turns into injuries.
3. The view is straight overhead: roofs only, no building fronts or side-drawn people.
4. The player always reads as a delivery rider: red RUSH box, order ticket, a customer waiting at the door.
5. Traffic and pedestrians obey the stoplights. Anyone in the road has a reason to be there.
6. The bell is silent, and nothing shrill repeats.
7. No arrows and no route line. The map shows where you are and where the job is; the route is your decision.
8. Some streets are truly blocked. You go around unless you hold the one upgrade that opens that kind of block.

## The map

The whole island below 125th Street is generated from real map data: 5,820 street pieces, 2,801 junctions, 36,000 buildings, 20,000 real house numbers, every park, and the real Central Park loop and footpaths.

| Choice | Decision | Why |
|---|---|---|
| Scale | 5 pixels per metre everywhere | The island keeps its true shape, so real knowledge of the city works. The full length takes about 5 minutes to ride. |
| Streets | Drawn wider than life, with sidewalks | A bike, two car lanes and a crowd need room to miss each other. Real buildings are fitted to the blocks that remain. |
| Directions | Real one-way streets and real two-way avenues | Traffic flow becomes something to learn. Riding against it is allowed and risky. |
| Bike lanes | One on every one-way avenue and most cross streets | The fast, safe line, and the place where vans, doors and pedestrians get in your way. |
| Riverside paths | Car-free greenways: the Hudson below 57th Street and the East River below Delancey, joined to the crosstown streets | Long but clean: a real choice against a direct, crowded avenue. |
| Central Park | Real loop drive for road bikes; footpaths are dirt trails for a trail bike | A road bike cannot ride the grass or the trails at all, so it crosses only at 72nd and 102nd, or goes around. Knobby tires or the shop's trail bike open everything. The four sunken cross-town roads are left out for this reason. |
| Lots | 343 cut-through lots in the middle of blocks | Fast with knobby tires, very slow without. Marked on the map. |
| Left out | FDR Drive, bridges, tunnels, Roosevelt Island | Bikes are not allowed or they lead off the map. |

Neighborhoods differ in crowds, traffic and who you meet:

| Area | Feels like |
|---|---|
| Harlem and the Upper West and East Sides | Wide avenues, lighter crowds, dog walkers, park shortcuts |
| Midtown and Times Square | The heaviest crowds and traffic, costumed mascots, parades, best tips |
| Chelsea, Gramercy, East Village | Mixed traffic, block parties, food pickups |
| West Village | Crooked streets where the map matters most |
| SoHo, Chinatown, Lower East Side | Narrow lanes, delivery vans, carts, very dense sidewalks |
| Civic Center and Financial District | Tight canyons, suits, protests, few straight lines |

## One shift

1. Start at your home neighborhood with a bike, a cube bag and an empty phone.
2. Dispatch offers two or three jobs. Each shows pickup, drop-off, size, pay and time. Take one, or several if they fit your bag.
3. Read the map, ride to the pickup, then to the door. Clocks start at pickup.
4. Clean, fast riding and near misses fill the Flow bar. A full bar gives a choice of one upgrade from three.
5. A fast delivery opens a package that can hold a rarer upgrade.
6. The city gets busier through the shift, streets get blocked, and rush hour ends it.
7. A shift lasts 20 minutes (5 and 10 minute shifts are also offered). It ends early after three missed deadlines or when health runs out.
8. Tips go in the bank for the bike shop.

**Fair clocks.** A deadline is worked out from the actual street route through every stop you already hold, avoiding blocked streets, at a pace well below top speed, plus 15 seconds for each extra job. A closure on your way adds time. A late order still pays half, and you can take at most one strike every 30 seconds.

**No farming.** Riding fills the Flow bar only while you carry an order, and dispatch offers expire after about 20 seconds.

**The map screen.** Opening it pauses the shift. A setting turns the pause off for people who want the pressure.

## Upgrades

Four gear slots and six part slots; the bike and the bag have their own slots, so they never compete with parts. Gear has five levels. **Level 3 plus the matching part opens that gear's kind of blocked street.** Level 5 plus the part becomes the evolved form, from a fast-delivery package. Upgrades you already own, and the parts that match them, are offered more often, and shorter shifts fill the Flow bar faster.

| Gear | What it does | Matching part | Evolves into | Opens at level 3 with its part |
|---|---|---|---|---|
| Bell (silent) | Clears people in front of you | Loudspeaker | Air Horn | Protest |
| Shoulder Check | Shoves whoever is squeezing you | Elbow pads | Subway Shove | Riot |
| Whistle | Stops cars around you | Hi-vis vest | Traffic Cop | Parade |
| Bagel Toss | Thrown at people, rats and rivals to move them | Front basket | Everything Bagel | |
| Newspaper | Readers stop and stay out of your way | Front basket | Sunday Edition | Block party |
| Hot Coffee | Spill behind you that rivals slide on | Thermos | Bodega Special (also heals) | |

| Other parts | Effect |
|---|---|
| Narrow bars | Fit through tighter gaps |
| Disc brakes | Sharper turns, shorter stops |
| Helmet | The first crash of each delivery is free |
| Skitch grip | Hold a vehicle's bumper for a tow |

| Bike | Effect | Trade-off |
|---|---|---|
| Knobby tires | Fast on lots, grass and dirt | Slightly slower on pavement; not with slicks |
| Suspension | Potholes, curbs and trails stop hurting | Slightly slower acceleration |
| Reinforced wheels | No bent wheel, rubble is rideable | |
| Slick tires | Faster on pavement | Worse off it; not with knobbies |

| Bag | Holds | New work | Trade-off |
|---|---|---|---|
| Cube (start) | 2 | Small packages, single meals | |
| Big bag | 3 | More orders at once | Slightly wider |
| Hot bag | 3 | Hot food pays more and cools slower | |
| Cargo rack | 5 | Catering | Slower turning |
| Trailer | 8 | Oversized loads, the best pay (never sent to the narrowest lanes) | Wide, long, catches corners |

## Trouble

| Kind | What it does |
|---|---|
| Pedestrians | Walk the sidewalk, cross with the light, sometimes wander along a bike lane. Brushing past costs speed, a head-on hit costs health. |
| Traffic | Taxis, vans, trucks and buses follow lanes and lights and brake for you if they can. A car hit is a crash. |
| Double-parked vans, opening doors | Block the bike lane. A door flashes before it opens. |
| Potholes, rubble, steam | Jolt or slow you; steam hides what is behind it. |
| Rival couriers and e-bikes | Race you down the lane, shove you, can be shoved or slipped up. |
| The Sprinter | Runs across the road at full tilt, always with a shout first. |
| Cart King | Pushes a huge shopping cart along the bike lane, slowly. |
| Squeegee guy | Works stopped cars at red lights and steps out between them. |
| Knockoff Mascot | Pulls in a crowd around Times Square and follows you for a tip. |
| Dog walker | Leashes stretch across the path. |

**Injuries** each change how you ride: sore wrist (slow steering), twisted ankle (slow start), bruised ribs (shoves are weaker), knock to the head (screen edges blur), bent wheel (pulls to one side). Bodegas restore health. Clinics and bike shops fix an injury.

**Blocked streets.** Each closes a whole area, because closing a few blocks of a grid costs a rider almost nothing. Each comes with a radio warning, appears on the map, never starts near you, and never cuts you off from any pickup or drop-off you hold.

| Block | What closes | Opened by |
|---|---|---|
| Block party | About two avenues by six streets in a residential area | Newspaper 3 + basket, or Sunday Edition |
| Parade | A long stretch of an avenue, including the streets that cross it | Whistle 3 + hi-vis vest, or Traffic Cop |
| Protest | About three avenues by ten streets, downtown or Midtown | Bell 3 + loudspeaker, or Air Horn |
| Riot | The same size, late in the shift, anywhere | Shoulder Check 3 + elbow pads, or Subway Shove |

## Between shifts

Tips buy lasting improvements (health, starting speed, better pay, a fourth choice when upgrading, one more missed order), four riders with different strengths, a trail bike, and new starting neighborhoods. Progress saves by itself. Settings cover sound, zoom, full screen, screen shake and the map pause. Keyboard and gamepad both work everywhere.

## Build order

| Step | Done when |
|---|---|
| 1. Map | The real island can be ridden end to end with correct collisions |
| 2. Riding, traffic, crowds, lights | A test rider crosses the map in traffic without errors |
| 3. Jobs, clocks, bag sizes | Test riders complete deliveries in every neighborhood |
| 4. Gear, evolutions, injuries | Every upgrade has a test showing its effect |
| 5. Blocked streets, characters, rivals | Each block stops a rider without the right upgrade and lets one through with it |
| 6. Map, menus, shop, saving | Every screen works with keyboard and gamepad; a save survives a restart |
| 7. Whole shifts | Test riders finish many full shifts at 60 frames a second with no errors |
| 8. Release build | A Windows build made from the repo; Steam features once there is a Steam app ID |

## Risks

- **A shift can feel long or flat.** Test riders measure deliveries, hits and upgrades per minute; people still need to say whether it is fun.
- **The city is big.** Jobs stay within a comfortable distance early on and stretch as the shift goes on.
- **No arrows can mean getting lost.** Street signs at each corner, names painted on the road, the street name on screen and real house numbers carry the navigation.
- **The view must be long enough to react.** The camera shows about 540 art pixels from top to bottom and looks ahead in the direction you ride.
- **Sound has only been checked by measurement**, not by ear.
- **Map credit is required** and stays on the title screen: Map data © OpenStreetMap contributors, Overture Maps Foundation.
