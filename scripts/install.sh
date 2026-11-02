#!/usr/bin/env bash
# 스킬을 Claude Code 스킬 폴더에 심볼릭 링크로 연결한다.
#   ./scripts/install.sh                         전체 → ~/.claude/skills
#   ./scripts/install.sh git-commit dogfooding   일부만
#   ./scripts/install.sh --project <경로> [이름…]  <경로>/.claude/skills 에 연결
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
target="$HOME/.claude/skills"

if [[ "${1:-}" == "--project" ]]; then
  [[ -n "${2:-}" ]] || { echo "사용법: $0 --project <프로젝트 경로> [스킬 이름…]" >&2; exit 1; }
  target="$(cd "$2" && pwd)/.claude/skills"
  shift 2
fi

if [[ $# -gt 0 ]]; then
  names=("$@")
else
  names=()
  for dir in "$repo"/skills/*/; do names+=("$(basename "$dir")"); done
fi

mkdir -p "$target"
for name in "${names[@]}"; do
  src="$repo/skills/$name"
  dest="$target/$name"
  if [[ ! -f "$src/SKILL.md" ]]; then
    echo "✗ $name: 없는 스킬" >&2
    continue
  fi
  if [[ -L "$dest" ]]; then
    ln -sfn "$src" "$dest"
    echo "↻ $name (링크 갱신)"
  elif [[ -e "$dest" ]]; then
    echo "• $name: $dest 에 이미 폴더가 있어 건너뜀 (직접 옮긴 뒤 다시 실행)"
  else
    ln -s "$src" "$dest"
    echo "✓ $name → $dest"
  fi
done
