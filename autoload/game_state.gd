extends Node

signal run_started
signal score_changed(new_score: int)
signal player_stats_changed

var game_title: String = "Chamberborn Godot"
var run_active: bool = false
var score: int = 0
var run_seed: int = 0

var player_hp: int = 6
var player_max_hp: int = 6
var blanks: int = 2
var kills: int = 0

func start_new_run(seed_value: int = -1) -> void:
	run_seed = seed_value if seed_value >= 0 else randi()
	seed(run_seed)
	score = 0
	kills = 0
	player_max_hp = 6
	player_hp = player_max_hp
	blanks = 2
	run_active = true
	run_started.emit()
	score_changed.emit(score)
	player_stats_changed.emit()

func add_score(delta: int) -> void:
	score += delta
	score_changed.emit(score)

func register_kill(points: int = 100) -> void:
	kills += 1
	add_score(points)
	player_stats_changed.emit()
