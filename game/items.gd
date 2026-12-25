class_name Items
## Everything the player can own. Pure data: the rules live in gear.gd and run.gd.

const GEAR := {
	"bell": {"name": "BELL", "max": 5, "desc": ["PEOPLE AHEAD STEP ASIDE", "REACHES FARTHER", "REACTS FASTER", "CLEARS A WIDER PATH", "PARTS A WHOLE CROWD"]},
	"shove": {"name": "SHOULDER CHECK", "max": 5, "desc": ["SHOVES ANYONE SQUEEZING YOU", "SHOVES FARTHER", "TWO AT A TIME", "SHOVES MORE OFTEN", "THREE AT A TIME"]},
	"whistle": {"name": "WHISTLE", "max": 5, "desc": ["CARS NEAR YOU STOP FOR A MOMENT", "REACHES FARTHER", "THEY STOP FOR LONGER", "WHISTLES MORE OFTEN", "WORKS HALF A BLOCK AWAY"]},
	"bagel": {"name": "BAGEL TOSS", "max": 5, "desc": ["A BAGEL TO THE BACK MOVES PEOPLE", "THROWS FASTER", "HITS A BIGGER GROUP", "TWO BAGELS", "THROWS NONSTOP"]},
	"news": {"name": "NEWSPAPER", "max": 5, "desc": ["READERS STOP AND LET YOU PASS", "MORE READERS", "PAPERS LAND MORE OFTEN", "THEY READ FOR LONGER", "THE WHOLE SIDEWALK READS"]},
	"coffee": {"name": "HOT COFFEE", "max": 5, "desc": ["SPILLS BEHIND YOU. RIVALS WIPE OUT", "BIGGER SPILLS", "SPILLS MORE OFTEN", "SPILLS LAST LONGER", "SPILLS ALMOST NONSTOP"]},
}
const EVOLVE := {
	"bell": {"id": "airhorn", "part": "loudspeaker"}, "shove": {"id": "subway", "part": "elbow"}, "whistle": {"id": "trafficcop", "part": "hivis"},
	"bagel": {"id": "everything", "part": "basket"}, "news": {"id": "sunday", "part": "basket"}, "coffee": {"id": "bodega_special", "part": "thermos"},
}
const EVOLVED := {
	"airhorn": {"name": "AIR HORN", "max": 1, "desc": ["EVERYONE CLEARS OUT, ALL AROUND YOU"]},
	"subway": {"name": "SUBWAY SHOVE", "max": 1, "desc": ["RUSH HOUR ELBOWS: THE CROWD BOUNCES OFF"]},
	"trafficcop": {"name": "TRAFFIC COP", "max": 1, "desc": ["CARS ALWAYS WAIT FOR YOU"]},
	"everything": {"name": "EVERYTHING BAGEL", "max": 1, "desc": ["SEEDS EVERYWHERE. THREE AT ONCE"]},
	"sunday": {"name": "SUNDAY EDITION", "max": 1, "desc": ["FIVE POUNDS OF PAPER. WHOLE BLOCKS READ"]},
	"bodega_special": {"name": "BODEGA SPECIAL", "max": 1, "desc": ["ENDLESS SPILLS, AND IT HEALS YOU"]},
}
const PARTS := {
	"loudspeaker": {"name": "LOUDSPEAKER", "max": 1, "desc": ["GEAR REACHES 15% FARTHER"]},
	"elbow": {"name": "ELBOW PADS", "max": 1, "desc": ["BRUSHING PEOPLE COSTS LESS SPEED"]},
	"hivis": {"name": "HI-VIS VEST", "max": 1, "desc": ["DRIVERS NOTICE YOU SOONER"]},
	"basket": {"name": "FRONT BASKET", "max": 1, "desc": ["THROWN GEAR IS READY SOONER"]},
	"thermos": {"name": "THERMOS", "max": 1, "desc": ["SLOWLY HEALS WHILE YOU RIDE"]},
	"narrow": {"name": "NARROW BARS", "max": 1, "desc": ["FIT THROUGH TIGHTER GAPS"]},
	"brakes": {"name": "DISC BRAKES", "max": 1, "desc": ["SHARPER TURNS, SHORTER STOPS"]},
	"helmet": {"name": "HELMET", "max": 1, "desc": ["FIRST CRASH OF EACH DELIVERY IS FREE"]},
	"skitch": {"name": "SKITCH GRIP", "max": 1, "desc": ["RIDE BEHIND A CAR FOR A TOW"]},
}
const BIKE := {
	"knobby": {"name": "KNOBBY TIRES", "max": 1, "not": "slick", "desc": ["OPENS LOTS, GRASS AND PARK TRAILS"]},
	"slick": {"name": "SLICK TIRES", "max": 1, "not": "knobby", "desc": ["FASTER ON PAVEMENT"]},
	"suspension": {"name": "SUSPENSION", "max": 1, "desc": ["POTHOLES AND ROUGH GROUND STOP HURTING"]},
	"reinforced": {"name": "REINFORCED WHEELS", "max": 1, "desc": ["NO BENT WHEEL. RIDE OVER RUBBLE"]},
}
const BAG := {
	"cube": {"name": "CUBE BAG", "max": 1, "cap": 2, "desc": ["HOLDS 2"]},
	"bigbag": {"name": "BIG BAG", "max": 1, "cap": 3, "desc": ["HOLDS 3. CARRY MORE ORDERS AT ONCE"]},
	"hotbag": {"name": "HOT BAG", "max": 1, "cap": 3, "desc": ["HOLDS 3. HOT FOOD PAYS 40% MORE"]},
	"rack": {"name": "CARGO RACK", "max": 1, "cap": 5, "desc": ["HOLDS 5. OPENS CATERING JOBS"]},
	"trailer": {"name": "TRAILER", "max": 1, "cap": 8, "desc": ["HOLDS 8. OPENS OVERSIZED LOADS"]},
}
const OTHER := {"sandwich": {"name": "EGG AND CHEESE", "max": 99, "desc": ["BACK TO WORK: +35 HEALTH"]}}
## Which gear (at level 3 with its part, or evolved) opens which kind of blocked street.
const BLOCK_KEY := {"party": "news", "parade": "whistle", "protest": "bell", "riot": "shove"}
const BLOCK_NAME := {"party": "BLOCK PARTY", "parade": "PARADE", "protest": "PROTEST", "riot": "RIOT"}
const INJURY := {
	"wrist": ["SORE WRIST", "SLOW STEERING"], "ankle": ["TWISTED ANKLE", "SLOW START"], "ribs": ["BRUISED RIBS", "WEAKER SHOVES"],
	"head": ["KNOCK TO THE HEAD", "BLURRY EDGES"], "wheel": ["BENT WHEEL", "PULLS TO ONE SIDE"],
}
## Bike shop: lasting improvements, price per level.
const PERKS := {
	"hp": {"name": "TOUGHER RIDER", "desc": "+10 HEALTH", "cost": [60, 120, 220, 360, 540]},
	"speed": {"name": "STRONGER LEGS", "desc": "+2% SPEED", "cost": [80, 160, 280, 440, 640]},
	"pay": {"name": "SMOOTH TALKER", "desc": "+8% TIPS", "cost": [70, 150, 260, 420, 620]},
	"flow": {"name": "IN THE ZONE", "desc": "+6% FLOW", "cost": [70, 150, 260, 420, 620]},
	"reroll": {"name": "PICKY EATER", "desc": "+1 NEW SET OF UPGRADES PER SHIFT", "cost": [100, 220, 400]},
	"bodega": {"name": "BODEGA REGULAR", "desc": "+10 HEALTH FROM BODEGAS", "cost": [50, 110, 200]},
	"choice": {"name": "FOURTH CHOICE", "desc": "PICK FROM 4 UPGRADES", "cost": [500]},
	"strike": {"name": "PATIENT BOSS", "desc": "ONE MORE MISSED ORDER ALLOWED", "cost": [450]},
}
const RIDERS := [
	{"name": "ACE", "desc": "GOOD AT EVERYTHING", "cost": 0},
	{"name": "DUKE", "desc": "TOUGH: +25 HEALTH, STARTS WITH SHOULDER CHECK", "cost": 250},
	{"name": "PIP", "desc": "QUICK: +5% SPEED, -15 HEALTH", "cost": 350},
	{"name": "SOL", "desc": "LUCKY: +15% FLOW, STARTS WITH NEWSPAPER", "cost": 450},
]
const BIKES := {"road": {"name": "ROAD BIKE", "desc": "FAST ON THE STREET", "cost": 0}, "trail": {"name": "TRAIL BIKE", "desc": "SLOWER, BUT PARKS AND LOTS ARE OPEN", "cost": 600}}
const STARTS := {"Midtown": 0, "West Village": 60, "East Village": 60, "Upper West Side": 100, "Harlem": 150, "Chinatown": 150, "Financial District": 200}

static func table(id: String) -> Dictionary:
	for t: Dictionary in [GEAR, EVOLVED, PARTS, BIKE, BAG, OTHER]:
		if t.has(id): return t[id]
	return {}
static func title(id: String) -> String: return table(id).get("name", id.to_upper())
static func desc(id: String, level: int) -> String:
	var d: Array = table(id).get("desc", [""]); return d[clampi(level - 1, 0, d.size() - 1)]
static func kind(id: String) -> String:
	if GEAR.has(id): return "gear"
	if EVOLVED.has(id): return "evolved"
	if PARTS.has(id): return "part"
	if BIKE.has(id): return "bike"
	if BAG.has(id): return "bag"
	return "other"
