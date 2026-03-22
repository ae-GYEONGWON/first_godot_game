# 배드민턴 수박게임 (Badminton Merge Game) 설계 문서

## 1. 게임 개요

| 항목 | 내용 |
|------|------|
| 장르 | 퍼즐 / 캐주얼 |
| 엔진 | Godot 4.6 |
| 언어 | GDScript |
| 플랫폼 | PC (추후 모바일 확장 가능) |
| 콘셉트 | 수박게임의 합치기 메카닉을 배드민턴 용품 테마로 재해석 |
| 개발 방식 | 코드 중심 + 에디터 병행 (§2 참고) |

---

## 2. 개발 방식 구분

| 구분 | 해당 작업 |
|------|----------|
| **에디터** | `project.godot` 설정, 씬 파일에 스크립트 연결, 에셋 Import |
| **코드** | 씬 트리 구성, 노드 생성/배치, 벽/바닥/UI/DangerLine, spawn, 합치기, 점수, 게임 오버, 시그널 연결 전체 |

> **원칙**: `.tscn`에는 루트 노드 + 스크립트 연결만. 나머지 모든 노드와 동작은 `.gd`에서 생성.

---

## 3. 화면 / 뷰포트 (확정)

| 항목 | 값 |
|------|----|
| 뷰포트 크기 | **480 x 854** (세로형, 원본 수박게임 기준) |
| 게임 영역 너비 | **440px** (벽 두께 20px × 2 제외) |
| 벽 두께 | 20px |
| 바닥 Y 위치 | 820px |
| 위험선 Y 위치 | 160px (상단에서 160px 아래) |
| 드롭 Y 위치 | 80px (위험선보다 위) |

```
Y=0   ┌────────────────────┐
      │  [드롭 영역 Y=80]  │
Y=160 │- - - - 위험선 - - -│  ← 이 위로 오브젝트가 머물면 게임 오버
      │                    │
      │   게임 영역         │
      │   (440px 너비)      │
      │                    │
Y=820 │════════════════════│  ← 바닥
Y=854 └────────────────────┘
```

### project.godot 설정 (Window 크기)
```ini
[display]
window/size/viewport_width=480          # 내부 좌표계 (설계 기준)
window/size/viewport_height=854
window/size/window_width_override=720   # 실제 창 크기 (1.5배)
window/size/window_height_override=1281
window/size/resizable=false
window/stretch/mode="canvas_items"      # 내부 해상도 유지하며 스케일
window/stretch/aspect="keep"            # 비율 유지
```
> 코드/설계의 모든 좌표는 480x854 기준. 화면에는 1.5배 크기로 표시됨.

---

## 4. 게임 규칙

- 화면 위에서 배드민턴 용품 오브젝트가 하나씩 떨어진다.
- 같은 종류의 오브젝트끼리 닿으면 다음 단계 오브젝트로 합쳐진다.
- 쌓인 오브젝트가 위험선(Y=160) 위로 올라온 상태가 **1.5초 지속**되면 게임 오버.
- 점수는 합칠 때마다 획득하며, 등급이 높을수록 점수가 높다.
- 최고 점수(하이스코어)는 파일에 저장된다.

---

## 5. 오브젝트 등급

총 10단계. 낮은 번호일수록 작고 가벼움.

| 단계 (grade) | 이름 | 반지름(px) | 합치면 → | 점수 |
|-------------|------|-----------|---------|------|
| 0 | 셔틀콕 | 20 | grade 1 | 1 |
| 1 | 셔틀콕 통 | 32 | grade 2 | 3 |
| 2 | 그립 테이프 | 42 | grade 3 | 6 |
| 3 | 라켓 | 55 | grade 4 | 10 |
| 4 | 라켓 2개 | 68 | grade 5 | 15 |
| 5 | 신발 | 80 | grade 6 | 21 |
| 6 | 티셔츠 | 93 | grade 7 | 28 |
| 7 | 가방 | 107 | grade 8 | 36 |
| 8 | 스코어보드 | 122 | grade 9 | 45 |
| 9 | 트로피 | 140 | (최종) | 55 |

