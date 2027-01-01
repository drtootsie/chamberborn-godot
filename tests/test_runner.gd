extends SceneTree

const WeaponAspectsScript := preload("res://scripts/arsenal/weapon_aspects.gd")
const KeepsakeCatalogScript := preload("res://scripts/arsenal/keepsake_catalog.gd")
const BiomeBossScript := preload("res://scripts/arsenal/biome_boss.gd")
const DungeonGeneratorScript := preload("res://scripts/dungeon/dungeon_generator.gd")
const BoonCatalogScript := preload("res://scripts/dungeon/boon_catalog.gd")
const VfxManagerScript := preload("res://scripts/combat/vfx_manager.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")
const PlayerControllerScript := preload("res://scripts/combat/player_controller.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_arena_scene_instantiates",
		"test_twin_stick_aiming_and_firing",
		"test_dodge_roll_iframes",
		"test_active_reload_success_and_fail",
		"test_blank_clears_enemy_bullets_and_blood_vfx",
		"test_dungeon_view_instantiates",
		"test_dungeon_generation_deterministic_and_connected",
		"test_dungeon_door_traversal_and_room_types",
		"test_patron_boon_draft_and_stats",
		"test_duo_synergy_unlock_and_aggregation",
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
	for action: String in [
		"move_left", "move_right", "move_up", "move_down",
		"aim_left", "aim_right", "aim_up", "aim_down",
		"action_primary", "action_secondary", "action_special", "action_turbo", "pause"
	]:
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

func test_arena_scene_instantiates() -> bool:
	var packed := load("res://scenes/arena.tscn") as PackedScene
	assert_true(packed != null, "arena.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null and inst.player != null, "arena.tscn instantiates with player")
	inst.queue_free()
	return true

func test_twin_stick_aiming_and_firing() -> bool:
	var container := Node2D.new()
	var vfx: Node2D = VfxManagerScript.new()
	var player: CharacterBody2D = PlayerControllerScript.new()
	player.projectile_container = container
	player.vfx_manager = vfx
	root.add_child(container)
	root.add_child(vfx)
	root.add_child(player)

	player.set_aim_angle_radians(PI * 0.75)
	var expected_dir := Vector2.RIGHT.rotated(PI * 0.75).normalized()
	assert_true(player.aim_direction.distance_to(expected_dir) < 0.001, "360-degree aim sets exact vector")

	var proj: Area2D = player.try_fire()
	assert_true(proj != null, "Player fires projectile")
	assert_true(proj.velocity.normalized().distance_to(expected_dir) < 0.001, "Projectile travels along 360-degree aim")
	assert_true(vfx.get_active_particle_count() >= 2, "Firing spawns muzzle flash and brass casing VFX")

	player.queue_free()
	vfx.queue_free()
	container.queue_free()
	return true

func test_dodge_roll_iframes() -> bool:
	var player: CharacterBody2D = PlayerControllerScript.new()
	root.add_child(player)

	var started: bool = player.start_dodge_roll(Vector2.UP)
	assert_true(started and player.is_rolling, "Dodge roll starts")
	assert_true(player.is_invulnerable(), "Player has i-frames during dodge roll")
	var blocked: bool = player.take_damage(1)
	assert_true(not blocked and player.hp == player.max_hp, "Damage blocked during dodge i-frames")

	# Advance past iframe_duration
	player._update_timers(0.32)
	assert_true(not player.is_invulnerable(), "i-frames expire after iframe_duration")
	var took_hit: bool = player.take_damage(1)
	assert_true(took_hit and player.hp == player.max_hp - 1, "Damage applies after i-frames expire")

	player.queue_free()
	return true

func test_active_reload_success_and_fail() -> bool:
	var player: CharacterBody2D = PlayerControllerScript.new()
	root.add_child(player)
	player.ammo = 2

	var res_start: String = player.try_reload_or_active()
	assert_true(res_start == "started" and player.is_reloading, "Reload starts when mag not full")

	# Advance into active zone [0.45, 0.65] -> 0.55 * 1.2 = 0.66s
	player._update_timers(0.66)
	var res_active: String = player.try_reload_or_active()
	assert_true(res_active == "active_success", "Active reload succeeds in sweet spot")
	assert_true(not player.is_reloading and player.ammo == player.mag_size, "Active reload refills mag immediately")
	assert_true(player.active_buff_timer > 0.0, "Active reload grants damage/fire-rate buff")

	# Now test missed active reload
	player.ammo = 1
	player.active_buff_timer = 0.0
	player.try_reload_or_active()
	player._update_timers(0.15) # progress ~0.125 (too early)
	var res_fail: String = player.try_reload_or_active()
	assert_true(res_fail == "active_fail" and player.is_reloading, "Early active reload fails and continues reloading")

	player.queue_free()
	return true

func test_blank_clears_enemy_bullets_and_blood_vfx() -> bool:
	var vfx: Node2D = VfxManagerScript.new()
	var player: CharacterBody2D = PlayerControllerScript.new()
	player.vfx_manager = vfx
	root.add_child(vfx)
	root.add_child(player)

	var enemy_proj: Area2D = ProjectileScript.new()
	enemy_proj.setup(Vector2(100.0, 0.0), Vector2.LEFT * 100.0, 1, true, vfx)
	root.add_child(enemy_proj)

	var cleared: int = player.trigger_blank()
	assert_true(cleared == 1, "Blank clears nearby enemy projectile")
	assert_true(vfx.get_active_ring_count() == 1, "Blank spawns shockwave ring VFX")

	vfx.spawn_blood_splatter(Vector2(50.0, 50.0), Vector2.RIGHT, 8)
	assert_true(vfx.get_active_particle_count() >= 8, "Blood splatter VFX spawns particles")

	player.queue_free()
	vfx.queue_free()
	return true
