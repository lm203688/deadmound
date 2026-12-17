extends RefCounted
## Persistent meta progression for Dead Mound (pure rules + JSON save).

const Data = preload("res://scripts/dead_mound_data.gd")
const DEFAULT_SAVE_PATH := "user://dead_mound_save.json"

var save_path := DEFAULT_SAVE_PATH
var shards := 0
var talent_ranks: Dictionary = {}
var unlocked_characters: Array = ["ash_keeper"]
var runs := 0
var victories := 0
var best_time := 0.0
var best_kills := 0
var last_character := "ash_keeper"
var last_arena := "dead_mound"
var best_depth := 0
var seen_onboarding := false
const DEFAULT_SETTINGS := {
	"reduce_motion": false,
	"high_contrast": false,
	"large_hud": false,
	"haptics": true,
	"sound_on": true,
}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()


func _init() -> void:
	for b in Data.TALENT_BRANCHES:
		talent_ranks[b["id"]] = 0


func endless_unlocked() -> bool:
	return victories >= 1


func get_setting(key: String) -> bool:
	if not DEFAULT_SETTINGS.has(key):
		return false
	return bool(settings.get(key, DEFAULT_SETTINGS[key]))


func set_setting(key: String, value: bool) -> bool:
	if not DEFAULT_SETTINGS.has(key):
		return false
	settings[key] = value
	save()
	return true


func mark_onboarding_seen() -> void:
	seen_onboarding = true
	save()


func talent_rank(branch_id: String) -> int:
	return int(talent_ranks.get(branch_id, 0))


func total_talent_rank() -> int:
	var n := 0
	for b in Data.TALENT_BRANCHES:
		n += talent_rank(b["id"])
	return n


func next_talent_cost(branch_id: String) -> int:
	var r: int = talent_rank(branch_id)
	if r >= Data.TALENT_RANKS:
		return -1
	return Data.talent_cost(r)


func buy_talent(branch_id: String) -> bool:
	if Data.talent_branch_by_id(branch_id).is_empty():
		return false
	var r: int = talent_rank(branch_id)
	if r >= Data.TALENT_RANKS:
		return false
	var cost: int = Data.talent_cost(r)
	if shards < cost:
		return false
	shards -= cost
	talent_ranks[branch_id] = r + 1
	save()
	return true


func bonuses() -> Dictionary:
	var out := {"damage": 0.0, "speed": 0.0, "area": 0.0, "hp": 0.0, "magnet": 0.0, "shards": 0.0}
	for b in Data.TALENT_BRANCHES:
		var r: int = talent_rank(b["id"])
		var key: String = str(b["effect"])
		out[key] = float(out.get(key, 0.0)) + float(b["per_rank"]) * float(r)
	return out


func is_char_unlocked(id: String) -> bool:
	return unlocked_characters.has(id)


func unlock_character(id: String) -> bool:
	if not Data.CHARACTERS.has(id):
		return false
	if is_char_unlocked(id):
		return false
	var cost: int = int(Data.CHARACTERS[id]["cost"])
	if shards < cost:
		return false
	shards -= cost
	unlocked_characters.append(id)
	save()
	return true


func arena_unlocked(id: String) -> bool:
	if not Data.ARENAS.has(id):
		return false
	return victories >= int(Data.ARENAS[id]["unlock_wins"])


func unlocked_arena_count() -> int:
	var n := 0
	for aid in Data.ARENA_ORDER:
		if arena_unlocked(aid):
			n += 1
	return n


func record_run(win: bool, run_time: float, shards_gain: int, kills: int, character_id: String, arena_id: String = "dead_mound", deep_layer: int = 0) -> void:
	runs += 1
	if deep_layer > best_depth:
		best_depth = deep_layer
	if win:
		victories += 1
	shards += max(0, shards_gain)
	if run_time > best_time:
		best_time = run_time
	if kills > best_kills:
		best_kills = kills
	if Data.CHARACTERS.has(character_id):
		last_character = character_id
	if Data.ARENAS.has(arena_id) and arena_unlocked(arena_id):
		last_arena = arena_id
	save()


func to_dict() -> Dictionary:
	return {
		"version": Data.SAVE_VERSION,
		"shards": shards,
		"talents": talent_ranks.duplicate(),
		"unlocked_characters": unlocked_characters.duplicate(),
		"runs": runs,
		"victories": victories,
		"best_time": best_time,
		"best_kills": best_kills,
		"last_character": last_character,
		"last_arena": last_arena,
		"best_depth": best_depth,
		"seen_onboarding": seen_onboarding,
		"settings": settings.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	shards = max(0, int(data.get("shards", 0)))
	for b in Data.TALENT_BRANCHES:
		var r: int = clampi(int(data.get("talents", {}).get(b["id"], 0)), 0, Data.TALENT_RANKS)
		talent_ranks[b["id"]] = r
	unlocked_characters = ["ash_keeper"]
	var saved_chars: Variant = data.get("unlocked_characters", [])
	if typeof(saved_chars) == TYPE_ARRAY:
		for cid in saved_chars:
			if Data.CHARACTERS.has(str(cid)) and not unlocked_characters.has(str(cid)):
				unlocked_characters.append(str(cid))
	runs = max(0, int(data.get("runs", 0)))
	victories = max(0, int(data.get("victories", 0)))
	best_time = max(0.0, float(data.get("best_time", 0.0)))
	best_kills = max(0, int(data.get("best_kills", 0)))
	var lc: String = str(data.get("last_character", "ash_keeper"))
	last_character = lc if is_char_unlocked(lc) else "ash_keeper"
	var la: String = str(data.get("last_arena", "dead_mound"))
	last_arena = la if arena_unlocked(la) else "dead_mound"
	best_depth = max(0, int(data.get("best_depth", 0)))
	seen_onboarding = bool(data.get("seen_onboarding", false))
	settings = DEFAULT_SETTINGS.duplicate()
	var saved_settings: Variant = data.get("settings", {})
	if typeof(saved_settings) == TYPE_DICTIONARY:
		for k in DEFAULT_SETTINGS.keys():
			if saved_settings.has(k):
				settings[k] = bool(saved_settings[k])


func save() -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "  "))
	f.close()
	return true


func load_save() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	from_dict(parsed)
	return true


func reset() -> void:
	shards = 0
	for b in Data.TALENT_BRANCHES:
		talent_ranks[b["id"]] = 0
	unlocked_characters = ["ash_keeper"]
	runs = 0
	victories = 0
	best_time = 0.0
	best_kills = 0
	last_character = "ash_keeper"
	last_arena = "dead_mound"
	best_depth = 0
	seen_onboarding = false
	settings = DEFAULT_SETTINGS.duplicate()
	save()