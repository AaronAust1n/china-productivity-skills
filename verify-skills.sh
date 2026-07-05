#!/bin/sh
# verify-skills.sh - Quick verification of all 13 skills on Linux cloud host
# Usage: sh verify-skills.sh
# Run AFTER install.sh completes. Tests each skill's core API against live endpoints.
set -e

SKILLS_DIR="${PILOTDECK_SKILLS_DIR:-$HOME/.qoderwork/skills}"
PASS=0
FAIL=0

echo "=== Skill Verification ==="
echo "Skills dir: $SKILLS_DIR"
echo ""

check() {
  name="$1"
  shift
  if [ -f "$SKILLS_DIR/$name/SKILL.md" ]; then
    printf "  [%s] SKILL.md exists: OK\n" "$name"
  else
    printf "  [%s] SKILL.md MISSING!\n" "$name"
    FAIL=$((FAIL + 1))
    return
  fi
  # Run the provided test command
  if eval "$@" >/dev/null 2>&1; then
    printf "  [%s] API test: PASS\n" "$name"
    PASS=$((PASS + 1))
  else
    printf "  [%s] API test: FAIL (exit $?)\n" "$name"
    FAIL=$((FAIL + 1))
  fi
}

# 1. juejin
check juejin-article-search \
  'curl -sf -H "Content-Type: application/json" -X POST "https://api.juejin.cn/search_api/v1/search" -d "{\"key_word\":\"AI\",\"id_type\":0,\"cursor\":\"0\",\"limit\":1,\"search_type\":0,\"sort_type\":0,\"version\":1}" | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"err_no\"]==0"'

# 2. hackernews
check hackernews-ai-trending \
  'curl -sf "https://hn.algolia.com/api/v1/search_by_date?query=AI&tags=story&hitsPerPage=1" | python3 -c "import json,sys; d=json.load(sys.stdin); assert len(d[\"hits\"])>0"'

# 3. arxiv
check arxiv-cn-daily \
  'curl -sf "https://export.arxiv.org/api/query?search_query=cat:cs.AI&max_results=1" | python3 -c "import sys; assert \"<entry>\" in sys.stdin.read()"'

# 4. github-trending
check github-trending \
  'curl -sf -H "Accept: application/vnd.github+json" "https://api.github.com/search/repositories?q=stars:>10000&sort=stars&per_page=1" | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"total_count\"]>0"'

# 5. ai-papers-trending
check ai-papers-trending \
  'curl -sf "https://api.openalex.org/works?filter=concepts.id:C154945302,publication_year:2025&per_page=1" | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"meta\"][\"count\"]>0"'

# 6. wechat-mp-fetch (只验证目标可达，不验证具体文章)
check wechat-mp-fetch \
  'curl -sf -o /dev/null -w "%{http_code}" -H "User-Agent: Mozilla/5.0 MicroMessenger/8.0.50" "https://mp.weixin.qq.com/" | grep -q "200\|302\|301"'

# 7. zhihu-answer-fetch
check zhihu-answer-fetch \
  'curl -sf -H "User-Agent: Mozilla/5.0" "https://www.zhihu.com/api/v4/columns/zhihuadmin/items?limit=1" | python3 -c "import json,sys; d=json.load(sys.stdin); assert \"data\" in d"'

# 8. bilibili-video-info
check bilibili-video-info \
  'curl -sf -H "User-Agent: Mozilla/5.0" "https://api.bilibili.com/x/web-interface/view?bvid=BV1GJ411x7h7" | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"code\"]==0"'

# 9. douban-media-lookup
check douban-media-lookup \
  'curl -sf -X POST "https://api.douban.com/v2/movie/search" --data-urlencode "apikey=0ab215a8b1977939201640fa14c66bab" --data-urlencode "q=test" --data-urlencode "count=1" | python3 -c "import json,sys; d=json.load(sys.stdin); assert \"subjects\" in d or \"code\" in d"'

# 10. weibo-hot-search
check weibo-hot-search \
  'curl -sf -H "Referer: https://weibo.com/" -H "User-Agent: Mozilla/5.0" "https://weibo.com/ajax/statuses/hot_band" | python3 -c "import json,sys; d=json.load(sys.stdin); assert d.get(\"ok\")==1"'

# 11. html-report-cn (纯 prompt skill，只检查 SKILL.md 存在)
if [ -f "$SKILLS_DIR/html-report-cn/SKILL.md" ]; then
  printf "  [html-report-cn] SKILL.md exists: OK (prompt skill, no API)\n"
  PASS=$((PASS + 1))
else
  printf "  [html-report-cn] SKILL.md MISSING!\n"
  FAIL=$((FAIL + 1))
fi

# 12. podcast-scriptwriter (纯 prompt skill)
if [ -f "$SKILLS_DIR/podcast-scriptwriter/SKILL.md" ]; then
  printf "  [podcast-scriptwriter] SKILL.md exists: OK (prompt skill, no API)\n"
  PASS=$((PASS + 1))
else
  printf "  [podcast-scriptwriter] SKILL.md MISSING!\n"
  FAIL=$((FAIL + 1))
fi

# 13. voxcpm-tts (检查 PyPI 可达性)
check voxcpm-tts \
  'curl -sf -o /dev/null "https://pypi.org/pypi/voxcpm/json"'

echo ""
echo "=== Results: PASS=$PASS  FAIL=$FAIL ==="
if [ "$FAIL" -gt 0 ]; then
  echo "Some skills failed — check network/proxy configuration."
  exit 1
else
  echo "All skills verified successfully!"
  exit 0
fi
