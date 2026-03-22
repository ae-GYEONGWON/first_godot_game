# M4: UI 완성 + 미리보기

## 목표
게임에 필요한 모든 UI 요소를 완성하고, 다음 등장 오브젝트 미리보기를 구현한다.
모든 UI 노드는 에디터가 아닌 코드에서 생성한다.

> ⚠️ 현재(M0 진행중)는 main.tscn에 에디터로 구성된 UI가 존재함. M0 완료 후 아래 구조로 전환됨.

## 완료 기준 (Done Criteria)
- [ ] 현재 점수 / 최고 점수가 화면에 표시된다
- [ ] 다음 낙하 오브젝트 미리보기가 상단 HUD에 표시된다
- [ ] 게임 오버 오버레이(최종 점수 + 다시 시작 버튼)가 정상 동작한다
- [ ] 드롭 가이드 선이 벽 안쪽에서만 표시된다
- [ ] UI가 화면 해상도에 맞게 배치된다 (480x854 기준)

## 구현할 씬 / 스크립트

| 파일 | 담당 | 설명 |
|------|------|------|
| `res://scripts/main.gd` | **코드** | CanvasLayer 및 모든 UI 노드를 _ready()에서 생성/배치 |
| `res://scripts/next_preview.gd` | **코드** | Control + _draw()로 다음 오브젝트 렌더링 |

> 에디터에서 UI 노드를 추가하거나 레이아웃을 설정하지 않는다.

## UI 레이아웃 (480x854 세로형)

```
Y=0  ┌──────────────────────────────┐
     │ 점수: 0   [다음:○]   최고: 0 │ ← 상단 HUD (CanvasLayer, 코드로 생성)
Y=80 ├──────────────────────────────┤
     │                              │
     │        게임 영역              │
     │        (440px 너비)           │
     │                              │
Y=854└──────────────────────────────┘
```

- 상단 HUD: ScoreLabel(좌), NextPreview(중앙), BestLabel(우)
- 게임 오버 오버레이: 화면 전체를 덮는 반투명 Control + FinalScoreLabel + RetryButton

## 기술 노트

**UI 노드 생성 방식 (M0 리팩터링 후):**
```gdscript
func _build_ui() -> void:
    var canvas = CanvasLayer.new()
    add_child(canvas)

    score_label = Label.new()
    score_label.position = Vector2(10, 10)
    canvas.add_child(score_label)

    best_label = Label.new()
    best_label.position = Vector2(350, 10)
    canvas.add_child(best_label)

    # NextPreview: next_preview.gd의 class_name NextPreview 필요
    next_preview = NextPreview.new()
    next_preview.position = Vector2(200, 5)
    next_preview.size = Vector2(60, 60)
    canvas.add_child(next_preview)

    # GameOverOverlay
    game_over_overlay = Control.new()
    game_over_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
    game_over_overlay.visible = false
    canvas.add_child(game_over_overlay)

    var bg = ColorRect.new()
    bg.set_anchors_preset(Control.PRESET_FULL_RECT)
    bg.color = Color(0, 0, 0, 0.6)
    game_over_overlay.add_child(bg)

    final_score_label = Label.new()
    final_score_label.position = Vector2(150, 420)
    game_over_overlay.add_child(final_score_label)

    retry_button = Button.new()
    retry_button.text = "다시 시작"
    retry_button.position = Vector2(170, 490)
    game_over_overlay.add_child(retry_button)
```

- **CanvasLayer** 사용으로 UI가 물리 오브젝트와 분리됨
- **NextPreview**: `Control`을 상속한 `next_preview.gd`, `class_name NextPreview` 선언 필수, `_draw()`로 원형 렌더링
- **최고 점수**: M6에서 저장 기능 구현 전까지 세션 내 최고값으로 표시

## 다음 마일스톤 의존성
- M5에서 스프라이트를 교체하면 NextPreview의 _draw() 렌더링도 함께 업데이트
