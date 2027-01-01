extends CharacterBody2D

const ProjectileScript := preload("res://scripts/combat/projectile.gd")

signal fired(projectile: Area2D)
signal dodge_started(direction: Vector2)
signal reload_started
signal active_reload_succeeded
signal active_reload_failed
signal reload_completed
signal blank_triggered(origin: Vector2, radius: float)
signal damaged(amount: int, remaining_hp: int)
signal died

@export var move_speed: float = 260.0
@export var roll_speed: float = 540.0
@export var roll_duration: float = 0.36
@export var iframe_duration: float = 0.28
@export var roll_cooldown: float = 0.16
@export var fire_interval: float = 0.16
@export var bullet_speed: float = 680.0
@export var mag_size: int = 8
@export var reload_duration: float = 1.2
@export var active_zone_start: float = 0.45
@export var active_zone_end: float = 0.65
@export var blank_radius: float = 540.0

var aim_direction: Vector2 = Vector2.RIGHT
var ammo: int = 8
var blanks: int = 2
var hp: int = 6
var max_hp: int = 6

var is_rolling: bool = false
var _roll_timer: float = 0.0
var _roll_cooldown_timer: float = 0.0
var _roll_dir: Vector2 = Vector2.RIGHT
var _post_hit_iframes: float = 0.0

var is_reloading: bool = false
var _reload_timer: float = 0.0
var _active_attempt_used: bool = false
var active_buff_timer: float = 0.0
var _fire_cooldown: float = 0.0

var projectile_container: Node = null
var vfx_manager: Node2D = null

func _ready() -> void:
	ammo = mag_size
	add_to_group("player")
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_handle_aim_input()

	if is_rolling:
		velocity = _roll_dir * roll_speed
	else:
		var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = move_vec * move_speed
		if move_vec.length() > 0.2 and Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").length() <= 0.15:
			aim_direction = move_vec.normalized()

	move_and_slide()

	if Input.is_action_just_pressed("action_secondary"):
		var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		start_dodge_roll(move_vec)

	if Input.is_action_just_pressed("action_special"):
		trigger_blank()

	if Input.is_action_just_pressed("action_turbo"):
		try_reload_or_active()

	if Input.is_action_pressed("action_primary"):
		try_fire()

	queue_redraw()

func _update_timers(delta: float) -> void:
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _roll_cooldown_timer > 0.0:
		_roll_cooldown_timer = maxf(0.0, _roll_cooldown_timer - delta)
	if _post_hit_iframes > 0.0:
		_post_hit_iframes = maxf(0.0, _post_hit_iframes - delta)
	if active_buff_timer > 0.0:
		active_buff_timer = maxf(0.0, active_buff_timer - delta)

	if is_rolling:
		_roll_timer += delta
		if _roll_timer >= roll_duration:
			is_rolling = false
			_roll_timer = 0.0
			_roll_cooldown_timer = roll_cooldown

	if is_reloading:
		_reload_timer += delta
		if _reload_timer >= reload_duration:
			_finish_reload()

func _handle_aim_input() -> void:
	var raw_aim: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if raw_aim.length() > 0.15:
		aim_direction = raw_aim.normalized()

func set_aim_angle_radians(angle: float) -> void:
	aim_direction = Vector2.RIGHT.rotated(angle).normalized()

func is_invulnerable() -> bool:
	if is_rolling and _roll_timer <= iframe_duration:
		return true
	return _post_hit_iframes > 0.0

func start_dodge_roll(dir: Vector2 = Vector2.ZERO) -> bool:
	if is_rolling or _roll_cooldown_timer > 0.0:
		return false
	var chosen: Vector2 = dir.normalized() if dir.length() > 0.1 else aim_direction.normalized()
	if chosen == Vector2.ZERO:
		chosen = Vector2.RIGHT
	_roll_dir = chosen
	is_rolling = true
	_roll_timer = 0.0
	_play_cue("play_dodge")
	dodge_started.emit(_roll_dir)
	return true

