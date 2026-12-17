extends RefCounted
## Static design data for "Hidden Ones: Dead Mound" (G01, Survivor-like).
## Pure data: arenas, weapons, evolutions, passives, enemies/bosses, characters,
## talents and the eight-minute timeline.

const TITLE := "THE HIDDEN ONES: DEAD MOUND"
const BASE_SIZE := Vector2(360, 640)
const WORLD_SIZE := Vector2(720, 1280)
const RUN_DURATION := 480.0
const BOSS_TIME := 420.0
const SURGE_TIMES := [120.0, 240.0, 360.0]
# Three bosses per run; the last one (watcher) is the final boss.
const BOSS_SCHEDULE := [
	{"time": 150.0, "type": "warden"},
	{"time": 315.0, "type": "choir"},
	{"time": 420.0, "type": "watcher"},
]
const ECHO_CLEAR_MAX := 40
const MAX_ENEMIES := 220
const MAX_WEAPON_SLOTS := 5
const MAX_PASSIVE_LEVEL := 5
const PLAYER_RADIUS := 8.0
const SAVE_VERSION := 3
# Endless Night ("Deep Descent"): after the first night, each felled Watcher starts a deeper layer.
const DEEP_BOSS_OFFSETS := [45.0, 120.0, 180.0]
const DEEP_LAYER_HP_MULT := 1.35
const DEEP_LAYER_DAMAGE_MULT := 1.18
const DEEP_LAYER_SHARDS := 10.0
const DEEP_SURGE_PERIOD := 120.0

# Accent: dead-mound orange over ash neutrals.
const C := {
	"ink": Color("0a0907"),
	"soot": Color("15120e"),
	"ash0": Color("1c1915"),
	"ash1": Color("2a241d"),
	"ash2": Color("3d342a"),
	"ash3": Color("5a4c3c"),
	"brick0": Color("4a2a1c"),
	"brick1": Color("7a3f26"),
	"ember": Color("f0843c"),
	"ember_hot": Color("ffd08a"),
	"cream": Color("f2e3c6"),
	"muted": Color("b7a48c"),
	"teal": Color("6fb3ae"),
	"danger": Color("d9533f"),
}

# Four arena variants, unlocked by career victories (0 / 1 / 2 / 3 wins).
const ARENA_ORDER := ["dead_mound", "brick_kiln", "drowned_gate", "hollow_crown"]
const ARENAS := {
	"dead_mound": {
		"name": "The Dead Mound",
		"desc": "The first mound. Plain ash, honest echoes.",
		"unlock_wins": 0,
		"enemy_speed": 1.0, "enemy_hp": 1.0, "enemy_damage": 1.0,
		"echo_mult": 1.0, "shard_mult": 1.0,
	},
	"brick_kiln": {
		"name": "The Brick Kiln",
		"desc": "Kiln vents glow underfoot. Enemies move faster; shards flow warmer.",
		"unlock_wins": 1,
		"enemy_speed": 1.08, "enemy_hp": 1.0, "enemy_damage": 1.0,
		"echo_mult": 1.0, "shard_mult": 1.15,
	},
	"drowned_gate": {
		"name": "The Drowned Gate",
		"desc": "Black water remembers. Embers pull harder; the dead are tougher.",
		"unlock_wins": 2,
		"enemy_speed": 1.0, "enemy_hp": 1.10, "enemy_damage": 1.0,
		"echo_mult": 1.15, "shard_mult": 1.15,
	},
	"hollow_crown": {
		"name": "The Hollow Crown",
		"desc": "Columns of a forgotten court. Everything hits harder; shards fall rich.",
		"unlock_wins": 3,
		"enemy_speed": 1.05, "enemy_hp": 1.05, "enemy_damage": 1.10,
		"echo_mult": 1.0, "shard_mult": 1.30,
	},
}

