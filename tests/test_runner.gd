extends SceneTree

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
