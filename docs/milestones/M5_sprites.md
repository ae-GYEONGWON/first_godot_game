# M5: 배드민턴 테마 스프라이트 적용

## 목표
임시 색상 원형 대신 배드민턴 용품 스프라이트를 적용해 게임의 시각적 테마를 완성한다.

## 완료 기준 (Done Criteria)
- [ ] object_data.gd의 각 등급에 texture 경로가 추가됨
- [ ] merge_object.gd의 _draw()가 texture 렌더링 처리 (Sprite2D 노드 불필요)
- [ ] 스프라이트 크기가 물리 충돌체(CircleShape2D) 반지름과 일치한다
- [ ] 배경 이미지 또는 배경 색상이 적용된다
- [ ] UI 폰트/아이콘이 배드민턴 테마에 맞게 조정된다

## 에셋 목록

| grade | 이름 | 파일명 | 크기(px) | 비고 |
|-------|------|--------|---------|------|
| 0 | 셔틀콕 | `shuttlecock.png` | 40x40 | 반지름 20 → 지름 40 |
| 1 | 셔틀콕 통 | `shuttlecock_tube.png` | 70x70 | 반지름 35 → 지름 70 |
| 2 | 라켓 | `racket.png` | 110x110 | 반지름 55 → 지름 110 |
| 3 | 신발 | `shoes.png` | 150x150 | 반지름 75 → 지름 150 |
| 4 | 티셔츠 | `tshirt.png` | 190x190 | 반지름 95 → 지름 190 |
| 5 | 가방 | `bag.png` | 240x240 | 반지름 120 → 지름 240 |

## 담당 구분

| 작업 | 담당 |
|------|------|
| PNG 파일을 `assets/sprites/`에 배치 | 파일 복사 |
| Godot Import 자동 감지 | **자동** (파일 복사 시 Godot가 자동 처리) |
| `object_data.gd`에 texture 경로 등록 | **코드** |
| `merge_object.gd`의 `_draw()`에서 texture 렌더링 | **코드** |

> Sprite2D 노드 추가 불필요. 에디터 작업 없음.

## 기술 노트

**object_data.gd 수정 (texture 경로 추가):**
```gdscript
const OBJECTS = [
    { "name": "셔틀콕",    "radius": 20,  "score": 1,  "color": Color.WHITE,
      "texture": "res://assets/sprites/shuttlecock.png" },
    { "name": "셔틀콕 통", "radius": 35,  "score": 3,  "color": Color.YELLOW,
      "texture": "res://assets/sprites/shuttlecock_tube.png" },
    # ... 나머지 등급
]
```

**merge_object.gd의 _draw() 수정:**
```gdscript
func _draw() -> void:
    var data = ObjectData.OBJECTS[grade]
    if data.has("texture"):
        var tex = load(data["texture"])
        if tex:
            var r = data["radius"]
            draw_texture_rect(tex, Rect2(-r, -r, r * 2, r * 2), false)
            return
    # Fallback: texture 없거나 로드 실패 시 색상 원
    draw_circle(Vector2.ZERO, data["radius"], data["color"])
```

- **CircleShape2D는 변경 불필요** (물리는 반지름 기반, 렌더링과 독립)
- **폴백 처리**: texture 경로 미등록 또는 로드 실패 시 기존 color 원으로 자동 처리

**스프라이트 제작 방법 (옵션):**
1. AI 이미지 생성 (DALL-E, Stable Diffusion) → PNG 배경 제거
2. 무료 아이콘 사이트 (Flaticon, OpenGameArt) 활용
3. Godot에서 직접 폴리곤/Path2D로 간단히 제작

## 다음 마일스톤 의존성
- 없음 (독립적으로 에셋 교체)
