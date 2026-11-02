---
name: pycapcut-mac
description: >-
  macOS(Apple Silicon)에서 Python 라이브러리 pycapcut으로 CapCut/剪映 드래프트를 만들거나 디버깅할 때 사용.
  DraftFolder·ScriptFile 생성, 영상·오디오·텍스트 세그먼트 추가, 자막 위치, 시간 범위, 전환·애니메이션·효과를 다루거나,
  드래프트가 빈 화면으로 열림·목록에서 사라짐·시간이 어긋남·미디어 접근 불가 같은 증상이 있을 때 트리거.
  whisper ASR 연동(동시 실행 시 segfault), 한국어 자막 줄바꿈, 맥에서 MP4 내보내기가 안 되는 이유도 다룬다.
---

# 맥에서 pycapcut으로 CapCut 드래프트 만들기

[pycapcut](https://github.com/GuanYixuan/pyCapCut)은 CapCut 드래프트 폴더를 코드로 만든다. 맥에서도 저장은 잘 되지만,
**저장이 됐다고 열리는 건 아니다.** 함정은 대부분 API가 아니라 단위·파일 형식·경로·플랫폼 제약에 있다.

> **원칙: 오류 없이 저장된 드래프트는 검증된 게 아니다.** 검증은 CapCut에서 열어 재생해 보는 것이다.

## 설치
```bash
python3.11 -m venv .venv && source .venv/bin/activate
pip install pycapcut
brew install libmediainfo   # pymediainfo가 런타임에 이 dylib를 불러온다 — 없으면 클립 길이 읽을 때 실패
```
`uiautomation`(GUI 자동 내보내기용)은 Windows 전용이라 맥에선 설치되지 않는다.

## 1. 드래프트 폴더 위치
```
~/Movies/CapCut/User Data/Projects/com.lveditor.draft/          # CapCut
~/Movies/JianyingPro/User Data/Projects/com.lveditor.draft/      # 剪映
```
- CapCut을 **한 번 이상 실행해야** 생긴다. 없으면 실행 → 빈 프로젝트 하나 만들고 닫게 안내한다.
- 경로는 하드코딩하지 말고 `os.path.expanduser`로 풀고, 없으면 명확한 오류를 낸다.

## 2. 시간은 마이크로초 — 가장 흔한 실수
- 모든 시간은 µs 정수다. `tim("1.5s") == 1_500_000`. 직접 곱하지 말고 `tim()`을 쓴다.
- **`trange(start, duration)`의 두 번째 인자는 끝 시각이 아니라 길이다.** `trange("10s", "5s")`는 10→15초.
  세그먼트가 0초에 겹쳐 쌓이면 거의 항상 이 문제다.
- `target_timerange`(타임라인 위치)와 `source_timerange`(원본에서 쓰는 구간)를 구분한다. 배속을 걸면 둘의 길이가 달라진다.
- JSON을 직접 볼 때 "1000배 커 보이는" 값이 정상이다. `5.0`처럼 초처럼 보이는 값이 버그다.

## 3. 세그먼트 조립 순서의 함정
- **전환·영상 등장/퇴장 애니메이션은 `add_segment` 전에 붙인다.** 이들은 세그먼트를 트랙에 넣는 순간 재료로 등록되므로,
  넣은 뒤에 붙이면 저장은 되지만 CapCut에서 나타나지 않는다.
- 전환은 앞쪽 세그먼트에 붙인다 (`seg_a.add_transition(...)`).
- **같은 종류 트랙이 2개 이상이면 트랙마다 이름을 주고**, `add_segment(seg, track_name)`으로 지정한다. 안 하면 NameError.
  오버레이 트랙은 `relative_index`로 쌓는 순서를 정한다.
- 흔들림 같은 영상 효과를 효과 트랙에 걸면 그 시간대 전체(자막 오버레이 포함)에 걸린다. 한 컷에만 걸려면 `seg.add_effect(...)`.

## 4. 자막 위치와 한국어 줄바꿈
```python
cc.TextSegment("자막", trange("0s", "3s"),
    style=cc.TextStyle(size=8.0, color=(1.0, 1.0, 1.0)),
    clip_settings=cc.ClipSettings(transform_y=-0.8))   # 음수 = 화면 아래쪽
```
- `transform_y`는 대략 [-1, 1] 정규화 좌표. **음수가 아래, 양수가 위.** 하단 자막은 약 `-0.8`.
- CapCut 내장 폰트 목록에 쓸 만한 한글 폰트가 적다. 디자인이 중요하면 시스템 폰트로 자막을 투명 PNG로 렌더링해
  오버레이 영상 트랙에 올리는 방법이 확실하다.
- **의존명사 앞에서 줄을 바꾸지 않는다.** `것, 수, 때, 줄, 데, 바, 만큼, 뿐, 채, 듯, 지`와 단위 명사(`개/명/번/원/시/분`)는
  앞 단어에 붙인다. 어절 단위로 끊고 한 줄 12~18자, 최대 2줄.

## 5. 음성 인식(ASR)은 직렬로
`whisper`·`faster-whisper`·`mlx-whisper` 내부의 numba 커널은 **여러 스레드에서 동시에 부르면 segfault**가 난다.
```python
ASR_LOCK = asyncio.Lock()

async def transcribe(path):
    async with ASR_LOCK:                                  # 한 번에 하나만
        return await asyncio.to_thread(_run_whisper, path)  # 이벤트 루프는 막지 않는다
```
- 결과는 수정 시각이 아니라 **파일 내용 해시**로 캐시한다 (같은 파일을 다시 올리면 mtime이 바뀐다).
- 무음 구간에서 생기는 환각(같은 문장 반복, 같은 글자 연속, 방송 끝맺음 같은 상투 문구)은 후처리로 걸러낸다.

## 6. 최신 CapCut이 드래프트를 읽게 만들기
pycapcut 0.0.3은 타임라인을 `draft_content.json`으로 쓰고 Windows 6.7.0 버전으로 표시한다.
최신 맥 CapCut(8.7에서 확인, 9.x는 이전 형식을 자동 변환)은 **`draft_info.json`을 읽는다** — 그래서 목록엔 보이는데 열면 빈 프로젝트가 된다.
스키마는 거의 같으므로 저장 후 후처리로 해결한다.

1. `draft_content.json`을 읽어 `new_version`·`platform`·`last_modified_platform`을 설치된 CapCut이 쓰는 값으로 바꾼다
   (같은 맥에서 CapCut으로 만든 드래프트에서 한 번 복사해 재사용).
2. CapCut이 추가하는 최상위 키(8.7 기준 `draft_type`, `function_assistant_info`, `smart_ads_info`,
   `uneven_animation_template_info`)를 넣는다.
3. `draft_info.json`으로 저장하고 `draft_content.json`은 지운다.
4. `draft_meta_info.json`의 `tm_duration`을 타임라인 길이(µs)로 (안 하면 목록에 00:00).
5. 보조 파일을 깐다: `draft_agency_config.json`, `draft_biz_config.json`, `performance_opt_info.json`,
   `attachment_editing.json`, `timeline_layout.json`, `draft_virtual_store.json`과 빈 폴더
   `Resources adjust_mask common_attachment matting qr_upload smart_crop`. 없으면 비어 있는 프로젝트로 취급된다.

CapCut이 업데이트돼서 다시 깨지면 **추측하지 말고** CapCut으로 빈 프로젝트를 하나 만들어 폴더를 diff한다 → `references/draft-schema.md`.

## 7. 마스터 목록(root_meta_info.json)에 등록
`com.lveditor.draft/root_meta_info.json`에 없는 드래프트는 다음 실행 때 **`.recycle_bin/`으로 치워진다.**
처음 설치 직후엔 외부 폴더도 자동 인식돼서 잘 되는 것처럼 보이다가, 목록 파일이 생긴 뒤부터 사라진다.

- 형태: `{"all_draft_store": [...], "draft_ids": <정수 카운터>, "root_path": "..."}` — `draft_ids`는 리스트가 아니라 정수.
- 항목은 실제 항목의 필드를 복사한 뒤 `draft_name`, `draft_fold_path`, `draft_json_file`, `draft_cover`, `draft_root_path`,
  `tm_duration`, `tm_draft_create/modified`를 채운다.
- **id 함정**: pycapcut은 모든 드래프트에 같은 `draft_id`와 빈 `draft_name`을 쓴다. 그대로 두면 하나만 보이고 이름이 비어 있다.
  - `draft_meta_info.json`의 `draft_name` = 폴더 이름
  - 새 대문자 UUID를 `draft_meta_info.json`의 `draft_id`와 목록 항목 id에 **똑같이**
  - `draft_info.json`의 `id`는 **별도의** 새 UUID
- **CapCut이 꺼진 상태에서** 쓴다. 켜져 있으면 종료할 때 메모리의 목록으로 덮어쓴다.

## 8. 미디어는 드래프트 폴더 안에
샌드박스 때문에 CapCut은 임의 경로의 파일을 읽지 못한다("파일에 액세스할 수 없음"). 원본을 드래프트 폴더 안
(`<draft>/materials/…`)에 두고 그 경로로 재료를 만든다. 같은 볼륨이면 복사 대신 하드링크로 용량을 아낀다.
HEIC 사진은 `sips`로 JPG 변환 후 넣는다.

## 9. 맥에선 MP4 자동 내보내기가 안 된다
자동 내보내기는 Windows CapCut GUI 조작(`uiautomation`)이 필요하다. 맥의 결과물은 **드래프트 자체**이고,
내보내기는 CapCut에서 직접 한다. 기능 누락으로 오해하지 않게 처음에 알린다.

## 최소 예제
```python
import os, pycapcut as cc
from pycapcut import trange

folder = cc.DraftFolder(os.path.expanduser("~/Movies/CapCut/User Data/Projects/com.lveditor.draft"))
script = folder.create_draft("demo", 1080, 1920, allow_replace=True)
script.add_track(cc.TrackType.video).add_track(cc.TrackType.text)

clip = cc.VideoSegment("<draft>/materials/clip.mp4", trange("0s", "4s"))   # 두 번째 인자 = 길이
script.add_segment(clip)
script.add_segment(cc.TextSegment("자막", trange("0s", "4s"),
                   clip_settings=cc.ClipSettings(transform_y=-0.8)))
script.save()   # 이후 6·7단계 후처리 → CapCut에서 열어 재생해야 검증 끝
```

## 문제가 생기면 이 순서로
1. 열리긴 하나? → `draft_info.json` 변환·보조 파일·버전 표시 (6)
2. 목록에 남아 있나? → 마스터 목록 등록·id (7)
3. 미디어가 보이나? → 드래프트 폴더 안 경로 (8)
4. 시간이 맞나? → µs·길이 vs 끝 시각 (2)
5. 전환·애니메이션이 보이나? → `add_segment` 전에 붙였나 (3)
6. 자막 위치·줄바꿈 → `transform_y` 부호, 의존명사 (4)
