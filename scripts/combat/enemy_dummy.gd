extends CharacterBody2D

const ProjectileScript := preload("res://scripts/combat/projectile.gd")

signal defeated(enemy: CharacterBody2D)

@export var max_hp: int = 5
@export var fire_interval: float = 1.6
@export var bullet_speed: float = 240.0

var hp: int = 5
var _fire_timer: float = 0.9
var target_player: Node2D = null
var projectile_container: Node = null
var vfx_manager: Node2D = null

func _ready() -> void:
	hp = max_hp
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	add_to_group("enemies")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if target_player == null or not is_instance_valid(target_player):
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire_at_player()

func _fire_at_player() -> void:
	if projectile_container == null:
		return
	var dir: Vector2 = (target_player.global_position - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.LEFT
	var proj: Area2D = ProjectileScript.new()
	proj.call("setup", global_position + dir * 20.0, dir * bullet_speed, 1, true, vfx_manager)
	projectile_container.add_child(proj)

func take_damage(amount: int, hit_dir: Vector2 = Vector2.ZERO) -> void:
	hp = maxi(0, hp - amount)
	if vfx_manager != null and hit_dir != Vector2.ZERO and vfx_manager.has_method("spawn_blood_splatter"):
		vfx_manager.call("spawn_blood_splatter", global_position, hit_dir, 6)
	if hp == 0:
		if is_inside_tree() and get_tree() != null:
			var gs: Node = get_tree().root.get_node_or_null("GameState")
			if gs != null and gs.has_method("register_kill"):
				gs.call("register_kill", 100)
		defeated.emit(self)
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var ratio: float = float(hp) / float(maxi(1, max_hp))
	draw_circle(Vector2.ZERO, 16.0, Color("#991B1B").lerp(Color("#EF4444"), ratio))
	draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 24, Color("#FCA5A5"), 2.0)
