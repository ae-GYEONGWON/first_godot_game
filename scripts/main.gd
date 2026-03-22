extends Node2D

# 런타임에 코드로 생성한 노드 참조
var _object_container: Node2D = null
var _drop_controller: Node = null
var _score_label: Label = null
var _best_label: Label = null
var _next_preview_label: Label = null
var _game_over_overlay: Control = null
var _final_score_label: Label = null
var _retry_button: Button = null
var _debug_count_label: Label = null

func _ready() -> void:
	_build_game_world()
	_build_ui()
	_setup_logic()

# ---------- GameWorld 구성 ----------

func _build_game_world() -> void:
	var game_world := Node2D.new()
	game_world.name = "GameWorld"
	add_child(game_world)

	_build_walls(game_world)
	_build_floor(game_world)
	_build_ceiling(game_world)
	_build_danger_line(game_world)

	_object_container = Node2D.new()
	_object_container.name = "ObjectContainer"
	game_world.add_child(_object_container)

	_build_drop_controller()

func _build_walls(parent: Node2D) -> void:
	# 왼쪽 벽 (x=0~20, 두께 있는 박스)
	var wall_left := StaticBody2D.new()
	wall_left.name = "WallLeft"
	wall_left.position = Vector2(10.0, 410.0)
	wall_left.collision_layer = 2
	wall_left.collision_mask = 0
	parent.add_child(wall_left)

	var cs_left := CollisionShape2D.new()
	var rect_left := RectangleShape2D.new()
	rect_left.size = Vector2(20.0, 820.0)
	cs_left.shape = rect_left
	wall_left.add_child(cs_left)

	# 오른쪽 벽 (x=460~480, 두께 있는 박스)
	var wall_right := StaticBody2D.new()
	wall_right.name = "WallRight"
	wall_right.position = Vector2(470.0, 410.0)
	wall_right.collision_layer = 2
	wall_right.collision_mask = 0
	parent.add_child(wall_right)

	var cs_right := CollisionShape2D.new()
	var rect_right := RectangleShape2D.new()
	rect_right.size = Vector2(20.0, 820.0)
	cs_right.shape = rect_right
	wall_right.add_child(cs_right)

func _build_ceiling(parent: Node2D) -> void:
	var ceiling := StaticBody2D.new()
	ceiling.name = "Ceiling"
	ceiling.position = Vector2(240.0, -10.0)
	ceiling.collision_layer = 2
	ceiling.collision_mask = 0
	parent.add_child(ceiling)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(440.0, 20.0)
	cs.shape = rect
	ceiling.add_child(cs)

func _build_floor(parent: Node2D) -> void:
	var floor_body := StaticBody2D.new()
	floor_body.name = "Floor"
	floor_body.position = Vector2(0.0, 820.0)
	floor_body.collision_layer = 2
	floor_body.collision_mask = 0
	parent.add_child(floor_body)

	var cs_floor := CollisionShape2D.new()
	var wb_shape := WorldBoundaryShape2D.new()
	# WorldBoundaryShape2D는 기본값(normal=(0,-1), distance=0)으로 수평 바닥 역할
	cs_floor.shape = wb_shape
	floor_body.add_child(cs_floor)

func _build_danger_line(parent: Node2D) -> void:
	var danger := Area2D.new()
	danger.name = "DangerLine"
	danger.position = Vector2(240.0, 160.0)
	# Layer 3 = bit 3 = 4, Mask 1 = bit 1 = 1
	danger.collision_layer = 4
	danger.collision_mask = 1

	var danger_script = load("res://scripts/danger_zone.gd")
	danger.set_script(danger_script)
	parent.add_child(danger)

	var cs_danger := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(440.0, 10.0)
	cs_danger.shape = rect_shape
	danger.add_child(cs_danger)

	# 위험선 시각적 표시
	var line := Line2D.new()
	line.add_point(Vector2(-220.0, 0.0))
	line.add_point(Vector2(220.0, 0.0))
	line.width = 2.0
	line.default_color = Color(1.0, 0.2, 0.2, 0.8)
	danger.add_child(line)
	danger.set("_line", line)

func _build_drop_controller() -> void:
	var dc_script = load("res://scripts/drop_controller.gd")
	_drop_controller = Node2D.new()
	_drop_controller.name = "DropController"
	_drop_controller.set_script(dc_script)
	add_child(_drop_controller)
	# object_container 주입 (스크립트 _ready 호출 전에 설정)
	_drop_controller.object_container = _object_container

