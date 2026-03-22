# M1: 물리 박스 + 기본 낙하

## 목표
게임의 물리 환경(벽, 바닥)을 구성하고, 오브젝트가 마우스 위치에서 낙하하는 기본 동작을 구현한다.

## 완료 기준 (Done Criteria)
- [ ] 벽(좌/우)과 바닥이 생성되고 물리적으로 작동한다
- [ ] 오브젝트(원형)가 마우스 X 위치에서 클릭 시 낙하한다
- [ ] 낙하한 오브젝트가 벽/바닥에 부딪혀 쌓인다
- [ ] 드롭 가이드 선(수직 점선)이 마우스를 따라 움직인다
- [ ] 다음 낙하 오브젝트 프리뷰가 표시된다
- [ ] 드롭 쿨다운(0.5초) 동작 확인
- [ ] X축 경계 제한(clamp) 동작 확인
- [ ] grade 0~2 랜덤 생성 확인

## 구현할 씬 / 스크립트

| 파일 | 담당 | 설명 |
|------|------|------|
| `res://scenes/main.tscn` | **에디터 최소** | Main (Node2D) + main.gd 스크립트 연결만 |
| `res://scenes/merge_object.tscn` | **에디터 최소** | RigidBody2D + merge_object.gd 스크립트 연결만 |
| `res://scripts/object_data.gd` | **코드** | 오브젝트 등급별 데이터 상수 정의 |
| `res://scripts/merge_object.gd` | **코드** | RigidBody2D 동작, setup()에서 CollisionShape2D 생성 |
| `res://scripts/drop_controller.gd` | **코드** | 마우스 추적, 오브젝트 spawn, 드롭 처리, _ready()에서 DropLine 생성 |
| `res://scripts/main.gd` | **코드** | _ready()에서 벽/바닥/DangerLine/DropController/UI 생성 |

## 기술 노트

**좌표 기준 (뷰포트 480x854):**
- WallLeft: StaticBody2D 중심 x=10, 두께 20px → 게임 영역 좌측 경계 x=20
- WallRight: StaticBody2D 중심 x=470, 두께 20px → 게임 영역 우측 경계 x=460
- Floor: StaticBody2D 중심 y=830, 두께 20px → 게임 영역 바닥 경계 y=820
- DangerLine: y=160, RectangleShape2D (너비 440px)
- 드롭 Y 고정: y=80

> 코드의 WALL_LEFT=20, WALL_RIGHT=460은 게임 영역 경계값(clamp용)이며, StaticBody2D position의 중심값(x=10, x=470)과 다름에 주의.

**충돌 레이어 (코드에서 설정):**
- 쌓인 오브젝트: Layer 1, Mask 1+2
- 드롭 대기 오브젝트: Layer 4, Mask 2 → activate() 호출 시 Layer 1으로 전환
- DangerLine(Area2D): Layer 3, Mask 1 (쌓인 오브젝트만 감지)
- 벽/바닥: Layer 2

**드롭 대기 → 활성 전환 (activate() 메서드):**
```gdscript
func activate() -> void:
    collision_layer = 1
    collision_mask = 3   # 오브젝트끼리 + 벽/바닥
    continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
    contact_monitor = true
    max_contacts_reported = 4
    freeze = false
```

**DropLine 생성 (drop_controller.gd _ready()):**
```gdscript
var drop_line: Line2D

func _ready() -> void:
    drop_line = Line2D.new()
    drop_line.width = 2.0
    drop_line.default_color = Color(1, 1, 1, 0.5)
    add_child(drop_line)
```

**기타:**
- `merge_object.tscn` 단일 프리팹, `setup(grade)` 호출로 CircleShape2D 반지름 결정
- 낙하 등장 범위: grade 0~2 랜덤 (`randi() % 3`)
- 드롭 쿨다운: 0.5초 (연속 드롭 방지)
- X축 제한: `clamp(mouse_x, 20 + radius, 460 - radius)`

## 다음 마일스톤 의존성
- M2(합치기 로직)는 이 씬의 `merge_object.tscn`과 충돌 감지 구조를 기반으로 함
