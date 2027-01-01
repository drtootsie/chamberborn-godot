extends Control

const WeaponAspectsScript := preload("res://scripts/arsenal/weapon_aspects.gd")
const KeepsakeCatalogScript := preload("res://scripts/arsenal/keepsake_catalog.gd")
const BiomeBossScript := preload("res://scripts/arsenal/biome_boss.gd")

var _aspect_idx: int = 0
var _keepsake_idx: int = 0
var _boss: CharacterBody2D = null

var _loadout_label: Label = null
var _boss_label: Label = null

func _ready() -> void:
	_build_ui()
	_refresh_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#18181B")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(36.0, 32.0)
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var hdr := Label.new()
	hdr.text = "Foundry Arsenal & Biome Boss Encounter"
	hdr.add_theme_font_size_override("font_size", 28)
	vbox.add_child(hdr)

	_loadout_label = Label.new()
	_loadout_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_loadout_label)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	vbox.add_child(hbox)

	var aspect_btn := Button.new()
	aspect_btn.text = "Cycle Weapon Aspect (B)"
	aspect_btn.pressed.connect(_on_cycle_aspect)
	hbox.add_child(aspect_btn)

	var ks_btn := Button.new()
	ks_btn.text = "Cycle Keepsake (X)"
	ks_btn.pressed.connect(_on_cycle_keepsake)
	hbox.add_child(ks_btn)

	var upg_btn := Button.new()
	upg_btn.text = "Forge +10% Damage (R1)"
	upg_btn.pressed.connect(_on_upgrade_foundry)
	hbox.add_child(upg_btn)

	var strike_btn := Button.new()
	strike_btn.text = "Strike Biome Boss (A)"
	strike_btn.pressed.connect(_on_strike_boss)
	hbox.add_child(strike_btn)
	strike_btn.grab_focus()

	_boss_label = Label.new()
	_boss_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_boss_label)

	_boss = BiomeBossScript.new()
	_boss.position = Vector2(960.0, 360.0)
	add_child(_boss)

func _on_cycle_aspect() -> void:
	var aspects: Array[Dictionary] = WeaponAspectsScript.list_aspects()
	_aspect_idx = (_aspect_idx + 1) % aspects.size()
	var gs: Node = _get_game_state()
	if gs != null:
		gs.call("equip_aspect", str(aspects[_aspect_idx].get("id", "aspect_vanguard")))
	_refresh_ui()

func _on_cycle_keepsake() -> void:
	var keepsakes: Array[Dictionary] = KeepsakeCatalogScript.list_keepsakes()
	_keepsake_idx = (_keepsake_idx + 1) % keepsakes.size()
	var gs: Node = _get_game_state()
	if gs != null:
		gs.call("equip_keepsake", str(keepsakes[_keepsake_idx].get("id", "keepsake_spent_casing")), 2)
	_refresh_ui()

func _on_upgrade_foundry() -> void:
	var gs: Node = _get_game_state()
	if gs != null:
		gs.call("upgrade_foundry_damage")
	_refresh_ui()

func _on_strike_boss() -> void:
	var gs: Node = _get_game_state()
	var dmg: int = 15
	if gs != null:
		var stats: Dictionary = gs.call("get_effective_weapon_stats") as Dictionary
		dmg = int(roundf(float(stats.get("damage", 15.0))))
	_boss.call("apply_damage", dmg)
	_refresh_ui()

func _refresh_ui() -> void:
	var gs: Node = _get_game_state()
	if gs != null:
		var stats: Dictionary = gs.call("get_effective_weapon_stats") as Dictionary
		var ks: Dictionary = KeepsakeCatalogScript.get_keepsake(str(gs.get("equipped_keepsake_id")), int(gs.get("keepsake_rank")))
		_loadout_label.text = "%s (%s) | Dmg: %.1f | Interval: %.2fs | Mag: %d | Keepsake: %s (Rank %d) | Foundry Lv.%d" % [
			str(stats.get("name", "")),
			str(stats.get("weapon", "")),
			float(stats.get("damage", 0.0)),
			float(stats.get("fire_interval", 0.0)),
			int(stats.get("mag_size", 0)),
			str(ks.get("name", "None")),
			int(ks.get("rank", 1)),
			int(gs.get("foundry_damage_level"))
		]
	if _boss != null:
		_boss_label.text = "Boss: %s | HP: %d/%d | Phase %d (%s)" % [
			str(_boss.get("boss_name")),
			int(_boss.get("hp")),
			int(_boss.get("max_hp")),
			int(_boss.get("current_phase")),
			str(_boss.get("active_pattern"))
		]

func _get_game_state() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("GameState")