const CHARACTERS := {
	"ash_keeper": {
		"name": "Ash Keeper",
		"desc": "Balanced. Starts with Ember Dart.",
		"hp": 100.0, "speed": 92.0, "damage_mult": 1.0, "area_mult": 1.0, "magnet": 38.0,
		"start_weapon": "ember_dart", "cost": 0,
	},
	"brickwright": {
		"name": "Brickwright",
		"desc": "Tougher, heavier hits, slower. Starts with Brick Burst.",
		"hp": 130.0, "speed": 82.0, "damage_mult": 1.15, "area_mult": 1.12, "magnet": 34.0,
		"start_weapon": "brick_burst", "cost": 80,
	},
	"bell_dancer": {
		"name": "Bell Dancer",
		"desc": "Fragile and quick, wider pull. Starts with Ash Ring.",
		"hp": 92.0, "speed": 108.0, "damage_mult": 0.95, "area_mult": 1.0, "magnet": 54.0,
		"start_weapon": "ash_ring", "cost": 160,
	},
	"glass_monk": {
		"name": "Glass Monk",
		"desc": "Chains lightning through crowds. Starts with Spark Chain.",
		"hp": 98.0, "speed": 86.0, "damage_mult": 1.05, "area_mult": 1.05, "magnet": 40.0,
		"start_weapon": "spark_chain", "cost": 240,
	},
	"tide_bearer": {
		"name": "Tide Bearer",
		"desc": "Throws returning axes, pulls far. Starts with Cinder Axe.",
		"hp": 112.0, "speed": 88.0, "damage_mult": 1.0, "area_mult": 1.1, "magnet": 52.0,
		"start_weapon": "cinder_axe", "cost": 320,
	},
	"cinder_acolyte": {
		"name": "Cinder Acolyte",
		"desc": "Fragile, fierce, fires all around. Starts with Shard Volley.",
		"hp": 80.0, "speed": 112.0, "damage_mult": 1.22, "area_mult": 1.0, "magnet": 40.0,
		"start_weapon": "shard_volley", "cost": 400,
	},
}

const WEAPONS := {
	"ember_dart": {
		"name": "Ember Dart",
		"kind": "projectile",
		"desc": "Looses burning darts at the nearest echo.",
		"cooldown": 0.78, "damage": 13.0, "count": 1, "speed": 265.0, "radius": 4.0, "pierce": 0, "spread": 0.0,
		"per_level": {"cooldown": -0.06, "damage": 4.5, "count_at": {3: 1, 5: 1}, "pierce_at": {4: 1}},
		"evolve": "sun_lance", "evolve_passive": "heat", "evolve_level": 2,
	},
	"ash_ring": {
		"name": "Ash Ring",
		"kind": "orbit",
		"desc": "Cinders circle you, scorching what they touch.",
		"cooldown": 0.0, "damage": 10.0, "count": 2, "radius": 11.0, "orbit_radius": 22.0, "orbit_speed": 2.4,
		"per_level": {"damage": 4.0, "count_at": {2: 1, 4: 1}, "radius": 0.6, "orbit_speed": 0.22},
		"evolve": "ash_halo", "evolve_passive": "ash", "evolve_level": 2,
	},
	"brick_burst": {
		"name": "Brick Burst",
		"kind": "nova",
		"desc": "A ring of scorched bricks bursts outward.",
		"cooldown": 2.8, "damage": 16.0, "radius": 52.0,
		"per_level": {"cooldown": -0.22, "damage": 5.5, "radius": 7.0},
		"evolve": "kiln_quake", "evolve_passive": "stride", "evolve_level": 2,
	},
	"kiln_beam": {
		"name": "Kiln Beam",
		"kind": "beam",
		"desc": "A searing line cuts through everything in its path.",
		"cooldown": 2.3, "damage": 26.0, "radius": 8.0, "length": 250.0,
		"per_level": {"cooldown": -0.2, "damage": 7.0, "length": 30.0, "radius": 1.0},
		"evolve": "cinder_crown", "evolve_passive": "heat", "evolve_level": 2,
	},
	"spark_chain": {
		"name": "Spark Chain",
		"kind": "chain",
		"desc": "Lightning leaps between nearby echoes.",
		"cooldown": 1.75, "damage": 18.0, "count": 4, "range": 165.0, "radius": 5.0,
		"per_level": {"cooldown": -0.15, "damage": 6.0, "count_at": {3: 1, 5: 2}, "range": 14.0},
		"evolve": "storm_loom", "evolve_passive": "heat", "evolve_level": 2,
	},
	"cinder_axe": {
		"name": "Cinder Axe",
		"kind": "boomerang",
		"desc": "A thrown kiln axe sweeps out and returns.",
		"cooldown": 2.2, "damage": 28.0, "count": 1, "speed": 260.0, "radius": 11.0, "range": 170.0, "return_time": 0.6,
		"per_level": {"cooldown": -0.18, "damage": 9.0, "count_at": {4: 1}, "radius": 1.5},
		"evolve": "ruin_wheel", "evolve_passive": "grit", "evolve_level": 2,
	},
	"shard_volley": {
		"name": "Shard Volley",
		"kind": "radial",
		"desc": "A ring of shards flies in every direction.",
		"cooldown": 2.0, "damage": 12.0, "count": 10, "speed": 200.0, "radius": 3.2, "pierce": 1,
		"per_level": {"cooldown": -0.16, "damage": 4.5, "count_at": {3: 2, 5: 2}, "radius": 0.5},
		"evolve": "nova_choir", "evolve_passive": "tide", "evolve_level": 2,
	},
	# Evolved weapons (not offered raw; replace their base weapon in the same slot).
	"sun_lance": {
		"name": "Sun Lance",
		"kind": "projectile",
		"desc": "Evolved. Three piercing lances that burst on impact.",
		"cooldown": 0.34, "damage": 30.0, "count": 3, "speed": 340.0, "radius": 6.0, "pierce": 3, "spread": 0.18,
		"blast_radius": 24.0, "blast_damage": 14.0,
		"per_level": {},
		"evolved": true,
	},
	"ash_halo": {
		"name": "Ash Halo",
		"kind": "orbit",
		"desc": "Evolved. Five heavy cinders orbit far and burn hard.",
		"cooldown": 0.0, "damage": 26.0, "count": 5, "radius": 14.0, "orbit_radius": 28.0, "orbit_speed": 2.8,
		"per_level": {},
		"evolved": true,
	},
	"kiln_quake": {
		"name": "Kiln Quake",
		"kind": "nova",
		"desc": "Evolved. A huge expanding shockwave of kiln heat.",
		"cooldown": 2.6, "damage": 42.0, "radius": 86.0,
		"per_level": {},
		"evolved": true,
	},
	"cinder_crown": {
		"name": "Cinder Crown",
		"kind": "beam",
		"desc": "Evolved. A wide, long beam that pierces everything.",
		"cooldown": 1.7, "damage": 58.0, "radius": 15.0, "length": 380.0,
		"per_level": {},
		"evolved": true,
	},
	"storm_loom": {
		"name": "Storm Loom",
		"kind": "chain",
		"desc": "Evolved. Lightning webs through seven echoes at a time.",
		"cooldown": 1.25, "damage": 42.0, "count": 7, "range": 210.0, "radius": 6.5,
		"per_level": {},
		"evolved": true,
	},
	"ruin_wheel": {
		"name": "Ruin Wheel",
		"kind": "boomerang",
		"desc": "Evolved. Three heavy wheels scythe out and back.",
		"cooldown": 1.9, "damage": 54.0, "count": 3, "speed": 290.0, "radius": 14.0, "range": 210.0, "return_time": 0.65,
		"per_level": {},
		"evolved": true,
	},
	"nova_choir": {
		"name": "Nova Choir",
		"kind": "radial",
		"desc": "Evolved. Sixteen piercing shards answer every beat.",
		"cooldown": 1.35, "damage": 30.0, "count": 16, "speed": 240.0, "radius": 5.0, "pierce": 3,
		"per_level": {},
		"evolved": true,
	},
}

