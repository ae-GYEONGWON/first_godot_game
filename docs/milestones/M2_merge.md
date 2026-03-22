# M2: 합치기 로직

## 목표
같은 등급의 오브젝트끼리 충돌 시 다음 단계 오브젝트로 합쳐지는 핵심 메카닉을 구현한다.

## 완료 기준 (Done Criteria)
- [ ] 같은 등급 두 오브젝트가 충돌하면 하나로 합쳐진다
- [ ] 합쳐진 위치(중간 지점)에 다음 등급 오브젝트가 생성된다
- [ ] 최종 단계(가방)는 더 이상 합쳐지지 않는다
- [ ] 합치기 중복 실행 방지(`is_merging` 플래그)가 작동한다
- [ ] 연쇄 합치기(합쳐진 오브젝트가 또 다른 오브젝트와 합쳐짐)가 정상 작동한다

## 구현할 씬 / 스크립트

| 파일 | 담당 | 설명 |
|------|------|------|
| `res://scripts/merge_object.gd` | **코드** | 충돌 감지, 합치기 처리, is_merging 플래그 |

## 기술 노트

**합치기 흐름:**
```
body_entered 시그널 수신
    └─ 상대방도 같은 grade? AND 둘 다 is_merging == false?
            ├─ NO  → 무시
            └─ YES → 둘 다 is_merging = true
                        → 중간 위치 계산 (position + other.position) / 2
                        → call_deferred("_do_merge") 로 현재 물리 스텝 완료 후 실행
                            → 둘 다 queue_free()
                            → grade+1 오브젝트를 중간 위치에 spawn
                            → merged 시그널 emit
```

- **중복 방지**: `body_entered`는 양쪽에서 모두 발생하므로 먼저 처리한 쪽이 `is_merging = true`로 잠금
- **spawn 타이밍**: `call_deferred("_do_merge", ...)`로 현재 물리 스텝 완료 후 안전하게 두 오브젝트 삭제 및 새 오브젝트 생성. collision 엔진 상태 불일치 방지
- **최종 단계 처리**: `grade == ObjectData.OBJECTS.size() - 1` 이면 합치기 스킵
- **시그널 구독**: spawn 시점에 `drop_controller`가 `obj.merged.connect(_on_object_merged)` 연결
  → `_on_object_merged(grade, pos)`에서 `GameManager.add_score()` 호출

**연쇄 합치기 시그널 처리:**
- `_do_merge()`에서 새 오브젝트 생성 후, 기존 오브젝트의 merged 구독자를 새 오브젝트에 상속:
  ```gdscript
  for conn in merged.get_connections():
      new_obj.merged.connect(conn["callable"])
  ```
- 이를 통해 연쇄 합치기 시에도 점수 처리가 자동 누적됨

## M0 리팩터링 체크리스트
- [ ] drop_controller.gd의 `@export var object_container` 제거 → `_ready()`에서 직접 참조
- [ ] `$DropLine` 참조 제거 → var로 보관한 Line2D 사용

## 다음 마일스톤 의존성
- `merged` 시그널 구독 및 점수 처리는 `drop_controller.gd`에서 담당 (spawn 시점에 연결)
- M2 로직이 동작하려면 `GameManager.add_score()`가 필요 → M3과 동시에 또는 M3 먼저 구현 권장
