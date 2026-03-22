extends Node

signal score_changed(new_score: int)
signal game_over_triggered

const SAVE_PATH = "user://save.cfg"

var score: int = 0
var best_score: int = 0
var state: String = "playing"  # "playing" | "game_over"

func _ready() -> void:
	load_best()

func add_score(points: int) -> void:
	if state != "playing":
		return
	score += points
	if score > best_score:
		best_score = score
	score_changed.emit(score)

func game_over() -> void:
	if state == "game_over":
		return
	state = "game_over"
	save_best()
	game_over_triggered.emit()

func restart() -> void:
	score = 0
	state = "playing"
	get_tree().reload_current_scene()

func save_best() -> void:
	var config = ConfigFile.new()
	config.set_value("score", "best", best_score)
	config.save(SAVE_PATH)

func load_best() -> void:
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = config.get_value("score", "best", 0)
