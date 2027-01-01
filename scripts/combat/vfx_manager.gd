class_name VfxManager
extends Node2D

const MAX_PARTICLES: int = 180

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []

func _process(delta: float) -> void:
	if _particles.is_empty() and _rings.is_empty():
		return

	var keep_particles: Array[Dictionary] = []
	for p: Dictionary in _particles:
		var life: float = float(p.get("life", 0.0)) - delta
		if life <= 0.0:
			continue
		var pos: Vector2 = p.get("pos", Vector2.ZERO) as Vector2
		var vel: Vector2 = p.get("vel", Vector2.ZERO) as Vector2
		var drag: float = float(p.get("drag", 4.0))
		var gravity: float = float(p.get("gravity", 0.0))
		vel = vel.lerp(Vector2.ZERO, clampf(drag * delta, 0.0, 1.0))
		vel.y += gravity * delta
		pos += vel * delta
		var rot: float = float(p.get("rot", 0.0)) + float(p.get("spin", 0.0)) * delta
		p["life"] = life
		p["pos"] = pos
		p["vel"] = vel
		p["rot"] = rot
		keep_particles.append(p)
	_particles = keep_particles

	var keep_rings: Array[Dictionary] = []
	for r: Dictionary in _rings:
		var life: float = float(r.get("life", 0.0)) - delta
		if life <= 0.0:
			continue
		r["life"] = life
		keep_rings.append(r)
	_rings = keep_rings
	queue_redraw()

func spawn_brass_casing(pos: Vector2, aim_dir: Vector2) -> void:
	var eject_dir: Vector2 = Vector2(-aim_dir.y, aim_dir.x).normalized()
	if eject_dir == Vector2.ZERO:
		eject_dir = Vector2.UP
	var spread: float = randf_range(-0.45, 0.45)
	var vel: Vector2 = eject_dir.rotated(spread) * randf_range(95.0, 165.0) + Vector2(0.0, -60.0)
	_add_particle({
		"kind": "brass",
		"pos": pos,
		"vel": vel,
		"drag": 2.4,
		"gravity": 260.0,
		"rot": randf_range(0.0, TAU),
		"spin": randf_range(-12.0, 12.0),
		"size": Vector2(6.0, 3.0),
		"color": Color("#F59E0B"),
		"life": 0.75,
		"max_life": 0.75,
	})

func spawn_blood_splatter(pos: Vector2, hit_dir: Vector2, count: int = 8) -> void:
	var base_dir: Vector2 = hit_dir.normalized()
	if base_dir == Vector2.ZERO:
		base_dir = Vector2.RIGHT
	for i: int in range(count):
		var angle: float = randf_range(-0.75, 0.75)
		var speed: float = randf_range(80.0, 240.0)
		var radius: float = randf_range(2.5, 5.5)
		_add_particle({
			"kind": "blood",
			"pos": pos,
			"vel": base_dir.rotated(angle) * speed,
			"drag": 6.5,
			"gravity": 0.0,
			"rot": 0.0,
			"spin": 0.0,
			"size": Vector2(radius, radius),
			"color": Color("#DC2626") if i % 2 == 0 else Color("#991B1B"),
			"life": 0.45,
			"max_life": 0.45,
		})

func spawn_muzzle_flash(pos: Vector2, aim_angle: float) -> void:
	_add_particle({
		"kind": "flash",
		"pos": pos,
		"vel": Vector2.RIGHT.rotated(aim_angle) * 40.0,
		"drag": 10.0,
		"gravity": 0.0,
		"rot": aim_angle,
		"spin": 0.0,
		"size": Vector2(10.0, 10.0),
		"color": Color("#FDE047"),
		"life": 0.08,
		"max_life": 0.08,
	})

func spawn_blank_ring(pos: Vector2, max_radius: float = 540.0) -> void:
	_rings.append({
		"pos": pos,
		"max_radius": max_radius,
		"life": 0.35,
		"max_life": 0.35,
		"color": Color("#38BDF8"),
	})
	queue_redraw()

func get_active_particle_count() -> int:
	return _particles.size()

func get_active_ring_count() -> int:
	return _rings.size()

func _add_particle(entry: Dictionary) -> void:
	if _particles.size() >= MAX_PARTICLES:
		_particles.pop_front()
	_particles.append(entry)
	queue_redraw()

func _draw() -> void:
	for p: Dictionary in _particles:
		var pos: Vector2 = p.get("pos", Vector2.ZERO) as Vector2
		var size: Vector2 = p.get("size", Vector2(4.0, 4.0)) as Vector2
		var col: Color = p.get("color", Color.WHITE) as Color
		var life: float = float(p.get("life", 0.0))
		var max_life: float = maxf(0.01, float(p.get("max_life", 0.01)))
		col.a = clampf(life / max_life, 0.0, 1.0)
		var kind: String = str(p.get("kind", "blood"))
		if kind == "brass":
			draw_set_transform(pos, float(p.get("rot", 0.0)), Vector2.ONE)
			draw_rect(Rect2(-size * 0.5, size), col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(pos, size.x, col)

	for r: Dictionary in _rings:
		var pos: Vector2 = r.get("pos", Vector2.ZERO) as Vector2
		var max_radius: float = float(r.get("max_radius", 540.0))
		var life: float = float(r.get("life", 0.0))
		var max_life: float = maxf(0.01, float(r.get("max_life", 0.01)))
		var t: float = 1.0 - clampf(life / max_life, 0.0, 1.0)
		var radius: float = lerpf(24.0, max_radius, t)
		var col: Color = r.get("color", Color("#38BDF8")) as Color
		col.a = clampf(1.0 - t, 0.0, 1.0)
		draw_arc(pos, radius, 0.0, TAU, 48, col, 4.0)
