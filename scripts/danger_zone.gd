extends Area2D

const GRACE_TIME: float = 1.5

var _timer: float = 0.0
var _bodies_inside: int = 0
var _line: Line2D = null
var _blink_tween: Tween = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if GameManager.state == "game_over":
		return
	if _bodies_inside > 0:
		_timer += delta
		if _timer >= GRACE_TIME:
			GameManager.game_over()
	else:
		_timer = 0.0

func _on_body_entered(_body: Node) -> void:
	_bodies_inside += 1
	if _bodies_inside == 1:
		_start_blink()

func _on_body_exited(_body: Node) -> void:
	_bodies_inside = max(0, _bodies_inside - 1)
	if _bodies_inside == 0:
		_timer = 0.0
		_stop_blink()

func _start_blink() -> void:
	if _line == null or _blink_tween != null:
		return
	_blink_tween = create_tween().set_loops()
	_blink_tween.tween_property(_line, "modulate:a", 0.2, 0.3)
	_blink_tween.tween_property(_line, "modulate:a", 1.0, 0.3)

func _stop_blink() -> void:
	if _blink_tween != null:
		_blink_tween.kill()
		_blink_tween = null
	if _line != null:
		_line.modulate.a = 1.0
