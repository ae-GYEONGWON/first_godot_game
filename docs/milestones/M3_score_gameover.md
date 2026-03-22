# M3: 점수 시스템 + 게임 오버

## 목표
합치기 이벤트에 따라 점수를 누적하고, 위험선 초과 시 게임 오버를 처리하는 시스템을 구현한다.

## 완료 기준 (Done Criteria)
- [ ] 오브젝트 합치기 시 등급에 따른 점수가 누적된다
- [ ] 화면에 현재 점수와 최고 점수가 실시간으로 표시된다
- [ ] 위험선 위에 오브젝트가 1.5초 이상 있으면 게임 오버가 발생한다
- [ ] 게임 오버 시 최종 점수가 표시된다
- [ ] 다시 시작 버튼으로 게임이 초기화된다

## 구현할 씬 / 스크립트

| 파일 | 담당 | 설명 |
|------|------|------|
| `res://scripts/game_manager.gd` | **코드** | Autoload 싱글톤, 점수/상태 관리 |
| `res://scripts/danger_zone.gd` | **코드** | 위험선 오버랩 감지, 타이머, 게임 오버 트리거 |
| `res://scripts/main.gd` | **코드** | 게임 오버 오버레이 노드를 _ready()에서 코드로 생성 |

## 기술 노트

**GameManager (Autoload) 전체 구조:**
```gdscript
signal score_changed(new_score: int)
signal game_over_triggered

var score: int = 0
var best_score: int = 0
var state: String = "playing"  # "playing" | "game_over"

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
    game_over_triggered.emit()

func restart() -> void:
    score = 0
    state = "playing"
    get_tree().reload_current_scene()
```

**위험선 로직:**
- `DangerLine`은 `Area2D`로 구성, collision_layer=3, collision_mask=1
- `body_entered` / `body_exited` 로 오브젝트 진입/이탈 추적
- 진입 오브젝트가 1개 이상이면 타이머 카운트 시작
- `GRACE_TIME = 1.5`초 경과 시 `GameManager.game_over()` 호출
- 오브젝트가 모두 이탈하면 타이머 리셋
- `GameManager.state == "game_over"` 시 타이머 진행 중단 (중복 트리거 방지)

**게임 오버 시 드롭 차단:**
- `GameManager`의 `game_over_triggered` 시그널 emit
- `DropController`가 시그널 수신 → `can_drop = false`, 프리뷰 삭제, 가이드라인 숨김

**게임 재시작:**
- `get_tree().reload_current_scene()` 으로 간단하게 처리

## 다음 마일스톤 의존성
- M4에서 UI를 코드로 생성하며 점수 표시를 개선함
