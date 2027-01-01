extends Control

const DungeonGeneratorScript := preload("res://scripts/dungeon/dungeon_generator.gd")
const BoonCatalogScript := preload("res://scripts/dungeon/boon_catalog.gd")

var _room_title: Label = null
var _room_desc: Label = null
var _boon_list_label: Label = null
var _doors_box: HBoxContainer = null
var _boon_box: VBoxContainer = null
var _clear_btn: Button = null
var _map_canvas: Control = null

func _ready() -> void:
	var gs: Node = _get_game_state()
	if gs != null and not bool(gs.get("run_active")):
		gs.call("start_new_run", 101)
	_build_ui()
	_refresh_view()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0B1120")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_hbox := HBoxContainer.new()
	root_hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_hbox.add_theme_constant_override("separation", 24)
	add_child(root_hbox)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 14)
	root_col_pad(left_col)
	root_hbox.add_child(left_col)

	_room_title = Label.new()
	_room_title.add_theme_font_size_override("font_size", 28)
	left_col.add_child(_room_title)

	_room_desc = Label.new()
	left_col.add_child(_room_desc)

	_clear_btn = Button.new()
	_clear_btn.text = "Clear Chamber (Gamepad A)"
	_clear_btn.pressed.connect(_on_clear_pressed)
	left_col.add_child(_clear_btn)

	_doors_box = HBoxContainer.new()
	_doors_box.add_theme_constant_override("separation", 12)
	left_col.add_child(_doors_box)

	_boon_box = VBoxContainer.new()
	_boon_box.add_theme_constant_override("separation", 8)
	left_col.add_child(_boon_box)

	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(360.0, 0.0)
	right_col.add_theme_constant_override("separation", 12)
	root_hbox.add_child(right_col)

	var map_hdr := Label.new()
	map_hdr.text = "Floor Map & Patron Boons"
	map_hdr.add_theme_font_size_override("font_size", 22)
	right_col.add_child(map_hdr)

	_boon_list_label = Label.new()
	_boon_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(_boon_list_label)

func root_col_pad(c: Control) -> void:
	c.offset_left = 24.0
	c.offset_top = 24.0

func _refresh_view() -> void:
	var gs: Node = _get_game_state()
	if gs == null:
		return
	var floor_data: Dictionary = gs.get("dungeon_data") as Dictionary
	var cid: int = int(floor_data.get("current_chamber_id", 0))
	var chamber: Dictionary = DungeonGeneratorScript.get_chamber(floor_data, cid)
	var ctype: String = str(chamber.get("type", "combat")).to_upper()
	var cleared: bool = bool(chamber.get("cleared", false))
	var patron: String = str(chamber.get("reward_patron", "Pyre"))

	_room_title.text = "Chamber #%d — %s (%s)" % [cid, ctype, "CLEARED" if cleared else "ACTIVE"]
	_room_desc.text = "Patron: %s | Difficulty: %d" % [patron, int(chamber.get("difficulty", 1))]
	_clear_btn.disabled = cleared

	for child: Node in _doors_box.get_children():
		child.queue_free()
	var doors: Dictionary = chamber.get("doors", {}) as Dictionary
	for dir_key: Variant in doors.keys():
		var d: String = str(dir_key)
		var btn := Button.new()
		btn.text = "Door %s -> #%d" % [d, int(doors[d])]
		btn.disabled = not cleared
		btn.pressed.connect(_on_door_pressed.bind(d))
		_doors_box.add_child(btn)

	for child: Node in _boon_box.get_children():
		child.queue_free()
	if cleared and str(chamber.get("type", "")) == "boon":
		var rng := RandomNumberGenerator.new()
		rng.seed = int(gs.get("run_seed")) + cid * 97
		var owned: Array[String] = gs.get("owned_boon_ids") as Array[String]
		var choices: Array[Dictionary] = BoonCatalogScript.roll_boon_choices(patron, owned, rng, 3)
		for choice: Dictionary in choices:
			var bid: String = str(choice.get("id", ""))
			var bname: String = str(choice.get("name", ""))
			var bpatron: String = str(choice.get("patron", ""))
			var bdesc: String = str(choice.get("description", ""))
			var bbtn := Button.new()
			bbtn.text = "[%s] %s — %s" % [bpatron, bname, bdesc]
			bbtn.pressed.connect(_on_boon_picked.bind(bid))
			_boon_box.add_child(bbtn)

	var owned_ids: Array[String] = gs.get("owned_boon_ids") as Array[String]
	var stats: Dictionary = BoonCatalogScript.compute_aggregate_stats(owned_ids)
	var duos: Array = stats.get("active_duos", []) as Array
	_boon_list_label.text = "Boons: %d | Damage: %.2fx | FireRate: %.2fx | Duos: %s" % [
		owned_ids.size(),
		float(stats.get("damage_mult", 1.0)),
		float(stats.get("fire_rate_mult", 1.0)),
		", ".join(duos) if not duos.is_empty() else "None"
	]

func _on_clear_pressed() -> void:
	var gs: Node = _get_game_state()
	if gs == null:
		return
	var floor_data: Dictionary = gs.get("dungeon_data") as Dictionary
	DungeonGeneratorScript.mark_current_cleared(floor_data)
	gs.call("add_score", 50)
	_refresh_view()

func _on_door_pressed(dir: String) -> void:
	var gs: Node = _get_game_state()
	if gs == null:
		return
	var floor_data: Dictionary = gs.get("dungeon_data") as Dictionary
	DungeonGeneratorScript.move_through_door(floor_data, dir)
	_refresh_view()

func _on_boon_picked(boon_id: String) -> void:
	var gs: Node = _get_game_state()
	if gs == null:
		return
	gs.call("apply_boon", boon_id)
	_refresh_view()

func _get_game_state() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("GameState")
