#!/usr/bin/env bash
# police-rpg 배포: push + GitHub Pages 활성화 + 접속 확인
set -uo pipefail
OWNER="kujang9797-tech"
REPO="police-rpg"
DIR="$(cd "$(dirname "$0")" && pwd)"
URL="https://${OWNER}.github.io/${REPO}/"

cd "$DIR"

echo "== 0. 저장소 확인"
gh api "/repos/${OWNER}/${REPO}" --jq '.full_name + " | private=" + (.private|tostring)' || {
  echo "!! 저장소가 없습니다. github.com/new 에서 ${REPO} 생성이 필요합니다."; exit 2; }

echo "== 1. git 준비"
if [ ! -d .git ]; then
  git init -q
  git remote add origin "https://github.com/${OWNER}/${REPO}.git"
fi
git config user.name "${OWNER}"
git config user.email "${OWNER}@users.noreply.github.com"
git symbolic-ref HEAD refs/heads/main
git add -A
git -c core.quotepath=false commit -q -m "경찰수험 RPG v5 배포 (GitHub Pages + 홈 화면 추가/오프라인 지원)" || echo "(commit: 변경 없음)"
git branch -M main
git push -u origin main 2>&1 | tail -5

echo "== 2. GitHub Pages 활성화"
gh api -X POST "/repos/${OWNER}/${REPO}/pages" -H "Accept: application/vnd.github+json" \
  -f "source[branch]=main" -f "source[path]=/" 2>&1 | head -20
gh api "/repos/${OWNER}/${REPO}/pages" --jq '{status:.status, url:.html_url, source:.source}' 2>&1 | head -5

echo "== 3. 접속 확인 (최대 5분)"
for i in $(seq 1 40); do
  code=$(curl -s -o /dev/null -w '%{http_code}' -L "$URL" || echo 000)
  echo "[$i] $URL -> $code"
  if [ "$code" = "200" ]; then
    curl -s -L "$URL" | head -c 400 | grep -o "<title>[^<]*"
    echo "OK: $URL"
    exit 0
  fi
  sleep 8
done
echo "!! 아직 200이 아닙니다. 빌드 로그 확인:"
gh api "/repos/${OWNER}/${REPO}/pages/builds/latest" 2>&1 | head -20
exit 1
