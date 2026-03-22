# M7: 밸런싱 + 폴리싱

## 목표
게임플레이 밸런스를 조정하고 시각/경험적 완성도를 높인다.

## 완료 기준 (Done Criteria)
- [ ] 합치기 시 파티클 이펙트가 재생된다
- [ ] 점수 팝업(합치기 위치에 점수 숫자 등장, 0.8초 페이드 아웃)이 표시된다
- [ ] 위험선이 시각적으로 명확하게 표시된다 (색상, 깜빡임 등)
- [ ] 게임 오버 시 오버레이가 0.5초에 걸쳐 페이드인된다
- [ ] 드롭 딜레이(0.5초)가 게임 흐름에 자연스럽다
- [ ] 전체 플레이 테스트: 기본 30초 플레이 / 연쇄 합치기 / 위험선 스트레스 테스트

## 폴리싱 항목

### 비주얼
| 항목 | 방법 |
|------|------|
| 합치기 이펙트 | `CPUParticles2D`를 merge_object.gd에서 코드로 생성 |
| 점수 팝업 | `Label` 노드를 합치기 위치에 spawn 후 위로 이동하며 fade |
| 위험선 깜빡임 | danger_zone.gd에서 오브젝트 진입 시 Line2D modulate 애니메이션 |
| 게임 오버 페이드 | game_over_overlay의 ColorRect color.a를 0→0.6으로 tween |

### 밸런싱 체크리스트
- [ ] 낙하 속도: grade 0 오브젝트가 Y=80→Y=820까지 1.5~2.5초 사이에 도달하는가?
- [ ] 드롭 딜레이(0.5초): 연속 클릭 시 10초 내 최대 20개 생성 가능한가?
- [ ] 위험선 유예 시간(1.5초): 불안정한 쌓기 후 1.5초 내 정리 가능한가?
- [ ] 점수 곡선 (1, 3, 6, 10, 15, 21): 등급이 높을수록 보람 있는가?

### 기술 노트

**파티클 이펙트 (코드로 생성, merge_object.gd):**
```gdscript
func _spawn_merge_particle(pos: Vector2) -> void:
    var particles = CPUParticles2D.new()
    particles.position = pos
    particles.amount = 16
    particles.lifetime = 0.6
    particles.initial_velocity_min = 50.0
    particles.initial_velocity_max = 150.0
    particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_CIRCLE
    particles.emission_radius = 20.0
    particles.one_shot = true
    particles.explosiveness = 1.0
    get_parent().add_child(particles)
    await get_tree().create_timer(particles.lifetime + 0.1).timeout
    particles.queue_free()
```

**점수 팝업:**
```gdscript
func spawn_score_popup(pos: Vector2, points: int) -> void:
    var label = Label.new()
    label.text = "+" + str(points)
    label.position = pos
    add_child(label)
    var tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(label, "position:y", pos.y - 60, 0.8)
    tween.tween_property(label, "modulate:a", 0.0, 0.8)
    await tween.finished
    label.queue_free()
```

**게임 오버 페이드 (main.gd):**
```gdscript
func _on_game_over() -> void:
    game_over_overlay.visible = true
    final_score_label.text = "최종 점수: %d" % GameManager.score
    var bg = game_over_overlay.get_child(0)  # ColorRect
    bg.color.a = 0.0
    var tween = create_tween()
    tween.tween_property(bg, "color:a", 0.6, 0.5)
```

## 다음 마일스톤 의존성
- 없음 (최종 단계)