> **낙하 등장 범위:** grade 0~2 중 랜덤

---

## 6. 씬 구조

### 씬 파일 (에디터에서 설정하는 최소 구성)

```
main.tscn       → Main (Node2D)      + main.gd 스크립트 연결만
merge_object.tscn → MergeObject (RigidBody2D) + merge_object.gd 스크립트 연결만
```

### 런타임 트리 (M0 리팩터링 완료 후 목표 구조)

> ⚠️ 현재(M0 진행중)는 main.tscn에 에디터로 구성된 노드가 존재함. M0 완료 후 아래 구조가 됨.

```
Main (Node2D)                      ← main.gd가 _ready()에서 아래 전부 생성
├── GameWorld (Node2D)
│   ├── WallLeft   (StaticBody2D)  ← 코드에서 생성 + 위치 설정
│   ├── WallRight  (StaticBody2D)  ← 코드에서 생성 + 위치 설정
│   ├── Floor      (StaticBody2D)  ← 코드에서 생성 + 위치 설정
│   ├── DangerLine (Area2D)        ← 코드에서 생성 (Y=160, 너비=440px, Layer3/Mask1)
│   └── ObjectContainer (Node2D)  ← spawn된 오브젝트들의 부모
│
├── DropController (Node2D)        ← drop_controller.gd
│   └── DropLine (Line2D)          ← 코드에서 생성
│
└── UI (CanvasLayer)               ← 코드에서 생성
    ├── ScoreLabel      (Label)
    ├── BestLabel       (Label)
    ├── NextLabel       (Label)
    ├── NextPreview     (Control)   ← next_preview.gd, _draw()로 렌더링
    └── GameOverOverlay (Control)
        ├── FinalScoreLabel (Label)
        └── RetryButton     (Button)
```

### MergeObject 내부 (코드에서 생성)

```
MergeObject (RigidBody2D)          ← merge_object.gd
└── setup(grade) 호출 시:
    ├── CollisionShape2D           ← 코드에서 생성 (CircleShape2D)
    └── (렌더링은 _draw()로 처리)
```

> `main.gd`: `_ready()`에서 전체 씬 트리를 코드로 구성. `@onready` 불필요.

---

## 7. 충돌 레이어 (확정)

| 레이어 | 이름 | 사용 노드 |
|--------|------|---------|
| Layer 1 | objects | 낙하/쌓인 RigidBody2D |
| Layer 2 | walls | WallLeft, WallRight, Floor (StaticBody2D) |
| Layer 3 | danger | DangerLine (Area2D) |
| Layer 4 | dropping | 드롭 대기 중 오브젝트 (임시) |

**레이어 마스크 규칙:**
- 쌓인 오브젝트: Layer 1, Mask 1+2 (오브젝트끼리 + 벽/바닥 충돌)
- 드롭 대기 오브젝트: Layer 4, Mask 2 (벽만 충돌, 다른 오브젝트 통과)
  → 드롭 직후 Layer 1으로 전환
- DangerLine: Layer 3, Mask 1 (쌓인 오브젝트만 감지, 대기 중 제외)

---

## 8. 스크립트 구조

### `scripts/object_data.gd`
```gdscript
class_name ObjectData  # 전역 접근 가능

const OBJECTS = [
    { "name": "셔틀콕",    "radius": 20,  "score": 1,  "color": Color.WHITE  },
    { "name": "셔틀콕 통", "radius": 35,  "score": 3,  "color": Color.YELLOW },
    { "name": "라켓",      "radius": 55,  "score": 6,  "color": Color.GREEN  },
    { "name": "신발",      "radius": 75,  "score": 10, "color": Color.ORANGE },
    { "name": "티셔츠",    "radius": 95,  "score": 15, "color": Color.BLUE   },
    { "name": "가방",      "radius": 120, "score": 21, "color": Color.RED    },
]
```
> `class_name` 선언으로 어느 스크립트에서나 `ObjectData.OBJECTS`로 접근

