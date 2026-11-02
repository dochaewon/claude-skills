# CapCut 드래프트 폴더 — 스키마 메모

드래프트가 저장은 되는데 CapCut에서 이상하게 동작할 때(빈 타임라인, 목록에서 사라짐, 시간 어긋남),
또는 JSON을 직접 고치고 싶을 때 읽는다.

> **추측하지 말고 확인한다.** CapCut의 파일 형식은 앱 버전마다 바뀌고, CapCut(글로벌)과 剪映(중국판)도 다르다.
> 기준은 언제나 "같은 맥에서 CapCut이 직접 만든 드래프트"다. 아래 내용은 지도이지 계약이 아니다.

## 드래프트 폴더 구성 (CapCut 8.7 macOS에서 확인)
`.../com.lveditor.draft/<드래프트 이름>/`

| 파일 | 만드는 쪽 | 역할 |
|---|---|---|
| `draft_info.json` | CapCut (pycapcut 출력을 변환) | 타임라인: 트랙·세그먼트·재료·시간 범위·효과 |
| `draft_content.json` | pycapcut 0.0.3 | 옛 이름. 최신 CapCut은 읽지 않으므로 `draft_info.json`으로 바꾼다 |
| `draft_meta_info.json` | 둘 다 | 목록용 메타: id·이름·표지·생성/수정 시각·길이(`tm_duration`) |
| `draft_agency_config.json` 등 보조 파일 | CapCut | 없으면 빈 프로젝트로 취급 (SKILL.md 6절 목록) |
| `materials/` (직접 만든 폴더) | 우리 | 샌드박스 안에 둔 원본 미디어 |

상위 폴더의 `root_meta_info.json`이 전체 드래프트 목록이다. 여기 없는 폴더는 다음 실행 때 휴지통(`.recycle_bin/`)으로 옮겨진다.

## id 관계
```
root_meta_info.json 항목 id  ==  draft_meta_info.json draft_id   (같아야 함)
draft_info.json id           !=  위의 draft_id                   (별도 UUID)
```

## 타임라인 JSON에서 자주 걸리는 부분
- **모든 시간은 µs 정수.** 세그먼트 `target_timerange`는 `{"start": µs, "duration": µs}` — 끝 시각 필드는 없다.
  `4000000`은 4초, `4`는 사실상 0초이며 초 단위를 넣은 흔적이다.
- 각 세그먼트는 `materials`에 있는 재료 id를 참조한다. 없는 id를 가리키면 빈 화면이 된다.
- 전환·영상 애니메이션도 재료로 등록돼야 보인다 — pycapcut은 `add_segment` 시점에 등록하므로 그 전에 붙여야 한다.
- 한 트랙 안에서 `start..start+duration`이 겹치면 안 된다. 겹치면 대개 `trange`에 끝 시각을 넣은 것이다.
- 캔버스 크기(`canvas_config`)가 소스 비율과 다르면 레터박스가 생기거나 `transform` 값이 화면 밖으로 나간다.

## 좌표
- `transform_x` / `transform_y`는 정규화 좌표. `transform_y` **음수 = 아래**, 양수 = 위. 대략 [-1, 1].
- 확대·회전은 세그먼트의 clip 설정에 함께 있다 (`ClipSettings`).

## 디버깅 순서
1. 저장 후 `python -m json.tool draft_info.json`으로 연다.
2. 세그먼트 `duration`이 백만 단위인지 확인한다 (작으면 초를 넣은 버그).
3. 모든 세그먼트의 재료 id가 `materials`에 있는지 확인한다.
4. 같은 트랙의 세그먼트가 겹치지 않는지 확인한다.
5. CapCut이 직접 만든 빈 프로젝트 폴더와 `diff -r`로 파일 목록·최상위 키를 비교한다.
6. JSON이 맞아 보이면 CapCut에서 열어 **재생한다** — 이게 진짜 검증이다.
