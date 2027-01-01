extends Area2D

var velocity: Vector2 = Vector2.ZERO
var damage: int = 1
var is_enemy: bool = false
var lifetime: float = 2.2
var radius: float = 5.0
var vfx_manager: Node2D = null

func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	add_to_group("enemy_projectiles" if is_enemy else "player_projectiles")
	body_entered.connect(_on_body_entered)
	queue_redraw()

func setup(start_pos: Vector2, vel: Vector2, dmg: int, enemy_shot: bool, vfx: Node2D = null) -> void:
	global_position = start_pos
	velocity = vel
	damage = dmg
	is_enemy = enemy_shot
	vfx_manager = vfx
	radius = 6.0 if is_enemy else 4.5
	queue_redraw()

func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if is_enemy:
		if body.is_in_group("player") and body.has_method("take_damage"):
			if bool(body.call("take_damage", damage)):
				if vfx_manager != null and vfx_manager.has_method("spawn_blood_splatter"):
					vfx_manager.call("spawn_blood_splatter", global_position, velocity, 7)
				queue_free()
		elif body is StaticBody2D:
			queue_free()
	else:
		if body.is_in_group("enemies") and body.has_method("take_damage"):
			body.call("take_damage", damage, velocity)
			if vfx_manager != null and vfx_manager.has_method("spawn_blood_splatter"):
				vfx_manager.call("spawn_blood_splatter", global_position, velocity, 9)
			queue_free()
		elif body is StaticBody2D:
			queue_free()

func _draw() -> void:
	if is_enemy:
		draw_circle(Vector2.ZERO, radius, Color("#EF4444"))
		draw_circle(Vector2.ZERO, radius * 0.45, Color("#FCA5A5"))
	else:
		draw_circle(Vector2.ZERO, radius, Color("#FBBF24"))
		draw_circle(Vector2.ZERO, radius * 0.45, Color("#FEF3C7"))