### `scripts/merge_object.gd` (RigidBody2D)
```
- var grade: int
- var is_merging: bool = false
- func setup(g: int)        # grade 설정, shape 크기 적용
- func _on_body_entered()   # 합치기 판정
- signal merged(grade, pos) # GameManager에서 점수 처리용
```

### `scripts/game_manager.gd` (Autoload)
```
- var score: int
- var best_score: int
- var state: String  # "playing" | "game_over"
- func add_score(points)
- func game_over()
- func restart()
- func save_best() / load_best()
```

### `scripts/drop_controller.gd` (Node2D)
```
- var next_grade: int
- var can_drop: bool = true
- @export var object_container: Node2D  ← main.gd에서 주입
- func drop_object()
- func _update_preview()
```

### `scripts/danger_zone.gd` (Area2D)
```
- const GRACE_TIME = 1.5
- var timer: float = 0.0
- var bodies_inside: int = 0
```

### `scripts/main.gd` (Node2D - main.tscn 루트)
```
- 노드 참조 (@onready var ...)
- _ready()에서 시그널 연결
- 게임 로직 없음
```

---

## 9. 물리 설정

| 항목 | 값 |
|------|----|
| 중력 | 980 (Godot 기본) |
| 마찰 | 0.5 |
| 반발 | 0.2 |
| 오브젝트 프리팹 | **단일** `merge_object.tscn` + `setup(grade)` 호출로 크기 결정 |

---

## 10. 합치기 로직 흐름

```
body_entered 수신 (A → B 충돌)
    └─ B.grade == A.grade AND 둘 다 is_merging == false?
            ├─ NO  → 무시
            └─ YES → A.is_merging = B.is_merging = true
                     → call_deferred로 다음 프레임에:
                         둘 다 queue_free()
                         중간 위치에 grade+1 오브젝트 spawn
                         merged 시그널 emit(grade, position)
```

**merged 시그널 구독 흐름:**
```
drop_controller.gd의 spawn_object() 에서:
    var obj = merge_object_scene.instantiate()
    obj.merged.connect(_on_object_merged)  ← spawn 시점에 연결
    object_container.add_child(obj)
    obj.setup(grade)

func _on_object_merged(grade, pos):
    GameManager.add_score(ObjectData.OBJECTS[grade]["score"])
```

---

## 11. 게임 오버 시 드롭 차단 흐름

```
GameManager.game_over() 호출
    → signal game_over_triggered emit
        → DropController._on_game_over() 수신
            → can_drop = false
            → 가이드 라인 숨기기
```

`DropController._process()`에서 드롭 시도 시:
```gdscript
if not can_drop or GameManager.state == "game_over":
    return
```

---

## 12. 데이터 저장

`ConfigFile`로 `user://save.cfg`에 하이스코어 저장.

---

## 13. 마일스톤

| 단계 | 목표 |
|------|------|
| M0 | 코드 중심 리팩터링 (에디터 의존성 제거) |
| M1 | 물리 박스(벽 + 바닥) + 기본 오브젝트 낙하 |
| M2 | 합치기 로직 |
| M3 | 점수 시스템 + 게임 오버 |
| M4 | UI 완성 + 미리보기 |
| M5 | 배드민턴 테마 스프라이트 적용 |
| M6 | 하이스코어 저장 + 사운드 |
| M7 | 밸런싱 + 폴리싱 |

→ 상세: [MILESTONES.md](MILESTONES.md)

---

## 14. 파일 구조

```
res://
├── project.godot        ✅
├── icon.svg             ✅
├── scenes/
│   ├── main.tscn        ✅ (루트 노드 + 스크립트 연결만)
│   └── merge_object.tscn  (루트 노드 + 스크립트 연결만)
├── scripts/
│   ├── object_data.gd   ✅ (class_name ObjectData)
│   ├── merge_object.gd
│   ├── game_manager.gd  ✅ (Autoload 등록됨)
│   ├── drop_controller.gd
│   ├── danger_zone.gd
│   └── main.gd
├── assets/
│   ├── sprites/
│   ├── sounds/
│   └── fonts/
└── docs/
    ├── DESIGN.md        ← 이 파일
    ├── MILESTONES.md
    └── milestones/
```
