extends SceneTree

const DungeonGeneratorScript := preload("res://scripts/dungeon/dungeon_generator.gd")
const BoonCatalogScript := preload("res://scripts/dungeon/boon_catalog.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_dungeon_view_instantiates",
		"test_dungeon_generation_deterministic_and_connected",
		"test_dungeon_door_traversal_and_room_types",
		"test_patron_boon_draft_and_stats",
		"test_duo_synergy_unlock_and_aggregation",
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

func test_dungeon_view_instantiates() -> bool:
	var packed := load("res://scenes/dungeon_view.tscn") as PackedScene
	assert_true(packed != null, "dungeon_view.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null, "dungeon_view.tscn instantiates")
	inst.queue_free()
	return true

func test_dungeon_generation_deterministic_and_connected() -> bool:
	var floor_a: Dictionary = DungeonGeneratorScript.generate_floor(777, 1, 8)
	var floor_b: Dictionary = DungeonGeneratorScript.generate_floor(777, 1, 8)
	var chambers_a: Array = floor_a.get("chambers", []) as Array
	var chambers_b: Array = floor_b.get("chambers", []) as Array
	assert_true(chambers_a.size() == 8 and chambers_b.size() == 8, "Generates exact chamber count")

	var first_a: Dictionary = chambers_a[0] as Dictionary
	var first_b: Dictionary = chambers_b[0] as Dictionary
	assert_true(str(first_a.get("type", "")) == "start", "Chamber 0 is start")
	assert_true((first_a.get("doors", {}) as Dictionary).size() == (first_b.get("doors", {}) as Dictionary).size(), "Seeded generation is deterministic")

	var has_boss: bool = false
	var has_boon: bool = false
	for c: Variant in chambers_a:
		var cd: Dictionary = c as Dictionary
		var t: String = str(cd.get("type", ""))
		if t == "boss":
			has_boss = true
		elif t == "boon":
			has_boon = true
		assert_true((cd.get("doors", {}) as Dictionary).size() >= 1, "Every chamber has at least 1 door")
	assert_true(has_boss and has_boon, "Floor includes both boss and boon chambers")
	return true

func test_dungeon_door_traversal_and_room_types() -> bool:
	var floor_data: Dictionary = DungeonGeneratorScript.generate_floor(99, 1, 6)
	var start_chamber: Dictionary = DungeonGeneratorScript.get_chamber(floor_data, 0)
	var doors: Dictionary = start_chamber.get("doors", {}) as Dictionary
	assert_true(doors.size() >= 1, "Start chamber has door")

	var first_dir: String = str(doors.keys()[0])
	var target_id: int = int(doors[first_dir])
	var moved_id: int = DungeonGeneratorScript.move_through_door(floor_data, first_dir)
	assert_true(moved_id == target_id, "Moving through unlocked door enters adjacent chamber")

	# New chamber is uncleared, so moving again should be blocked
	var next_chamber: Dictionary = DungeonGeneratorScript.get_chamber(floor_data, moved_id)
	var next_doors: Dictionary = next_chamber.get("doors", {}) as Dictionary
	var some_dir: String = str(next_doors.keys()[0])
	var blocked_id: int = DungeonGeneratorScript.move_through_door(floor_data, some_dir)
	assert_true(blocked_id == moved_id, "Cannot exit uncleared chamber")

	DungeonGeneratorScript.mark_current_cleared(floor_data)
	var after_clear_id: int = DungeonGeneratorScript.move_through_door(floor_data, some_dir)
	assert_true(after_clear_id == int(next_doors[some_dir]), "Can exit after clearing chamber")
	return true

func test_patron_boon_draft_and_stats() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var owned: Array[String] = []
	var choices: Array[Dictionary] = BoonCatalogScript.roll_boon_choices("Pyre", owned, rng, 3)
	assert_true(choices.size() == 3, "Boon draft rolls 3 choices")
	assert_true(str((choices[0] as Dictionary).get("patron", "")) == "Pyre", "First choice matches chamber patron")

	var gs := root.get_node("GameState")
	gs.start_new_run(123)
	gs.apply_boon("pyre_cinder_rounds")
	gs.apply_boon("volt_overclock")
	var stats: Dictionary = gs.get_boon_stats()
	assert_true(absf(float(stats.get("damage_mult", 1.0)) - 1.20) < 0.001, "Pyre boon adds +20% damage")
	assert_true(absf(float(stats.get("fire_rate_mult", 1.0)) - 1.25) < 0.001, "Volt boon adds +25% fire rate")
	return true

func test_duo_synergy_unlock_and_aggregation() -> bool:
	var owned: Array[String] = ["pyre_cinder_rounds", "volt_overclock"]
	var duos: Array[Dictionary] = BoonCatalogScript.get_eligible_duos(owned)
	assert_true(duos.size() == 1 and str(duos[0].get("id", "")) == "duo_arc_furnace", "Pyre + Volt unlocks Arc Furnace duo")

	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var choices: Array[Dictionary] = BoonCatalogScript.roll_boon_choices("Pyre", owned, rng, 3)
	assert_true(bool(choices[0].get("is_duo", false)), "Eligible Duo Synergy appears in boon draft")

	owned.append("duo_arc_furnace")
	var stats: Dictionary = BoonCatalogScript.compute_aggregate_stats(owned)
	assert_true(bool(stats.get("chain_lightning", false)), "Duo Arc Furnace enables chain_lightning")
	assert_true((stats.get("active_duos", []) as Array).has("Arc Furnace"), "Active duos lists Arc Furnace")
	return true
