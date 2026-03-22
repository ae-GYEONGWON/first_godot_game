# M0: 코드 중심 리팩터링

## 목표
에디터 의존성을 제거하고, 씬 파일은 루트 노드 + 스크립트 연결만 남긴다.
모든 노드 생성/배치/설정은 GDScript에서 처리한다.

## 완료 기준 (Done Criteria)
- [ ] `main.tscn`: Main (Node2D) + main.gd 연결만 존재
- [ ] `merge_object.tscn`: MergeObject (RigidBody2D) + merge_object.gd 연결만 존재
- [ ] `main.gd`: `_ready()`에서 벽/바닥/DangerLine/UI/DropController 전부 코드로 생성
- [ ] `merge_object.gd`: `setup()`에서 CollisionShape2D 코드로 생성 (`$` 참조 제거)
- [ ] `drop_controller.gd`: DropLine 코드로 생성 (`$DropLine` 참조 제거)
- [ ] `@onready` 사용 없음 (노드를 var로 직접 보관)
- [ ] `@export` 사용 없음 (의존성 주입을 코드로 처리)
- [ ] DangerLine collision_layer=3, collision_mask=1 (코드에서 설정)

## 수정이 필요한 파일

| 파일 | 현재 문제 | 변경 내용 |
|------|----------|----------|
| `merge_object.gd` | `$CollisionShape2D`, `$Label` 씬 의존 | `setup()`에서 `add_child()`로 생성, Label 제거 |
| `drop_controller.gd` | `$DropLine` 씬 의존, `@export` 사용 | `_ready()`에서 `Line2D.new()`로 생성, object_container 직접 참조로 변경 |
| `main.gd` | `@onready` 8개로 씬 노드 참조 | `_ready()`에서 모든 노드 직접 생성 후 var 보관 |
| `main.tscn` | 씬 트리 전체 구성됨 | 루트 노드 하나만 남기고 정리 |
| `merge_object.tscn` | CollisionShape2D, Sprite2D, Label 자식 포함 | 루트 노드 하나만 남기고 정리 |
| `danger_zone.gd` | main.tscn에서 에디터로 DangerLine 생성됨 | main.gd의 `_build_world()`에서 Area2D 생성 후 danger_zone.gd 스크립트 적용 |

## 기술 노트

**main.gd 구조 (리팩터링 후):**
```gdscript
extends Node2D

var object_container: Node2D
var drop_controller_node: Node2D
var score_label: Label
var best_label: Label
var next_preview: NextPreview
var game_over_overlay: Control
var final_score_label: Label
var retry_button: Button
# ... (var로 보관, @onready 없음)

func _ready() -> void:
    _build_world()
    _build_ui()
    _setup_drop_controller()
    _connect_signals()

func _build_world() -> void:
    var game_world = Node2D.new()
    game_world.name = "GameWorld"
    add_child(game_world)

    # 벽/바닥
    var wall_left = _make_static_box(Vector2(10, 427), Vector2(20, 854))
    var wall_right = _make_static_box(Vector2(470, 427), Vector2(20, 854))
    var floor_body = _make_static_box(Vector2(240, 830), Vector2(440, 20))
    game_world.add_child(wall_left)
    game_world.add_child(wall_right)
    game_world.add_child(floor_body)

    # DangerLine
    var danger_line = Area2D.new()
    danger_line.collision_layer = 4   # Layer 3 (1 << 2 = 4)
    danger_line.collision_mask = 1    # Layer 1 (쌓인 오브젝트)
    danger_line.set_script(load("res://scripts/danger_zone.gd"))
    var dl_col = CollisionShape2D.new()
    var dl_shape = RectangleShape2D.new()
    dl_shape.size = Vector2(440, 10)
    dl_col.shape = dl_shape
    danger_line.add_child(dl_col)
    danger_line.position = Vector2(240, 160)
    game_world.add_child(danger_line)

    # ObjectContainer
    object_container = Node2D.new()
    object_container.name = "ObjectContainer"
    game_world.add_child(object_container)

func _make_static_box(pos: Vector2, size: Vector2) -> StaticBody2D:
    var body = StaticBody2D.new()
    body.collision_layer = 2
    body.position = pos
    var col = CollisionShape2D.new()
    var shape = RectangleShape2D.new()
    shape.size = size
    col.shape = shape
    body.add_child(col)
    return body

func _build_ui() -> void:
    # CanvasLayer, ScoreLabel, BestLabel, NextPreview, GameOverOverlay 생성
    # (M4_ui.md 참고)
    pass

func _setup_drop_controller() -> void:
    drop_controller_node = load("res://scenes/drop_controller.tscn").instantiate()
    # 또는 Node2D.new() + set_script()
    drop_controller_node.object_container = object_container
    add_child(drop_controller_node)

func _connect_signals() -> void:
    drop_controller_node.next_grade_changed.connect(_on_next_grade_changed)
    drop_controller_node.start()
    GameManager.score_changed.connect(_on_score_changed)
    GameManager.game_over_triggered.connect(_on_game_over)
    retry_button.pressed.connect(GameManager.restart)
```

**merge_object.gd setup() 구조 (리팩터링 후):**
```gdscript
func setup(g: int) -> void:
    grade = g
    var data = ObjectData.OBJECTS[grade]

    # CollisionShape2D 코드로 생성 (기존 $CollisionShape2D 참조 제거)
    var col = CollisionShape2D.new()
    var shape = CircleShape2D.new()
    shape.radius = data["radius"]
    col.shape = shape
    add_child(col)

    # 드롭 대기 상태 설정
    collision_layer = 8  # bit 4 = Layer 4
    collision_mask = 2   # Layer 2 (walls)
    freeze = true

    queue_redraw()
    # Label 불필요: 렌더링은 _draw()로 처리
```

**drop_controller.gd DropLine 생성 (리팩터링 후):**
```gdscript
var drop_line: Line2D
var object_container: Node2D  # @export 제거, 외부에서 직접 할당

func _ready() -> void:
    drop_line = Line2D.new()
    drop_line.width = 2.0
    drop_line.default_color = Color(1, 1, 1, 0.5)
    add_child(drop_line)
    GameManager.game_over_triggered.connect(_on_game_over)

func _on_game_over() -> void:
    can_drop = false
    if current_preview != null:
        current_preview.queue_free()
        current_preview = null
    drop_line.visible = false

func _update_drop_line() -> void:
    if current_preview == null:
        return
    var x = current_preview.position.x
    drop_line.points = PackedVector2Array([
        Vector2(x, DROP_Y),
        Vector2(x, 820.0)
    ])
```

> ⚠️ DangerLine collision_layer 주의: Godot에서 Layer 3 = 비트값 4 (1 << 2). 코드에서 `collision_layer = 4`로 설정.

## 다음 마일스톤 의존성
- 이 리팩터링 완료 후 M1~M4를 실제 실행 테스트로 검증
