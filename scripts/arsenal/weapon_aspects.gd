extends RefCounted

const ASPECTS: Array[Dictionary] = [
	{
		"id": "aspect_vanguard",
		"weapon": "Chamber Pistol",
		"name": "Aspect of Vanguard",
		"description": "Balanced sidearm with crisp active-reload cadence.",
		"damage": 10.0,
		"fire_interval": 0.16,
		"mag_size": 8,
		"pellets": 1,
		"spread": 0.04,
		"bounces": 0,
		"pierce": 0,
	},
	{
		"id": "aspect_ricochet",
		"weapon": "Chamber Pistol",
		"name": "Aspect of Ricochet",
		"description": "Heavy brass rounds that bounce once off chamber walls.",
		"damage": 12.5,
		"fire_interval": 0.22,
		"mag_size": 6,
		"pellets": 1,
		"spread": 0.02,
		"bounces": 1,
		"pierce": 0,
	},
	{
		"id": "aspect_breacher",
		"weapon": "Foundry Shotgun",
		"name": "Aspect of the Breacher",
		"description": "5-pellet close-quarters blast.",
		"damage": 6.5,
		"fire_interval": 0.48,
		"mag_size": 4,
		"pellets": 5,
		"spread": 0.35,
		"bounces": 0,
		"pierce": 0,
	},
	{
		"id": "aspect_slug",
		"weapon": "Foundry Shotgun",
		"name": "Aspect of the Slug",
		"description": "Fires a single armor-piercing foundry slug.",
		"damage": 24.0,
		"fire_interval": 0.55,
		"mag_size": 3,
		"pellets": 1,
		"spread": 0.01,
		"bounces": 0,
		"pierce": 2,
	},
	{
		"id": "aspect_overdrive",
		"weapon": "Voltaic Carbine",
		"name": "Aspect of Overdrive",
		"description": "Rapid-fire voltaic bursts.",
		"damage": 8.5,
		"fire_interval": 0.09,
		"mag_size": 12,
		"pellets": 1,
		"spread": 0.06,
		"bounces": 0,
		"pierce": 0,
	},
	{
		"id": "aspect_railbeam",
		"weapon": "Voltaic Carbine",
		"name": "Aspect of the Railbeam",
		"description": "Pinpoint high-velocity beam piercing 3 foes.",
		"damage": 21.0,
		"fire_interval": 0.40,
		"mag_size": 4,
		"pellets": 1,
		"spread": 0.0,
		"bounces": 0,
		"pierce": 3,
	},
]

const KeepsakeCatalogScript := preload("res://scripts/arsenal/keepsake_catalog.gd")

static func list_aspects() -> Array[Dictionary]:
	return ASPECTS.duplicate(true)

static func get_aspect(aspect_id: String) -> Dictionary:
	for a: Dictionary in ASPECTS:
		if str(a.get("id", "")) == aspect_id:
			return a.duplicate(true)
	return ASPECTS[0].duplicate(true)

static func compute_effective_weapon_stats(aspect_id: String, keepsake_id: String, keepsake_rank: int = 1, foundry_damage_level: int = 0) -> Dictionary:
	var base: Dictionary = get_aspect(aspect_id)
	var ks: Dictionary = KeepsakeCatalogScript.get_keepsake(keepsake_id, keepsake_rank)
	var ks_mods: Dictionary = ks.get("mods", {}) as Dictionary

	var dmg_mult: float = 1.0 + float(foundry_damage_level) * 0.10 + float(ks_mods.get("damage_mult", 0.0))
	var rate_mult: float = 1.0 + float(ks_mods.get("fire_rate_mult", 0.0))

	return {
		"aspect_id": str(base.get("id", "")),
		"name": str(base.get("name", "")),
		"weapon": str(base.get("weapon", "")),
		"damage": float(base.get("damage", 10.0)) * dmg_mult,
		"fire_interval": float(base.get("fire_interval", 0.16)) / maxf(0.5, rate_mult),
		"mag_size": int(base.get("mag_size", 8)),
		"pellets": int(base.get("pellets", 1)),
		"bounces": int(base.get("bounces", 0)),
		"pierce": int(base.get("pierce", 0)),
		"crit_chance": float(ks_mods.get("crit_chance", 0.0)),
		"max_hp_bonus": int(ks_mods.get("max_hp_bonus", 0)),
		"bonus_blanks": int(ks_mods.get("bonus_blanks", 0)),
	}
