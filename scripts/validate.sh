#!/usr/bin/env bash
# 모든 스킬의 frontmatter와 비밀값 패턴을 검사한다. 실패하면 0이 아닌 값으로 끝난다.
set -uo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

for dir in "$repo"/skills/*/; do
  name="$(basename "$dir")"
  file="$dir/SKILL.md"
  if [[ ! -f "$file" ]]; then
    echo "✗ $name: SKILL.md 없음"; fail=1; continue
  fi
  if [[ "$(head -1 "$file")" != "---" ]]; then
    echo "✗ $name: frontmatter로 시작하지 않음"; fail=1; continue
  fi
  front="$(awk 'NR==1{next} /^---$/{exit} {print}' "$file")"
  if ! grep -qx "name: $name" <<<"$front"; then
    echo "✗ $name: frontmatter name 이 폴더 이름과 다름"; fail=1
  fi
  if ! grep -q '^description:' <<<"$front"; then
    echo "✗ $name: description 없음"; fail=1
  fi
  echo "✓ $name"
done

# 비밀값·내부 정보 패턴 (예시용 placeholder <…> 는 허용)
patterns=(
  'sk-[A-Za-z0-9_-]{20,}'                       # API 키
  '(AKIA|ASIA)[A-Z0-9]{16}'                     # AWS 액세스 키
  'gh[pousr]_[A-Za-z0-9]{30,}'                  # GitHub 토큰
  '(live|test)_[A-Za-z0-9]{20,}'                # 결제 키류
  '-----BEGIN [A-Z ]*PRIVATE KEY-----'
  '\b(10|172\.(1[6-9]|2[0-9]|3[01])|192\.168)\.[0-9]+\.[0-9]+\b'   # 사설 IP
  '\b[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}:[0-9]{2,5}\b'  # IP:포트
  '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'                 # 이메일
)
for p in "${patterns[@]}"; do
  if hits="$(grep -rEn --include='*.md' -e "$p" "$repo/skills" "$repo/templates" "$repo/README.md" | grep -v 'noreply@')"; then
    echo "✗ 비밀값 의심 패턴 ($p):"; echo "$hits"; fail=1
  fi
done

exit $fail
