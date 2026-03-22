# M6: 하이스코어 저장 + 사운드 이펙트

## 목표
게임 종료 후에도 하이스코어가 유지되도록 저장하고, 합치기/게임오버 효과음을 추가한다.

## 완료 기준 (Done Criteria)
- [ ] 하이스코어가 게임 종료 후 재시작해도 유지된다
- [ ] 오브젝트 합치기 시 효과음이 재생된다
- [ ] 게임 오버 시 효과음이 재생된다
- [ ] 오브젝트 낙하 시 효과음이 재생된다 (선택)

## 구현할 씬 / 스크립트

| 파일 | 담당 | 설명 |
|------|------|------|
| `res://scripts/game_manager.gd` | **코드** | save_best() / load_best() 함수 추가 |
| `res://scripts/main.gd` | **코드** | AudioStreamPlayer 노드를 _ready()에서 코드로 생성 |
| `res://assets/sounds/` | **자동** | 사운드 파일 복사 후 Godot가 자동 Import |

## 기술 노트

**하이스코어 저장 (`ConfigFile` 사용):**
```gdscript
const SAVE_PATH = "user://save.cfg"

func save_best() -> void:
    var config = ConfigFile.new()
    config.set_value("score", "best", best_score)
    config.save(SAVE_PATH)

func load_best() -> void:
    var config = ConfigFile.new()
    if config.load(SAVE_PATH) == OK:
        best_score = config.get_value("score", "best", 0)
```

**호출 타이밍:**
- `load_best()`: game_manager.gd의 `_ready()` (게임 시작 시 최고 점수 로드)
- `save_best()`: `game_over()` 내부에서 호출 (게임 오버 시 저장)

```gdscript
func _ready() -> void:
    load_best()

func game_over() -> void:
    if state == "game_over":
        return
    state = "game_over"
    save_best()  # ← 게임 종료 시 저장
    game_over_triggered.emit()
```

**AudioStreamPlayer 코드 생성 (main.gd):**
```gdscript
var audio_player: AudioStreamPlayer

func _build_audio() -> void:
    audio_player = AudioStreamPlayer.new()
    add_child(audio_player)

func play_merge_sound(grade: int) -> void:
    audio_player.stream = load("res://assets/sounds/merge.ogg")
    audio_player.pitch_scale = 1.0 + grade * 0.1
    audio_player.play()

func play_game_over_sound() -> void:
    audio_player.stream = load("res://assets/sounds/game_over.ogg")
    audio_player.pitch_scale = 1.0
    audio_player.play()
```

**사운드 파일 구조:**
```
res://assets/sounds/
  - merge.ogg      (합치기 효과음)
  - game_over.ogg  (게임 오버 효과음)
  - drop.ogg       (낙하 효과음, 선택)
```

**무료 효과음 출처:** Freesound.org, ZapSplat

## 다음 마일스톤 의존성
- 없음