const PASSIVES := {
	"heat": {"name": "Heat", "desc": "+12% damage per level.", "max": 5},
	"ash": {"name": "Ash", "desc": "+10% area per level.", "max": 5},
	"stride": {"name": "Stride", "desc": "+6% speed and +14 pickup range per level.", "max": 5},
	"vitality": {"name": "Vitality", "desc": "+18 max health and heal 18 per level.", "max": 5},
	"grit": {"name": "Grit", "desc": "-6% damage taken per level.", "max": 5},
	"tide": {"name": "Tide", "desc": "+12% Echo gain per level.", "max": 5},
}

const ENEMIES := {
	"shade": {"name": "Shade", "hp": 14.0, "speed": 34.0, "damage": 6.0, "radius": 7.0, "xp": 1, "echo": 1},
	"runner": {"name": "Runner", "hp": 9.0, "speed": 58.0, "damage": 5.0, "radius": 5.0, "xp": 1, "echo": 1},
	"brute": {"name": "Brute", "hp": 60.0, "speed": 24.0, "damage": 12.0, "radius": 11.0, "xp": 3, "echo": 3},
	"warden": {
		"name": "The Kiln Warden", "hp": 340.0, "speed": 30.0, "damage": 12.0, "radius": 17.0,
		"xp": 12, "echo": 8, "boss": true, "boss_rank": 1,
		"skill": "charge", "skill_cd": 5.2, "skill_power": 130.0,
	},
	"choir": {
		"name": "The Hollow Choir", "hp": 480.0, "speed": 22.0, "damage": 13.0, "radius": 18.0,
		"xp": 16, "echo": 9, "boss": true, "boss_rank": 2,
		"skill": "volley", "skill_cd": 3.4, "skill_power": 105.0,
	},
	"watcher": {
		"name": "The Watcher", "hp": 900.0, "speed": 26.0, "damage": 16.0, "radius": 20.0,
		"xp": 20, "echo": 10, "boss": true, "boss_rank": 3,
		"skill": "aimed", "skill_cd": 4.2, "skill_power": 120.0,
	},
}

