extends CharacterBody2D

signal phase_changed(new_phase: int, pattern_name: String)
signal damaged(hp: int, max_hp: int)
signal defeated(boss_id: String)

const BIOME_BOSSES: Dictionary = {
	"foundry": {
		"id": "boss_crucible_warden",
		"name": "The Crucible Warden",
		"max_hp": 120,
		"patterns": ["radial_burst", "spiral_barrage", "enraged_crossfire"],
	},
	"crypt": {
		"id": "boss_hollow_sovereign",
		"name": "The Hollow Sovereign",
		"max_hp": 150,
		"patterns": ["bone_fan", "abyssal_vortex", "sovereign_nova"],
	},
}

var boss_id: String = "boss_crucible_warden"
var boss_name: String = "The Crucible Warden"
var biome: String = "foundry"
var max_hp: int = 120
var hp: int = 120
var current_phase: int = 1
var patterns: Array[String] = ["radial_burst", "spiral_barrage", "enraged_crossfire"]
var active_pattern: String = "radial_burst"

func _ready() -> void:
	configure_biome(biome)
	queue_redraw()

func configure_biome(target_biome: String) -> void:
	biome = target_biome if BIOME_BOSSES.has(target_biome) else "foundry"
	var cfg: Dictionary = BIOME_BOSSES[biome] as Dictionary
	boss_id = str(cfg.get("id", "boss_crucible_warden"))
	boss_name = str(cfg.get("name", "The Crucible Warden"))
	max_hp = int(cfg.get("max_hp", 120))
	hp = max_hp
	current_phase = 1
	var raw_patterns: Array = cfg.get("patterns", ["radial_burst", "spiral_barrage", "enraged_crossfire"]) as Array
	patterns = []
	for p: Variant in raw_patterns:
		patterns.append(str(p))
	active_pattern = patterns[0] if not patterns.is_empty() else "radial_burst"
	queue_redraw()

func apply_damage(amount: int) -> int:
	if hp <= 0 or amount <= 0:
		return current_phase
	hp = maxi(0, hp - amount)
	damaged.emit(hp, max_hp)

	var ratio: float = float(hp) / float(maxi(1, max_hp))
	var next_phase: int = 1
	if ratio <= 0.30:
		next_phase = 3
	elif ratio <= 0.65:
		next_phase = 2

	if next_phase > current_phase:
		current_phase = next_phase
		var idx: int = clampi(current_phase - 1, 0, patterns.size() - 1)
		active_pattern = patterns[idx] if not patterns.is_empty() else active_pattern
		phase_changed.emit(current_phase, active_pattern)

	if hp == 0:
		defeated.emit(boss_id)

	queue_redraw()
	return current_phase

func _draw() -> void:
	var col: Color = Color("#F59E0B")
	if current_phase == 2:
		col = Color("#EA580C")
	elif current_phase >= 3:
		col = Color("#DC2626")
	draw_circle(Vector2.ZERO, 32.0, col)
	draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 32, Color("#FEF3C7"), 3.0)
