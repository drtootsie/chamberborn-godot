extends Node

const WeaponAspectsScript := preload("res://scripts/arsenal/weapon_aspects.gd")

signal run_started
signal score_changed(new_score: int)
signal loadout_changed

var game_title: String = "Chamberborn Godot"
var run_active: bool = false
var score: int = 0
var run_seed: int = 0

var equipped_aspect_id: String = "aspect_vanguard"
var equipped_keepsake_id: String = "keepsake_spent_casing"
var keepsake_rank: int = 1
var foundry_damage_level: int = 0

func start_new_run(seed_value: int = -1) -> void:
	run_seed = seed_value if seed_value >= 0 else randi()
	seed(run_seed)
	score = 0
	run_active = true
	run_started.emit()
	score_changed.emit(score)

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
