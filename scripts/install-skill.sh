#!/usr/bin/env bash
# Install the apprentice-leads-master skill into a skills directory.
set -euo pipefail

SKILLS_DIR="${HOME}/.zcode/skills"
FORCE=0

usage() {
  cat <<'EOF'
Usage: install-skill.sh [options]
  --skills-dir DIR   Target skills directory (default: ~/.zcode/skills)
  --force            Replace an existing copy without backup
  -h, --help         Show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --skills-dir) SKILLS_DIR="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
  esac
done

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ -f "$REPO_ROOT/SKILL.md" ] || { echo "SKILL.md not found: $REPO_ROOT/SKILL.md" >&2; exit 1; }
[ -d "$REPO_ROOT/references" ] || { echo "references/ not found: $REPO_ROOT/references" >&2; exit 1; }

DEST="$SKILLS_DIR/apprentice-leads-master"
if [ -e "$DEST" ]; then
  if [ "$FORCE" -eq 1 ]; then
    rm -rf "$DEST"
  else
    BACKUP="${DEST}.bak-$(date +%Y%m%d-%H%M%S)"
    mv "$DEST" "$BACKUP"
    echo "Existing skill moved to: $BACKUP"
  fi
fi

mkdir -p "$DEST"
cp "$REPO_ROOT/SKILL.md" "$DEST/SKILL.md"
cp -R "$REPO_ROOT/references" "$DEST/references"

echo "Skill installed to: $DEST"
echo 'Open a NEW agent session (skills are loaded at session start), then trigger:'
echo '  "让网页里的老师带我" / "徒弟带师父" / "用 agentlimb 操作页面并和页面里的老师协作"'
