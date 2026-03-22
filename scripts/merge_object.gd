extends RigidBody2D

signal merged(grade: int, pos: Vector2)

var grade: int = 0
var is_merging: bool = false
var _texture: Texture2D = null

var _merge_object_scene = preload("res://scenes/merge_object.tscn")
var _collision_shape: CollisionShape2D = null

func setup(g: int) -> void:
	grade = g
	var data = ObjectData.OBJECTS[grade]

	# CollisionShape2D 코드로 생성 (최초 1회)
	if _collision_shape == null:
		_collision_shape = CollisionShape2D.new()
		add_child(_collision_shape)

	var shape = CircleShape2D.new()
	shape.radius = data["radius"]
	_collision_shape.shape = shape

	# 텍스처 캐시
	if data.has("texture"):
		_texture = load(data["texture"])

	# 드롭 대기 상태: Layer 4, Mask 2 (벽만 충돌, 다른 오브젝트 통과)
	collision_layer = 8  # bit 4
	collision_mask = 2   # bit 2 (walls layer)
	freeze = true

	queue_redraw()

func _draw() -> void:
	var data = ObjectData.OBJECTS[grade]
	var r: float = data["radius"]

	if _texture:
		draw_texture_rect(_texture, Rect2(-r, -r, r * 2, r * 2), false)
		return

	# Fallback: 색상 원
	draw_circle(Vector2.ZERO, r, data["color"])
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color.WHITE, 2.0)
	var font_size := int(clamp(r * 0.4, 8.0, 20.0))
	draw_string(ThemeDB.fallback_font, Vector2(-r * 0.5, font_size * 0.4),
		data["name"], HORIZONTAL_ALIGNMENT_CENTER, r, font_size, Color.WHITE)

func activate() -> void:
	# 드롭 후: Layer 1, Mask 1+2 (오브젝트끼리 + 벽/바닥)
	collision_layer = 1
	collision_mask = 3   # bit 1 + bit 2
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	freeze = false

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var r: float = ObjectData.OBJECTS[grade]["radius"]
	var pos := state.transform.origin
	var clamped := Vector2(
		clamp(pos.x, 20.0 + r, 460.0 - r),
		clamp(pos.y, r, 820.0 - r)
	)
	if pos != clamped:
		var t := state.transform
		t.origin = clamped
		state.transform = t
		state.linear_velocity = Vector2.ZERO

func _on_body_entered(body: Node) -> void:
	if is_merging:
		return
	if not body is RigidBody2D:
		return
	if not body.has_method("activate"):
		return
	var other := body as RigidBody2D
	if other.grade != grade:
		return
	if other.is_merging:
		return
	if grade >= ObjectData.OBJECTS.size() - 1:
		return  # 최고 등급은 합치지 않음

	is_merging = true
	other.is_merging = true

	var mid_pos := (global_position + other.global_position) / 2.0
	call_deferred("_do_merge", other, mid_pos)

func _do_merge(other: Node, mid_pos: Vector2) -> void:
	var new_grade := grade + 1

	# 합치기 파티클
	_spawn_merge_particle(mid_pos)

	# 새 오브젝트 spawn
	var new_obj = _merge_object_scene.instantiate()
	get_parent().add_child(new_obj)
	new_obj.global_position = mid_pos
	new_obj.setup(new_grade)
	new_obj.activate()

	# merged 시그널 구독자를 새 오브젝트에도 연결 (연쇄 합치기 점수 처리)
	for conn in merged.get_connections():
		new_obj.merged.connect(conn["callable"])

	# 점수 시그널 emit (현재 grade 기준)
	merged.emit(grade, mid_pos)

	other.queue_free()
	queue_free()

func _spawn_merge_particle(pos: Vector2) -> void:
	var particles := CPUParticles2D.new()
	particles.global_position = pos
	particles.amount = 16
	particles.lifetime = 0.6
	particles.initial_velocity_min = 50.0
	particles.initial_velocity_max = 150.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 20.0
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.color = ObjectData.OBJECTS[grade]["color"]
	get_parent().add_child(particles)
	# self가 freed된 후에도 파티클이 정상 정리되도록 SceneTree 타이머 사용
	get_tree().create_timer(particles.lifetime + 0.1).timeout.connect(particles.queue_free)
