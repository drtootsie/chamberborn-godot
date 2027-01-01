extends Node

var muted: bool = false
var last_cue: String = ""

func play_confirm() -> void:
	_emit_cue("confirm")

func play_shoot() -> void:
	_emit_cue("shoot")

func play_dodge() -> void:
	_emit_cue("dodge")

func play_reload_start() -> void:
	_emit_cue("reload_start")

func play_active_reload_success() -> void:
	_emit_cue("active_reload_success")

func play_blank() -> void:
	_emit_cue("blank")

func play_hit() -> void:
	_emit_cue("hit")

func _emit_cue(cue: String) -> void:
	if muted:
		return
	last_cue = cue
	# Procedural audio hook for controller-first feedback.
