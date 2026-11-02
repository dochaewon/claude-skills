---
name: path-mvp
description: >-
  하나의 Next.js(Vercel) 프로젝트 안에 작은 서비스 아이디어를 경로 단위(/meeting, /quiz 같은)로 MVP로 추가할 때 사용.
  "새 MVP 만들어줘", "/xxx 서비스 추가해줘", "아이디어 빠르게 만들어서 검증하자", "MVP 랩에 하나 더" 같은 요청에서 트리거.
  기능별로 격리된 구조로 화면·로직을 만들고, 공통 분석 이벤트를 붙이고, 검증 후 배포까지 한다.
---

# 경로 단위 MVP 추가

아이디어마다 새 저장소·서버·도메인을 만들지 않고, 하나의 프로젝트에 경로로 붙여 **하루 안에 실사용자 반응을 본다**.
공통 인프라(배포·분석·UI 프리미티브)는 한 번만 만들고, 각 MVP는 서로 의존하지 않게 격리한다.

## 시작 전
- 저장소의 `HANDOFF.md`·`AGENTS.md`·`CLAUDE.md`를 먼저 읽는다. 프레임워크 버전이 학습 데이터와 다를 수 있으니
  Next.js라면 `node_modules/next/dist/docs/`의 해당 가이드를 확인한다.
- 컨셉을 한 줄로 정리한다: **누가, 어떤 순간에, 무엇을 얻고 가는가.** 전문 SaaS가 아니어도 된다 — 가볍고 공유하고 싶으면 충분하다.
- 서버·AI·DB 없이 되는 방법을 먼저 찾는다(결정론적 계산 + 좋은 시각화). 꼭 필요할 때만 붙인다.

## 구조
```
app/{key}/           라우트·화면 (서비스 전용 layout 가능)
app/api/{key}/       서비스 전용 API (선택)
features/{key}/      데이터·로직·전용 컴포넌트·훅 — 이 서비스만 쓴다
components/ui        공유 UI 프리미티브
lib/analytics        공통 이벤트 전송 (모든 이벤트에 service_key 포함)
lib/services/registry.ts   서비스 목록의 단일 소스
```
추가는 4단계: `app/{key}` → `features/{key}` → registry에 한 줄 등록 → (선택) `app/api/{key}`.
**MVP끼리 서로의 코드를 import하지 않는다.** 공유가 필요하면 `components/`나 `lib/`로 올린다.

## 반드시 넣을 것
- **분석 이벤트**: 닫힌 공통 이벤트 집합(`service_view · start · step_view · option_selected · complete · share · restart`)만 쓴다.
  그러면 MVP끼리 퍼널을 같은 기준으로 비교할 수 있다.
- **공유 장치**: 결과 공유 버튼, 서비스별 OG 이미지·제목.
- **문구**: 짧고 결과를 말하는 문구, 번역투·AI 티 금지 (`ko-ux-writing` 스킬).
- **정직한 숫자**: 데이터가 모이기 전엔 가짜 수치를 하드코딩하지 않고 빈 상태를 보여준다. 표본이 작으면 비교하지 않는다.
- **개인정보**: 받는 것은 최소로, 이유와 저장 위치는 사실대로 적는다.

## 검증 → 배포
1. 순수 로직은 단위 테스트(vitest), 그다음 타입 체크 + 린트 + 프로덕션 빌드.
2. 개발 서버를 띄워 모바일 폭(375px)으로 처음부터 끝까지 직접 눌러 본다.
3. `HANDOFF.md`의 상태 표·서비스 목록을 갱신한다 (`handoff-doc` 스킬).
4. 커밋 → 기본 브랜치 푸시 → 자동 배포 → 배포 URL에서 다시 확인.

## 트러블슈팅: Vercel "Deployment was blocked"
빌드 로그 없이 막히면 빌드 실패가 아니라 **커밋 작성자가 Vercel 팀 멤버로 인식되지 않은 것**이다.
Hobby 플랜은 최초 import 배포는 실행하지만, 이후 Git push 배포는 Vercel 계정과 연결된 이메일로 작성된 커밋만 실행한다.
```bash
git config user.email <Vercel 계정에 연결된 이메일>
git commit --allow-empty -m "chore: redeploy with corrected commit author"
git push
```

## 완료 조건
- 테스트·타입 체크·빌드 통과, 배포 URL에서 핵심 흐름이 끝까지 동작.
- 분석 이벤트가 실제로 찍히는 것을 확인 (로그나 분석 도구에서).
- 인수인계 문서 갱신.
