extends RefCounted

const KEEPSAKES: Array[Dictionary] = [
	{
		"id": "keepsake_spent_casing",
		"name": "Spent Brass Casing",
		"description": "Increases weapon damage per rank.",
		"ranks": [
			{"damage_mult": 0.15},
			{"damage_mult": 0.25},
			{"damage_mult": 0.35},
		],
	},
	{
		"id": "keepsake_cracked_hourglass",
		"name": "Cracked Hourglass",
		"description": "Increases fire rate and reload speed per rank.",
		"ranks": [
			{"fire_rate_mult": 0.12},
			{"fire_rate_mult": 0.20},
			{"fire_rate_mult": 0.28},
		],
	},
	{
		"id": "keepsake_iron_heart",
		"name": "Foundry Iron Heart",
		"description": "Grants bonus Max HP and starting Blanks.",
		"ranks": [
			{"max_hp_bonus": 1, "bonus_blanks": 1},
			{"max_hp_bonus": 2, "bonus_blanks": 1},
			{"max_hp_bonus": 3, "bonus_blanks": 2},
		],
	},
	{
		"id": "keepsake_gilded_die",
		"name": "Gilded Chamber Die",
		"description": "Increases critical hit chance per rank.",
		"ranks": [
			{"crit_chance": 0.10},
			{"crit_chance": 0.18},
			{"crit_chance": 0.25},
		],
	},
]

static func list_keepsakes() -> Array[Dictionary]:
	return KEEPSAKES.duplicate(true)

static func get_keepsake(keepsake_id: String, rank: int = 1) -> Dictionary:
	var clamped_rank: int = clampi(rank, 1, 3)
	for k: Dictionary in KEEPSAKES:
		if str(k.get("id", "")) == keepsake_id:
			var ranks: Array = k.get("ranks", []) as Array
			var mods: Dictionary = ranks[clamped_rank - 1] as Dictionary if clamped_rank - 1 < ranks.size() else {}
			return {
				"id": str(k.get("id", "")),
				"name": str(k.get("name", "")),
				"description": str(k.get("description", "")),
				"rank": clamped_rank,
				"mods": mods.duplicate(true),
			}
	return {
		"id": "",
		"name": "None",
		"description": "",
		"rank": 1,
		"mods": {},
	}
