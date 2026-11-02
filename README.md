# claude-skills

실무에서 반복되는 작업을 [Claude Code](https://docs.claude.com/en/docs/claude-code) 스킬로 만들어 둔 모음입니다.
한 번 겪은 시행착오와 판단 기준을 문서로 고정해 두면, 다음부터는 AI가 같은 실수 없이 같은 품질로 일을 처리합니다.

[![validate](https://github.com/dochaewon/claude-skills/actions/workflows/validate.yml/badge.svg)](https://github.com/dochaewon/claude-skills/actions/workflows/validate.yml)

## 스킬 목록

### 개발 워크플로
| 스킬 | 하는 일 |
|---|---|
| [`git-commit`](skills/git-commit/SKILL.md) | 변경을 분석해 Conventional Commits 메시지로 커밋. 무관한 변경은 원자적 커밋으로 분리 |
| [`laravel-api-endpoint`](skills/laravel-api-endpoint/SKILL.md) | Route → FormRequest → Controller → Service → Resource 계층으로 API 추가, Feature 테스트까지 |
| [`path-mvp`](skills/path-mvp/SKILL.md) | 하나의 Next.js/Vercel 프로젝트에 경로 단위 MVP를 격리 구조로 추가 → 검증 → 배포 |
| [`handoff-doc`](skills/handoff-doc/SKILL.md) | 다음 사람·다음 AI 세션을 위한 인수인계 문서(HANDOFF.md) 작성·갱신 |

### 운영
| 스킬 | 하는 일 |
|---|---|
| [`ops-incident-report`](skills/ops-incident-report/SKILL.md) | 로그·인프라 이벤트로 타임라인과 근본 원인을 찾고, 비개발자용 보고 글 작성 |

### 제품·UX
| 스킬 | 하는 일 |
|---|---|
| [`dogfooding`](skills/dogfooding/SKILL.md) | 처음 온 사용자 입장에서 실제 브라우저로 서비스를 써 보고 심각도별 개선안 문서화 |
| [`ko-ux-writing`](skills/ko-ux-writing/SKILL.md) | 한국어 화면 문구에서 번역투·AI 티를 걷어내고 짧고 행동 중심의 문구로 |

### 미디어 자동화
| 스킬 | 하는 일 |
|---|---|
| [`short-form-reel`](skills/short-form-reel/SKILL.md) | 클립 여러 개 → 15~30초 세로 숏폼. 장면 격자·전사로 적은 토큰만 써서 컷을 고르고 CapCut 드래프트로 빌드 |
| [`pycapcut-mac`](skills/pycapcut-mac/SKILL.md) | 맥에서 pycapcut으로 CapCut 드래프트를 만들 때의 함정 정리 (µs 단위, 파일 형식 변환, 마스터 목록, 샌드박스, ASR 동시성) |

## 스킬을 이렇게 씁니다

모든 스킬은 같은 원칙으로 작성합니다.

1. **트리거가 구체적이다** — `description`에 실제로 쓰는 말("커밋해줘", "도그푸딩 해줘")을 넣어 필요한 순간에만 자동으로 불리게 합니다.
2. **절차와 판단 기준을 분리한다** — 무엇을 어떤 순서로 하는지(절차)와 무엇이 좋은 결과인지(규칙)를 따로 적습니다.
3. **완료 조건이 있다** — "저장됐다"가 아니라 "열어서 재생된다", "배포 URL에서 동작한다"처럼 확인 가능한 조건으로 끝냅니다.
4. **겪은 실패를 기록한다** — 공식 문서에 없는, 직접 부딪혀 확인한 함정을 증상 → 원인 → 해결로 남깁니다.
5. **되돌릴 수 없는 행동은 멈춘다** — 푸시·결제·외부 전송·게시는 사용자 확인 후에만 합니다.
6. **비밀값과 내부 정보를 담지 않는다** — 키·계정·서버 주소·사내 규칙은 넣지 않고, 일반화한 패턴만 남깁니다.

새 스킬은 [`templates/SKILL.md`](templates/SKILL.md)를 복사해서 시작합니다.

## 설치

```bash
git clone https://github.com/dochaewon/claude-skills.git ~/repos/claude-skills
cd ~/repos/claude-skills

./scripts/install.sh                         # 전체를 ~/.claude/skills 에 연결 (모든 프로젝트에서 사용)
./scripts/install.sh git-commit dogfooding   # 일부만
./scripts/install.sh --project ~/code/my-app # 특정 프로젝트의 .claude/skills 에 연결
```
심볼릭 링크로 연결하므로 `git pull`만 하면 스킬도 최신으로 바뀝니다. 같은 이름의 폴더가 이미 있으면 덮어쓰지 않고 건너뜁니다.

설치 후 Claude Code에서 관련 작업을 요청하면 `description`을 보고 자동으로 불리고, `/git-commit`처럼 직접 부를 수도 있습니다.

## 구조

```
skills/<이름>/SKILL.md        스킬 본문 (frontmatter: name, description)
skills/<이름>/references/     필요할 때만 읽는 긴 참고 자료
templates/SKILL.md            새 스킬 템플릿
scripts/install.sh            스킬 연결
scripts/validate.sh           frontmatter·폴더 이름·비밀값 패턴 검사 (CI에서도 실행)
```

## 검사

```bash
./scripts/validate.sh
```
- `name`이 폴더 이름과 같은지, `description`이 있는지
- 키·토큰·사설 IP·이메일 같은 비밀값 패턴이 없는지

푸시와 PR마다 GitHub Actions에서 같은 검사가 돌아갑니다.

