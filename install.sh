#!/bin/sh
# install.sh - Install PilotDeck China Productivity Skills
# POSIX sh compatible (works with sh, bash, zsh, dash)
# Usage: sh install.sh [target_dir]
#   target_dir defaults to $HOME/.qoderwork/skills

set -e

# Config
SKILLS_DIR="${1:-${PILOTDECK_SKILLS_DIR:-$HOME/.qoderwork/skills}}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Colors (safe for non-color terminals)
if [ -t 1 ]; then
  GREEN='\033[0;32m'; YELLOW='\033[0;33m'; RED='\033[0;31m'; DIM='\033[2m'; RESET='\033[0m'
else
  GREEN=''; YELLOW=''; RED=''; DIM=''; RESET=''
fi

ok()   { printf "  ${GREEN}✓${RESET} %s\n" "$1"; }
warn() { printf "  ${YELLOW}→${RESET} %s\n" "$1"; }
fail() { printf "  ${RED}✗${RESET} %s\n" "$1"; }

echo ""
echo "PilotDeck China Productivity Skills Installer"
echo "=============================================="
echo "Source: ${DIM}${SCRIPT_DIR}${RESET}"
echo "Target: ${DIM}${SKILLS_DIR}${RESET}"
echo ""

# Prereqs
if ! command -v curl >/dev/null 2>&1; then fail "curl not found"; exit 1; fi
if ! command -v python3 >/dev/null 2>&1; then warn "python3 not found — most skills need it"; fi
mkdir -p "$SKILLS_DIR"

# Install each skill
INSTALLED=0
BACKED_UP=0

for name in \
  wechat-mp-fetch \
  zhihu-answer-fetch \
  bilibili-video-info \
  douban-media-lookup \
  juejin-article-search \
  weibo-hot-search \
  github-trending \
  arxiv-cn-daily \
  hackernews-ai-trending \
  ai-papers-trending \
  html-report-cn \
  podcast-scriptwriter \
  voxcpm-tts
do
  src="$SCRIPT_DIR/$name"
  dst="$SKILLS_DIR/$name"

  if [ ! -d "$src" ]; then
    fail "$name — source folder missing"
    continue
  fi
  if [ ! -f "$src/SKILL.md" ]; then
    fail "$name — SKILL.md missing"
    continue
  fi

  # Backup existing
  if [ -e "$dst" ]; then
    ts=$(date +%Y%m%d-%H%M%S)
    mv "$dst" "${dst}.bak-${ts}"
    warn "$name — backed up existing to ${name}.bak-${ts}"
    BACKED_UP=$((BACKED_UP + 1))
  fi

  cp -R "$src" "$dst"
  ok "$name"
  INSTALLED=$((INSTALLED + 1))
done

echo ""
echo "=============================================="
printf "Installed: ${GREEN}%d${RESET}   Backed up: ${YELLOW}%d${RESET}\n" "$INSTALLED" "$BACKED_UP"
echo ""

# Optional voxcpm check
if python3 -c "import voxcpm" 2>/dev/null; then
  ok "voxcpm Python package: installed"
else
  warn "voxcpm not installed (optional — only for voxcpm-tts skill)"
  printf "     pip install voxcpm  (Python 3.10-3.12 + GPU recommended)\n"
fi
echo ""

# Reachability check (non-blocking)
echo "Data source reachability (best-effort):"
for d in \
  mp.weixin.qq.com \
  www.zhihu.com \
  api.bilibili.com \
  api.douban.com \
  api.juejin.cn \
  weibo.com \
  api.github.com \
  export.arxiv.org \
  hn.algolia.com \
  api.openalex.org
do
  code=$(curl -sL --connect-timeout 5 -o /dev/null -w "%{http_code}" "https://$d" 2>/dev/null || echo "000")
  case "$code" in
    2*|3*|4*|5*) ok "$d ($code)" ;;
    *) fail "$d ($code) — check network" ;;
  esac
done

echo ""
echo "Done. Restart PilotDeck / your agent to pick up the new skills."
