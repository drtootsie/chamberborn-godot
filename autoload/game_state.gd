extends Node

const WeaponAspectsScript := preload("res://scripts/arsenal/weapon_aspects.gd")
const DungeonGeneratorScript := preload("res://scripts/dungeon/dungeon_generator.gd")
const BoonCatalogScript := preload("res://scripts/dungeon/boon_catalog.gd")

signal run_started
signal score_changed(new_score: int)
signal loadout_changed
signal boon_applied(boon_id: String)
signal player_stats_changed

var game_title: String = "Chamberborn Godot"
var run_active: bool = false
var score: int = 0
var run_seed: int = 0

var equipped_aspect_id: String = "aspect_vanguard"
var equipped_keepsake_id: String = "keepsake_spent_casing"
var keepsake_rank: int = 1
var foundry_damage_level: int = 0
var current_floor: int = 1
var dungeon_data: Dictionary = {}
var owned_boon_ids: Array[String] = []
var player_hp: int = 6
var player_max_hp: int = 6
var blanks: int = 2
var kills: int = 0

func start_new_run(seed_value: int = -1) -> void:
	run_seed = seed_value if seed_value >= 0 else randi()
	seed(run_seed)
	score = 0
	current_floor = 1
	owned_boon_ids = []
	dungeon_data = DungeonGeneratorScript.generate_floor(run_seed, current_floor, 8)
	kills = 0
	player_max_hp = 6
	player_hp = player_max_hp
	blanks = 2
	run_active = true
	run_started.emit()
	score_changed.emit(score)
	player_stats_changed.emit()

func add_score(delta: int) -> void:
	score += delta
	score_changed.emit(score)

func equip_aspect(aspect_id: String) -> void:
	equipped_aspect_id = aspect_id
	loadout_changed.emit()

func equip_keepsake(keepsake_id: String, rank: int = 1) -> void:
	equipped_keepsake_id = keepsake_id
	keepsake_rank = clampi(rank, 1, 3)
	loadout_changed.emit()

func upgrade_foundry_damage() -> void:
	foundry_damage_level += 1
	loadout_changed.emit()

func get_effective_weapon_stats() -> Dictionary:
	return WeaponAspectsScript.compute_effective_weapon_stats(
		equipped_aspect_id,
		equipped_keepsake_id,
		keepsake_rank,
		foundry_damage_level
	)

func apply_boon(boon_id: String) -> void:
	if not owned_boon_ids.has(boon_id):
		owned_boon_ids.append(boon_id)
		boon_applied.emit(boon_id)

func get_boon_stats() -> Dictionary:
	return BoonCatalogScript.compute_aggregate_stats(owned_boon_ids)

func register_kill(points: int = 100) -> void:
	kills += 1
	add_score(points)
	player_stats_changed.emit()
