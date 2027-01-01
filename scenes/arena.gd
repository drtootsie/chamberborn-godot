extends Node2D

const VfxManagerScript := preload("res://scripts/combat/vfx_manager.gd")
const PlayerControllerScript := preload("res://scripts/combat/player_controller.gd")
const EnemyDummyScript := preload("res://scripts/combat/enemy_dummy.gd")

var player: CharacterBody2D = null
var vfx: Node2D = null
var projectiles_node: Node2D = null
var enemies_node: Node2D = null

var _hud_label: Label = null
var _reload_bar: ProgressBar = null

func _ready() -> void:
	_build_walls()

	vfx = VfxManagerScript.new()
	add_child(vfx)

	projectiles_node = Node2D.new()
	projectiles_node.name = "Projectiles"
	add_child(projectiles_node)

	enemies_node = Node2D.new()
	enemies_node.name = "Enemies"
	add_child(enemies_node)

	player = PlayerControllerScript.new()
	player.position = Vector2(320.0, 360.0)
	player.set("projectile_container", projectiles_node)
	player.set("vfx_manager", vfx)
	add_child(player)

	_spawn_wave(3)
	_build_hud()

func _process(_delta: float) -> void:
	if _hud_label != null and player != null:
		var is_reloading_val: bool = bool(player.get("is_reloading"))
		var buff_val: float = float(player.get("active_buff_timer"))
		var reload_txt: String = "RELOADING" if is_reloading_val else "READY"
		if buff_val > 0.0:
			reload_txt = "ACTIVE BUFF!"
		var gs: Node = get_tree().root.get_node_or_null("GameState") if is_inside_tree() and get_tree() != null else null
		var cur_score: int = int(gs.get("score")) if gs != null else 0
		_hud_label.text = "HP: %d/%d  |  Ammo: %d/%d (%s)  |  Blanks: %d  |  Score: %d" % [
			int(player.get("hp")), int(player.get("max_hp")),
			int(player.get("ammo")), int(player.get("mag_size")),
			reload_txt, int(player.get("blanks")), cur_score
		]
	if _reload_bar != null and player != null:
		_reload_bar.visible = bool(player.get("is_reloading"))
		_reload_bar.value = float(player.call("get_reload_progress")) * 100.0

func _build_walls() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#111827")
	bg.size = Vector2(1280.0, 720.0)
	add_child(bg)

	var border := StaticBody2D.new()
	add_child(border)
	var rects: Array[Rect2] = [
		Rect2(0, 0, 1280, 24),
		Rect2(0, 696, 1280, 24),
		Rect2(0, 0, 24, 720),
		Rect2(1256, 0, 24, 720),
	]
	for r: Rect2 in rects:
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = r.size
		col.shape = shape
		col.position = r.position + r.size * 0.5
		border.add_child(col)

func _spawn_wave(count: int) -> void:
	for i: int in range(count):
		var enemy: CharacterBody2D = EnemyDummyScript.new()
		enemy.position = Vector2(920.0 + float((i % 2) * 110), 180.0 + float(i * 160))
		enemy.set("target_player", player)
		enemy.set("projectile_container", projectiles_node)
		enemy.set("vfx_manager", vfx)
		enemy.connect("defeated", _on_enemy_defeated)
		enemies_node.add_child(enemy)

func _on_enemy_defeated(_enemy: CharacterBody2D) -> void:
	if enemies_node.get_child_count() <= 1:
		_spawn_wave(3)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.position = Vector2(36.0, 32.0)
	layer.add_child(panel)

	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 20)
	panel.add_child(_hud_label)

	var controls := Label.new()
	controls.text = "L-Stick/WASD: Move | R-Stick/IJKL: Aim | A/Space: Fire | B/E: Dodge | X/Q: Blank | R1/Shift: Active Reload"
	controls.add_theme_font_size_override("font_size", 14)
	panel.add_child(controls)

	_reload_bar = ProgressBar.new()
	_reload_bar.custom_minimum_size = Vector2(240.0, 14.0)
	_reload_bar.visible = false
	panel.add_child(_reload_bar)
