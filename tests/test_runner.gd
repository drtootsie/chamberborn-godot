extends SceneTree

const WeaponAspectsScript := preload("res://scripts/arsenal/weapon_aspects.gd")
const KeepsakeCatalogScript := preload("res://scripts/arsenal/keepsake_catalog.gd")
const BiomeBossScript := preload("res://scripts/arsenal/biome_boss.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_foundry_view_instantiates",
		"test_weapon_aspects_and_foundry_stats",
		"test_keepsake_equip_and_rank_scaling",
		"test_biome_boss_multi_phase_transitions",
	]:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)

func test_autoloads() -> bool:
	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	assert_true(gs != null, "GameState autoload present")
	assert_true(am != null, "AudioManager autoload present")
	gs.start_new_run(42)
	assert_true(gs.run_active and gs.run_seed == 42, "GameState start_new_run works")
	return true

func test_input_actions() -> bool:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "action_primary", "action_secondary", "action_special", "action_turbo", "pause"]:
		assert_true(InputMap.has_action(action), "InputMap has %s" % action)
	return true

func test_main_scene_instantiates() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert_true(packed != null, "main.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null, "main.tscn instantiates")
	inst.queue_free()
	return true

func test_foundry_view_instantiates() -> bool:
	var packed := load("res://scenes/foundry_view.tscn") as PackedScene
	assert_true(packed != null, "foundry_view.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null, "foundry_view.tscn instantiates")
	inst.queue_free()
	return true

func test_weapon_aspects_and_foundry_stats() -> bool:
	var aspects: Array[Dictionary] = WeaponAspectsScript.list_aspects()
	assert_true(aspects.size() == 6, "Catalog has 6 weapon aspects across 3 weapons")

	var slug: Dictionary = WeaponAspectsScript.get_aspect("aspect_slug")
	assert_true(int(slug.get("pierce", 0)) == 2, "Slug aspect has pierce=2")

	var gs := root.get_node("GameState")
	gs.equip_aspect("aspect_ricochet")
	gs.equip_keepsake("keepsake_spent_casing", 1)
	gs.upgrade_foundry_damage() # +10%
	var stats: Dictionary = gs.get_effective_weapon_stats()
	# Base 12.5 * (1.0 + 0.10 foundry + 0.15 keepsake) = 15.625
	assert_true(absf(float(stats.get("damage", 0.0)) - 15.625) < 0.01, "Foundry + Keepsake stack onto Aspect damage")
	assert_true(int(stats.get("bounces", 0)) == 1, "Ricochet aspect preserves bounce count")
	return true

func test_keepsake_equip_and_rank_scaling() -> bool:
	var r1: Dictionary = KeepsakeCatalogScript.get_keepsake("keepsake_iron_heart", 1)
	var r3: Dictionary = KeepsakeCatalogScript.get_keepsake("keepsake_iron_heart", 3)
	var mods1: Dictionary = r1.get("mods", {}) as Dictionary
	var mods3: Dictionary = r3.get("mods", {}) as Dictionary
	assert_true(int(mods1.get("max_hp_bonus", 0)) == 1, "Rank 1 Iron Heart gives +1 Max HP")
	assert_true(int(mods3.get("max_hp_bonus", 0)) == 3 and int(mods3.get("bonus_blanks", 0)) == 2, "Rank 3 Iron Heart scales to +3 HP, +2 Blanks")
	return true

func test_biome_boss_multi_phase_transitions() -> bool:
	var boss: CharacterBody2D = BiomeBossScript.new()
	root.add_child(boss)
	boss.call("configure_biome", "foundry")
	assert_true(int(boss.get("current_phase")) == 1, "Boss starts in Phase 1")
	assert_true(str(boss.get("active_pattern")) == "radial_burst", "Phase 1 uses radial_burst")

	# 120 max HP -> <= 65% (78 HP) triggers Phase 2
	boss.call("apply_damage", 45) # HP = 75
	assert_true(int(boss.get("current_phase")) == 2, "Boss transitions to Phase 2 below 65% HP")
	assert_true(str(boss.get("active_pattern")) == "spiral_barrage", "Phase 2 uses spiral_barrage")

	# <= 30% (36 HP) triggers Phase 3
	boss.call("apply_damage", 40) # HP = 35
	assert_true(int(boss.get("current_phase")) == 3, "Boss transitions to Phase 3 below 30% HP")
	assert_true(str(boss.get("active_pattern")) == "enraged_crossfire", "Phase 3 uses enraged_crossfire")

	boss.queue_free()
	return true
