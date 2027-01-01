extends RefCounted

const BOONS: Array[Dictionary] = [
	{
		"id": "pyre_cinder_rounds",
		"patron": "Pyre",
		"name": "Cinder Rounds",
		"description": "+20% weapon damage and shots ignite enemies.",
		"rarity": "Common",
		"is_duo": false,
		"requires": [],
		"mods": {"damage_mult": 0.20},
	},
	{
		"id": "pyre_blazing_dash",
		"patron": "Pyre",
		"name": "Blazing Dash",
		"description": "+15% move speed and scorched trail.",
		"rarity": "Common",
		"is_duo": false,
		"requires": [],
		"mods": {"move_speed_mult": 0.15},
	},
	{
		"id": "volt_overclock",
		"patron": "Volt",
		"name": "Overclocked Trigger",
		"description": "+25% fire rate.",
		"rarity": "Common",
		"is_duo": false,
		"requires": [],
		"mods": {"fire_rate_mult": 0.25},
	},
	{
		"id": "volt_static_core",
		"patron": "Volt",
		"name": "Static Core",
		"description": "+10% crit chance and +10% weapon damage.",
		"rarity": "Rare",
		"is_duo": false,
		"requires": [],
		"mods": {"crit_chance": 0.10, "damage_mult": 0.10},
	},
	{
		"id": "gale_tailwind",
		"patron": "Gale",
		"name": "Tailwind Reflex",
		"description": "+20% move speed and +10% crit chance.",
		"rarity": "Common",
		"is_duo": false,
		"requires": [],
		"mods": {"move_speed_mult": 0.20, "crit_chance": 0.10},
	},
	{
		"id": "gale_feather_mag",
		"patron": "Gale",
		"name": "Featherweight Mag",
		"description": "+15% fire rate and faster reloads.",
		"rarity": "Common",
		"is_duo": false,
		"requires": [],
		"mods": {"fire_rate_mult": 0.15},
	},
	{
		"id": "vesper_blood_chalice",
		"patron": "Vesper",
		"name": "Crimson Chalice",
		"description": "+2 Max HP.",
		"rarity": "Common",
		"is_duo": false,
		"requires": [],
		"mods": {"max_hp_bonus": 2},
	},
	{
		"id": "vesper_night_fang",
		"patron": "Vesper",
		"name": "Night Fang",
		"description": "+15% weapon damage.",
		"rarity": "Rare",
		"is_duo": false,
		"requires": [],
		"mods": {"damage_mult": 0.15},
	},
	# Duo Synergies
	{
		"id": "duo_arc_furnace",
		"patron": "Duo",
		"name": "Arc Furnace",
		"description": "Duo (Pyre + Volt): Ignited foes arc chain lightning (+25% damage).",
		"rarity": "Duo",
		"is_duo": true,
		"requires": ["Pyre", "Volt"],
		"mods": {"damage_mult": 0.25, "chain_lightning": true},
	},
	{
		"id": "duo_tempest_step",
		"patron": "Duo",
		"name": "Tempest Step",
		"description": "Duo (Volt + Gale): Dodge roll emits shockwave (+20% crit).",
		"rarity": "Duo",
		"is_duo": true,
		"requires": ["Volt", "Gale"],
		"mods": {"crit_chance": 0.20, "dash_shockwave": true},
	},
	{
		"id": "duo_cinder_feast",
		"patron": "Duo",
		"name": "Cinder Feast",
		"description": "Duo (Pyre + Vesper): Burning kills restore 1 HP.",
		"rarity": "Duo",
		"is_duo": true,
		"requires": ["Pyre", "Vesper"],
		"mods": {"burn_lifesteal": true, "max_hp_bonus": 1},
	},
	{
		"id": "duo_crimson_gale",
		"patron": "Duo",
		"name": "Crimson Gale",
		"description": "Duo (Gale + Vesper): +15% move speed and +15% fire rate.",
		"rarity": "Duo",
		"is_duo": true,
		"requires": ["Gale", "Vesper"],
		"mods": {"move_speed_mult": 0.15, "fire_rate_mult": 0.15},
	},
]

