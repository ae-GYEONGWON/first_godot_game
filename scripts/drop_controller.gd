extends Node2D

signal next_grade_changed(grade: int)
signal object_merged(grade: int, pos: Vector2)

const DROP_Y: float = 80.0
const WALL_LEFT: float = 20.0
const WALL_RIGHT: float = 460.0
const COOLDOWN: float = 0.5

var next_grade: int = 0
var can_drop: bool = true
var cooldown_timer: float = 0.0
var current_preview: Node2D = null

# object_container는 main.gd에서 코드로 주입
var object_container: Node2D = null

# DropLine 코드로 생성
var _drop_line: Line2D = null

var merge_object_scene = preload("res://scenes/merge_object.tscn")

func _ready() -> void:
	# DropLine 코드로 생성
	_drop_line = Line2D.new()
	_drop_line.width = 2.0
	_drop_line.default_color = Color(1.0, 1.0, 1.0, 0.5)
	add_child(_drop_line)

	GameManager.game_over_triggered.connect(_on_game_over)

func start() -> void:
	next_grade = _random_grade()
	next_grade_changed.emit(next_grade)
	_spawn_preview()

func _process(delta: float) -> void:
	if cooldown_timer > 0.0:
		cooldown_timer -= delta
		if cooldown_timer <= 0.0:
			can_drop = true

	# 프리뷰 X를 마우스 위치로 업데이트
	if current_preview != null:
		var mouse_x = get_viewport().get_mouse_position().x
		var radius = ObjectData.OBJECTS[next_grade]["radius"]
		mouse_x = clamp(mouse_x, WALL_LEFT + radius, WALL_RIGHT - radius)
		current_preview.position.x = mouse_x

	# 드롭 가이드 라인 업데이트
	_update_drop_line()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if can_drop:
				_drop_object()

func _drop_object() -> void:
	if current_preview == null:
		return
	can_drop = false
	cooldown_timer = COOLDOWN

	var obj = current_preview
	current_preview = null
	obj.activate()

	# 다음 오브젝트 준비
	next_grade = _random_grade()
	next_grade_changed.emit(next_grade)
	_spawn_preview()

func _spawn_preview() -> void:
	var obj = merge_object_scene.instantiate()
	object_container.add_child(obj)
	var mouse_x = get_viewport().get_mouse_position().x
	var radius = ObjectData.OBJECTS[next_grade]["radius"]
	mouse_x = clamp(mouse_x, WALL_LEFT + radius, WALL_RIGHT - radius)
	obj.position = Vector2(mouse_x, DROP_Y)
	obj.setup(next_grade)
	obj.merged.connect(_on_object_merged)
	current_preview = obj

func _on_object_merged(grade: int, pos: Vector2) -> void:
	GameManager.add_score(ObjectData.OBJECTS[grade]["score"])
	object_merged.emit(grade, pos)

func _on_game_over() -> void:
	can_drop = false
	if current_preview != null:
		current_preview.queue_free()
		current_preview = null
	_drop_line.visible = false

func _update_drop_line() -> void:
	if current_preview == null:
		_drop_line.clear_points()
		return
	var x = current_preview.position.x
	_drop_line.points = PackedVector2Array([
		Vector2(x, DROP_Y),
		Vector2(x, 820.0)
	])

func _random_grade() -> int:
	return randi() % 3
