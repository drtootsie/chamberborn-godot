extends RefCounted

const CARDINAL_DIRS: Dictionary = {
	"N": Vector2i(0, -1),
	"S": Vector2i(0, 1),
	"E": Vector2i(1, 0),
	"W": Vector2i(-1, 0),
}

const OPPOSITE_DIR: Dictionary = {
	"N": "S",
	"S": "N",
	"E": "W",
	"W": "E",
}

const PATRONS: Array[String] = ["Pyre", "Volt", "Gale", "Vesper"]

static func generate_floor(seed_val: int, floor_num: int = 1, chamber_count: int = 8) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) + floor_num * 7919

	var target_count: int = maxi(4, chamber_count)
	var chambers: Array[Dictionary] = []
	var pos_to_id: Dictionary = {}

	var start_pos := Vector2i(0, 0)
	_add_chamber(chambers, pos_to_id, start_pos, "start", floor_num, PATRONS[0])

	var frontier: Array[Vector2i] = [start_pos]
	var dir_keys: Array[String] = ["N", "S", "E", "W"]

	while chambers.size() < target_count and not frontier.is_empty():
		var base_idx: int = rng.randi_range(0, frontier.size() - 1)
		var base_pos: Vector2i = frontier[base_idx]
		var shuffled_dirs: Array[String] = dir_keys.duplicate()
		for i: int in range(shuffled_dirs.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: String = shuffled_dirs[i]
			shuffled_dirs[i] = shuffled_dirs[j]
			shuffled_dirs[j] = tmp

		var placed: bool = false
		for d: String in shuffled_dirs:
			var offset: Vector2i = CARDINAL_DIRS[d] as Vector2i
			var next_pos: Vector2i = base_pos + offset
			if not pos_to_id.has(next_pos):
				var patron: String = PATRONS[rng.randi_range(0, PATRONS.size() - 1)]
				_add_chamber(chambers, pos_to_id, next_pos, "combat", floor_num, patron)
				frontier.append(next_pos)
				placed = true
				break
		if not placed:
			frontier.remove_at(base_idx)

	# Wire cardinal doors between adjacent chambers
	for c: Dictionary in chambers:
		var cid: int = int(c.get("id", 0))
		var cpos: Vector2i = c.get("grid_pos", Vector2i.ZERO) as Vector2i
		var doors: Dictionary = {}
		for d: String in dir_keys:
			var neighbor_pos: Vector2i = cpos + (CARDINAL_DIRS[d] as Vector2i)
			if pos_to_id.has(neighbor_pos):
				var nid: int = int(pos_to_id[neighbor_pos])
				doors[d] = nid
		c["doors"] = doors
		chambers[cid] = c

	# Assign boss to farthest chamber from start
	var boss_id: int = 1
	var max_dist: int = -1
	for c: Dictionary in chambers:
		var cid: int = int(c.get("id", 0))
		if cid == 0:
			continue
		var cpos: Vector2i = c.get("grid_pos", Vector2i.ZERO) as Vector2i
		var dist: int = absi(cpos.x) + absi(cpos.y)
		if dist > max_dist:
			max_dist = dist
			boss_id = cid
	chambers[boss_id]["type"] = "boss"

	# Assign at least one boon chamber and one treasure/shop chamber
	var assigned_boon: bool = false
	var assigned_shop: bool = false
	for i: int in range(1, chambers.size()):
		if i == boss_id:
			continue
		if not assigned_boon:
			chambers[i]["type"] = "boon"
			assigned_boon = true
		elif not assigned_shop:
			chambers[i]["type"] = "treasure" if floor_num % 2 == 1 else "shop"
			assigned_shop = true
		elif i % 3 == 0:
			chambers[i]["type"] = "boon"

	chambers[0]["cleared"] = true

	return {
		"seed": seed_val,
		"floor": floor_num,
		"current_chamber_id": 0,
		"chambers": chambers,
	}

static func _add_chamber(chambers: Array[Dictionary], pos_to_id: Dictionary, pos: Vector2i, ctype: String, floor_num: int, patron: String) -> void:
	var cid: int = chambers.size()
	pos_to_id[pos] = cid
	chambers.append({
		"id": cid,
		"grid_pos": pos,
		"type": ctype,
		"doors": {},
		"cleared": false,
		"reward_patron": patron,
		"difficulty": floor_num + (absi(pos.x) + absi(pos.y)),
	})

static func get_chamber(floor_data: Dictionary, chamber_id: int) -> Dictionary:
	var chambers: Array = floor_data.get("chambers", []) as Array
	if chamber_id < 0 or chamber_id >= chambers.size():
		return {}
	return chambers[chamber_id] as Dictionary

static func move_through_door(floor_data: Dictionary, dir: String) -> int:
	var current_id: int = int(floor_data.get("current_chamber_id", 0))
	var current: Dictionary = get_chamber(floor_data, current_id)
	if not bool(current.get("cleared", false)):
		return current_id
	var doors: Dictionary = current.get("doors", {}) as Dictionary
	if not doors.has(dir):
		return current_id
	var next_id: int = int(doors.get(dir, current_id))
	floor_data["current_chamber_id"] = next_id
	return next_id

static func mark_current_cleared(floor_data: Dictionary) -> void:
	var current_id: int = int(floor_data.get("current_chamber_id", 0))
	var chambers: Array = floor_data.get("chambers", []) as Array
	if current_id >= 0 and current_id < chambers.size():
		var c: Dictionary = chambers[current_id] as Dictionary
		c["cleared"] = true
		chambers[current_id] = c