static func get_boon_by_id(boon_id: String) -> Dictionary:
	for b: Dictionary in BOONS:
		if str(b.get("id", "")) == boon_id:
			return b
	return {}

static func get_owned_patrons(owned_boon_ids: Array[String]) -> Array[String]:
	var patrons: Array[String] = []
	for bid: String in owned_boon_ids:
		var b: Dictionary = get_boon_by_id(bid)
		var p: String = str(b.get("patron", ""))
		if p != "" and p != "Duo" and not patrons.has(p):
			patrons.append(p)
	return patrons

static func get_eligible_duos(owned_boon_ids: Array[String]) -> Array[Dictionary]:
	var owned_patrons: Array[String] = get_owned_patrons(owned_boon_ids)
	var eligible: Array[Dictionary] = []
	for b: Dictionary in BOONS:
		if not bool(b.get("is_duo", false)):
			continue
		var bid: String = str(b.get("id", ""))
		if owned_boon_ids.has(bid):
			continue
		var reqs: Array = b.get("requires", []) as Array
		var has_all: bool = not reqs.is_empty()
		for r: Variant in reqs:
			if not owned_patrons.has(str(r)):
				has_all = false
				break
		if has_all:
			eligible.append(b)
	return eligible

static func roll_boon_choices(patron: String, owned_boon_ids: Array[String], rng: RandomNumberGenerator, count: int = 3) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	var duos: Array[Dictionary] = get_eligible_duos(owned_boon_ids)
	for d: Dictionary in duos:
		if choices.size() >= count:
			break
		choices.append(d)

	var patron_pool: Array[Dictionary] = []
	var fallback_pool: Array[Dictionary] = []
	for b: Dictionary in BOONS:
		if bool(b.get("is_duo", false)):
			continue
		var bid: String = str(b.get("id", ""))
		if owned_boon_ids.has(bid):
			continue
		if str(b.get("patron", "")) == patron:
			patron_pool.append(b)
		else:
			fallback_pool.append(b)

	_shuffle_pool(patron_pool, rng)
	_shuffle_pool(fallback_pool, rng)

	for b: Dictionary in patron_pool:
		if choices.size() >= count:
			break
		choices.append(b)
	for b: Dictionary in fallback_pool:
		if choices.size() >= count:
			break
		choices.append(b)

	return choices

static func _shuffle_pool(pool: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Dictionary = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

static func compute_aggregate_stats(owned_boon_ids: Array[String]) -> Dictionary:
	var stats: Dictionary = {
		"damage_mult": 1.0,
		"fire_rate_mult": 1.0,
		"move_speed_mult": 1.0,
		"crit_chance": 0.0,
		"max_hp_bonus": 0,
		"chain_lightning": false,
		"dash_shockwave": false,
		"burn_lifesteal": false,
		"active_duos": [],
	}
	var active_duos: Array[String] = []
	for bid: String in owned_boon_ids:
		var b: Dictionary = get_boon_by_id(bid)
		if b.is_empty():
			continue
		if bool(b.get("is_duo", false)):
			active_duos.append(str(b.get("name", bid)))
		var mods: Dictionary = b.get("mods", {}) as Dictionary
		stats["damage_mult"] = float(stats["damage_mult"]) + float(mods.get("damage_mult", 0.0))
		stats["fire_rate_mult"] = float(stats["fire_rate_mult"]) + float(mods.get("fire_rate_mult", 0.0))
		stats["move_speed_mult"] = float(stats["move_speed_mult"]) + float(mods.get("move_speed_mult", 0.0))
		stats["crit_chance"] = float(stats["crit_chance"]) + float(mods.get("crit_chance", 0.0))
		stats["max_hp_bonus"] = int(stats["max_hp_bonus"]) + int(mods.get("max_hp_bonus", 0))
		if bool(mods.get("chain_lightning", false)):
			stats["chain_lightning"] = true
		if bool(mods.get("dash_shockwave", false)):
			stats["dash_shockwave"] = true
		if bool(mods.get("burn_lifesteal", false)):
			stats["burn_lifesteal"] = true
	stats["active_duos"] = active_duos
	return stats