# ---------- UI 구성 ----------

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)

	_score_label = _make_label("ScoreLabel", "점수: 0",
		Vector2(10.0, 10.0), Vector2(180.0, 33.0))
	canvas.add_child(_score_label)

	_best_label = _make_label("BestLabel", "최고: 0",
		Vector2(10.0, 40.0), Vector2(180.0, 63.0))
	canvas.add_child(_best_label)

	_next_preview_label = _make_label("NextPreviewLabel", "다음: -",
		Vector2(10.0, 70.0), Vector2(180.0, 93.0))
	canvas.add_child(_next_preview_label)

	_debug_count_label = _make_label("DebugCount", "오브젝트: 0",
		Vector2(10.0, 100.0), Vector2(200.0, 123.0))
	canvas.add_child(_debug_count_label)

	_game_over_overlay = _build_game_over_overlay()
	canvas.add_child(_game_over_overlay)

func _make_label(node_name: String, text: String,
		tl: Vector2, br: Vector2) -> Label:
	var lbl := Label.new()
	lbl.name = node_name
	lbl.text = text
	lbl.offset_left = tl.x
	lbl.offset_top = tl.y
	lbl.offset_right = br.x
	lbl.offset_bottom = br.y
	return lbl

func _build_game_over_overlay() -> Control:
	var overlay := Control.new()
	overlay.name = "GameOverOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false

	var go_label := Label.new()
	go_label.name = "GameOverLabel"
	go_label.text = "GAME OVER"
	go_label.offset_left = 140.0
	go_label.offset_top = 350.0
	go_label.offset_right = 340.0
	go_label.offset_bottom = 390.0
	go_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(go_label)

	_final_score_label = Label.new()
	_final_score_label.name = "FinalScoreLabel"
	_final_score_label.text = "최종 점수: 0"
	_final_score_label.offset_left = 140.0
	_final_score_label.offset_top = 420.0
	_final_score_label.offset_right = 340.0
	_final_score_label.offset_bottom = 450.0
	_final_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(_final_score_label)

	_retry_button = Button.new()
	_retry_button.name = "RetryButton"
	_retry_button.text = "다시 시작"
	_retry_button.offset_left = 170.0
	_retry_button.offset_top = 490.0
	_retry_button.offset_right = 310.0
	_retry_button.offset_bottom = 530.0
	overlay.add_child(_retry_button)

	return overlay

# ---------- 로직 연결 ----------

func _process(_delta: float) -> void:
	var count := 0
	for child in _object_container.get_children():
		if child is RigidBody2D:
			count += 1
	_debug_count_label.text = "오브젝트: %d" % count

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_D:
		_debug_fill()

func _debug_fill() -> void:
	for i in range(5):
		var obj = load("res://scenes/merge_object.tscn").instantiate()
		_object_container.add_child(obj)
		obj.global_position = Vector2(randf_range(80.0, 400.0), randf_range(200.0, 700.0))
		obj.setup(randi() % 3)
		obj.activate()
		obj.merged.connect(func(grade: int, pos: Vector2) -> void:
			GameManager.add_score(ObjectData.OBJECTS[grade]["score"])
			_on_object_merged_popup(grade, pos))

func _setup_logic() -> void:
	_drop_controller.next_grade_changed.connect(_on_next_grade_changed)
	_drop_controller.object_merged.connect(_on_object_merged_popup)
	_drop_controller.start()

	GameManager.score_changed.connect(_on_score_changed)
	GameManager.game_over_triggered.connect(_on_game_over)
	_retry_button.pressed.connect(GameManager.restart)

	_on_score_changed(0)

func _on_score_changed(new_score: int) -> void:
	_score_label.text = "점수: %d" % new_score
	_best_label.text = "최고: %d" % GameManager.best_score

func _on_next_grade_changed(grade: int) -> void:
	var name_str = ObjectData.OBJECTS[grade]["name"]
	_next_preview_label.text = "다음: %s" % name_str

func _on_game_over() -> void:
	_final_score_label.text = "최종 점수: %d" % GameManager.score
	_game_over_overlay.visible = true
	var tween := create_tween()
	tween.tween_property(_game_over_overlay, "modulate:a", 1.0, 0.5).from(0.0)

func _on_object_merged_popup(grade: int, pos: Vector2) -> void:
	var points: int = ObjectData.OBJECTS[grade]["score"]
	var lbl := Label.new()
	lbl.text = "+%d" % points
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color.YELLOW)
	_object_container.add_child(lbl)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(lbl, "position:y", pos.y - 60.0, 0.8)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.8)
	await tween.finished
	lbl.queue_free()