const TALENT_BRANCHES := [
	{"id": "might", "name": "Might", "desc": "+4% damage per rank", "effect": "damage", "per_rank": 0.04},
	{"id": "haste", "name": "Haste", "desc": "+2% move speed per rank", "effect": "speed", "per_rank": 0.02},
	{"id": "reach", "name": "Reach", "desc": "+4% area per rank", "effect": "area", "per_rank": 0.04},
	{"id": "vigor", "name": "Vigor", "desc": "+6 max health per rank", "effect": "hp", "per_rank": 6.0},
	{"id": "pull", "name": "Pull", "desc": "+5 pickup range per rank", "effect": "magnet", "per_rank": 5.0},
	{"id": "fortune", "name": "Fortune", "desc": "+5% shards earned per rank", "effect": "shards", "per_rank": 0.05},
]
const TALENT_RANKS := 10


static func rng_seed_hash(text: String) -> int:
	## FNV-1a 64-bit, folded into a positive 31-bit-ish seed for RandomNumberGenerator.
	var h: int = 1469598103934665603
	for i in range(text.length()):
		h = h ^ text.unicode_at(i)
		h = (h * 1099511628211) & 0x7fffffffffffffff
	return h & 0x7fffffff


static func daily_seed(date_text: String = "") -> int:
	var d: String = date_text
	if d == "":
		var dt := Time.get_date_dict_from_system(true)
		d = "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]
	return rng_seed_hash("DEADMOUND" + d)


static func talent_cost(rank: int) -> int:
	## Cost to buy the next rank (rank is how many already owned, 0-based).
	return 10 + rank * 8 + (rank / 3) * 6


static func talent_branch_by_id(id: String) -> Dictionary:
	for b in TALENT_BRANCHES:
		if b["id"] == id:
			return b
	return {}


static func character_by_id(id: String) -> Dictionary:
	return CHARACTERS.get(id, CHARACTERS["ash_keeper"])


static func weapon_by_id(id: String) -> Dictionary:
	return WEAPONS.get(id, {})


static func arena_by_id(id: String) -> Dictionary:
	var aid: String = id if ARENAS.has(id) else "dead_mound"
	var a: Dictionary = ARENAS[aid].duplicate(true)
	a["id"] = aid
	return a


static func weapon_at_level(id: String, level: int) -> Dictionary:
	## Resolve a weapon's stats at a given level (1-based).
	var base: Dictionary = WEAPONS.get(id, {}).duplicate(true)
	if base.is_empty():
		return {}
	var lv: int = max(1, level)
	var per: Dictionary = base.get("per_level", {})
	for k in per.keys():
		var v: Variant = per[k]
		if k.ends_with("_at"):
			continue
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			base[k] = float(base.get(k, 0.0)) + float(v) * float(lv - 1)
	# integer count additions keyed by level
	var cat: Dictionary = per.get("count_at", {})
	for lvl_key in cat.keys():
		if lv >= int(lvl_key):
			base["count"] = int(base.get("count", 1)) + int(cat[lvl_key])
	var pat: Dictionary = per.get("pierce_at", {})
	for lvl_key in pat.keys():
		if lv >= int(lvl_key):
			base["pierce"] = int(base.get("pierce", 0)) + int(pat[lvl_key])
	base["level"] = lv
	return base


static func level_threshold(level: int) -> int:
	## Echoes needed to go from `level` to `level + 1` (level starts at 1).
	return 7 + (level - 1) * 5


static func spawn_interval(t: float) -> float:
	var base := 1.15 - (t / RUN_DURATION) * 0.72
	if t < 20.0:
		base = 1.35 - t * 0.01
	return max(0.32, base)


static func enemy_hp_mult(t: float) -> float:
	return 1.0 + (t / 60.0) * 0.13 + pow(t / 120.0, 1.35) * 0.05


static func enemy_damage_mult(t: float) -> float:
	return 1.0 + (t / 60.0) * 0.03


static func surge_active(t: float) -> bool:
	for st in SURGE_TIMES:
		if t >= st and t < st + 12.0:
			return true
	if t >= 480.0:
		return fmod(t - 480.0, DEEP_SURGE_PERIOD) < 12.0
	return false