func try_fire() -> Area2D:
	if is_rolling or is_reloading or _fire_cooldown > 0.0:
		return null
	if ammo <= 0:
		try_reload_or_active()
		return null

	ammo -= 1
	var interval: float = fire_interval * (0.75 if active_buff_timer > 0.0 else 1.0)
	_fire_cooldown = interval
	var dmg: int = 2 if active_buff_timer > 0.0 else 1

	var proj: Area2D = ProjectileScript.new()
	var muzzle_pos: Vector2 = global_position + aim_direction * 20.0
	proj.call("setup", muzzle_pos, aim_direction * bullet_speed, dmg, false, vfx_manager)
	if projectile_container != null:
		projectile_container.add_child(proj)

	if vfx_manager != null:
		if vfx_manager.has_method("spawn_muzzle_flash"):
			vfx_manager.call("spawn_muzzle_flash", muzzle_pos, aim_direction.angle())
		if vfx_manager.has_method("spawn_brass_casing"):
			vfx_manager.call("spawn_brass_casing", global_position, aim_direction)

	_play_cue("play_shoot")
	fired.emit(proj)

	if ammo == 0:
		try_reload_or_active()
	return proj

func try_reload_or_active() -> String:
	if not is_reloading:
		if ammo >= mag_size:
			return "full"
		is_reloading = true
		_reload_timer = 0.0
		_active_attempt_used = false
		_play_cue("play_reload_start")
		reload_started.emit()
		return "started"

	if _active_attempt_used:
		return "locked"

	_active_attempt_used = true
	var progress: float = get_reload_progress()
	if progress >= active_zone_start and progress <= active_zone_end:
		active_buff_timer = 3.0
		_finish_reload()
		_play_cue("play_active_reload_success")
		active_reload_succeeded.emit()
		return "active_success"

	_reload_timer = maxf(0.0, _reload_timer - 0.25)
	active_reload_failed.emit()
	return "active_fail"

func get_reload_progress() -> float:
	if not is_reloading or reload_duration <= 0.0:
		return 0.0
	return clampf(_reload_timer / reload_duration, 0.0, 1.0)

func _finish_reload() -> void:
	is_reloading = false
	_reload_timer = 0.0
	_active_attempt_used = false
	ammo = mag_size
	reload_completed.emit()

func trigger_blank() -> int:
	if blanks <= 0:
		return 0
	blanks -= 1
	var gs: Node = _get_autoload("GameState")
	if gs != null:
		gs.set("blanks", blanks)
	_play_cue("play_blank")

	var cleared: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy_projectiles"):
		if node is Node2D:
			var n2d: Node2D = node as Node2D
			if n2d.global_position.distance_to(global_position) <= blank_radius:
				n2d.queue_free()
				cleared += 1

	if vfx_manager != null and vfx_manager.has_method("spawn_blank_ring"):
		vfx_manager.call("spawn_blank_ring", global_position, blank_radius)
	blank_triggered.emit(global_position, blank_radius)
	return cleared

func take_damage(amount: int) -> bool:
	if is_invulnerable() or hp <= 0:
		return false
	hp = maxi(0, hp - amount)
	var gs: Node = _get_autoload("GameState")
	if gs != null:
		gs.set("player_hp", hp)
	_post_hit_iframes = 0.45
	_play_cue("play_hit")
	damaged.emit(amount, hp)
	if hp == 0:
		died.emit()
	return true

func _draw() -> void:
	var body_color: Color = Color("#38BDF8") if not is_invulnerable() else Color("#BAE6FD")
	if active_buff_timer > 0.0 and not is_rolling:
		body_color = Color("#F59E0B")
	draw_circle(Vector2.ZERO, 14.0, body_color)
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, Color("#E0F2FE"), 2.0)

	var barrel_end: Vector2 = aim_direction * 22.0
	draw_line(Vector2.ZERO, barrel_end, Color("#F8FAFC"), 4.0)
	var reticle_pos: Vector2 = aim_direction * 46.0
	draw_arc(reticle_pos, 6.0, 0.0, TAU, 16, Color("#FBBF24"), 2.0)

func _get_autoload(node_name: String) -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null(node_name)

func _play_cue(method_name: String) -> void:
	var am: Node = _get_autoload("AudioManager")
	if am != null and am.has_method(method_name):
		am.call(method_name)
