#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# 與其他開利手專案共用部署輸出慣例。
source tools/deploy-output.sh
source tools/deploy-apps.sh

# ── 網站檢查：部署後執行，也可單獨跑 ./deploy.sh --check-only ──────────────────
# 伺服器是 git pull 原地更新，Nginx 沒擋 .git/ 就能被下載整份原始碼與歷史。
# 檢查網址優先序：環境變數 DEPLOY_CHECK_URL，其次 .deploy_check_url，後者用 --set-check-url 寫入。
CRIT=0
CHECK_URL_FILE=".deploy_check_url"
EXAMPLE_URL="https://example.com/project"

# 向 $1 發 GET，不跟隨轉址，8 秒逾時。
# 輸出 exposed 代表 200 且內容以 ref: 開頭，unreach 代表連不上，其他輸出 HTTP 狀態碼。
probe_git_head() {
  local tmp code
  tmp="$(mktemp)"
  code="$(curl -sS --max-time 8 --max-redirs 0 -o "$tmp" -w '%{http_code}' "$1" 2>/dev/null)" || code="000"
  if [ "$code" = "000" ]; then echo "unreach"
  elif [ "$code" = "200" ] && head -c 4 "$tmp" 2>/dev/null | grep -q '^ref:'; then echo "exposed"
  else echo "$code"; fi
  rm -f "$tmp"
}

NGINX_SNIPPET='    location ~ /\.git { deny all; return 404; }'
export NGINX_SNIPPET

configure_nginx_git() {
  local site="$1" temporary previous count
  [ "$(id -u)" = 0 ] || { fail "需要 root／sudo"; return 1; }
  [ -n "$site" ] || { fail "用法：./deploy.sh --configure-nginx <Nginx 網站設定檔>"; return 1; }
  site="$(realpath "$site" 2>/dev/null)" || { fail "找不到檔案：$1"; return 1; }
  [ -f "$site" ] || { fail "找不到檔案：$1"; return 1; }
  if grep -q 'BEGIN KoiLiSu managed' "$site"; then
    ok "已有 KoiLiSu 管理的區塊，略過"
    return 0
  fi
  count="$(grep -cE '^[[:space:]]*server[[:space:]]*\{[[:space:]]*$' "$site" || true)"
  [ "$count" = 1 ] || { fail "須有唯一的 server { 區塊（找到 ${count} 個），未變更"; return 1; }
  temporary="$(mktemp "$(dirname "$site")/.koilisu.XXXXXX")"
  previous="$(mktemp)"
  cp -p "$site" "$previous"
  [ -e "$site.koilisu-backup" ] || cp -p "$site" "$site.koilisu-backup"
  awk '
    { print }
    !done && $0 ~ /^[[:space:]]*server[[:space:]]*\{[[:space:]]*$/ { print "    # BEGIN KoiLiSu managed"; print ENVIRON["NGINX_SNIPPET"]; print "    # END KoiLiSu managed"; done=1 }
  ' "$site" > "$temporary"
  chmod --reference="$site" "$temporary"
  chown --reference="$site" "$temporary" 2>/dev/null || true
  if cmp -s "$temporary" "$site"; then rm -f "$temporary"; else mv -f "$temporary" "$site"; fi
  if ! nginx -t; then
    cp -p "$previous" "$site"
    rm -f "$previous"
    fail "Nginx 設定檢查失敗，已還原，未重載"
    return 1
  fi
  rm -f "$previous"
  systemctl reload nginx
  ok "已寫入 .git 封鎖規則並重載 Nginx"
}

# 讀檢查網址：環境變數優先，其次檔案；都沒有就輸出空字串
read_check_url() {
  local u="${DEPLOY_CHECK_URL:-}"
  if [ -z "$u" ] && [ -f "$CHECK_URL_FILE" ]; then
    u="$(head -n 1 "$CHECK_URL_FILE" | tr -d '\r')"
  fi
  printf '%s' "$u"
}

set_check_url() {
  local u="${1:-}"
  case "$u" in
    https://?*|http://?*) ;;
    *) fail "檢查網址要以 http:// 或 https:// 開頭"
       echo "  ${DIM}例如 ./deploy.sh --set-check-url ${EXAMPLE_URL}${RESET}"
       return 1 ;;
  esac
  while [ "${u%/}" != "$u" ]; do u="${u%/}"; done
  printf '%s\n' "$u" > "$CHECK_URL_FILE"
  ok "已儲存  ${DIM}${u}${RESET}"
  echo "  ${DIM}之後 ./deploy.sh 會自動使用${RESET}"
}

selfcheck_web() {
  local base url r
  base="$(read_check_url)"
  if [ -z "$base" ]; then
    warn "未設定網址，略過網站檢查"
    echo "    ${DIM}只需設一次：./deploy.sh --set-check-url ${EXAMPLE_URL}${RESET}"
    return 0
  fi
  if ! command -v curl >/dev/null 2>&1; then
    warn "找不到 curl，略過外洩檢查"
    return 0
  fi
  while [ "${base%/}" != "$base" ]; do base="${base%/}"; done
  case "$base" in
    https://?*|http://?*) ;;
    *) warn "檢查網址要以 http:// 或 https:// 開頭，略過外洩檢查"
       echo "    ${DIM}${base}${RESET}"
       return 0 ;;
  esac
  url="$base/.git/HEAD"
  r="$(probe_git_head "$url")"
  case "$r" in
    exposed)
      CRIT=1
      fail "${BOLD}${RED}.git/ 可被下載${RESET}  ${DIM}回 200，${url}${RESET}"
      echo "  ${BOLD}${RED}整份原始碼與 commit 歷史都能被任何人取得${RESET}"
      echo "  ${BOLD}修法${RESET}：貼進 nginx 的 server 區塊再 reload，或用 sudo ./deploy.sh --configure-nginx <設定檔> 自動處理"
      echo "${CYAN}${NGINX_SNIPPET}${RESET}"
      echo "  ${DIM}完成後執行 ./deploy.sh --check-only 重測${RESET}" ;;
    unreach)
      warn ".git/ 連不上，略過" ;;
    200)
      warn ".git/ 回 200 但不是 git 內容"
      echo "    ${DIM}請確認檢查網址指向本站${RESET}" ;;
    3??)
      warn ".git/ 回 ${r} 轉址，不跟隨"
      echo "    ${DIM}請改用最終網址${RESET}" ;;
    *)
      ok ".git/ 已擋住  ${DIM}回 ${r}${RESET}" ;;
  esac
}

# 工具的 PHP 只能由主入口載入。拿一支只在命令列有作用的檢查腳本試，回 200 代表它被執行了。
selfcheck_private_php() {
  local base code
  base="$(read_check_url)"
  [ -n "$base" ] || return 0
  command -v curl >/dev/null 2>&1 || return 0
  code="$(curl -sS --max-time 8 --max-redirs 0 -o /dev/null -w '%{http_code}' "${base%/}/tools/securitycheck.php" 2>/dev/null)" || code="000"
  case "$code" in
    200) CRIT=1
         fail "內部 PHP 可從網路執行  ${DIM}${base%/}/tools/securitycheck.php${RESET}"
         echo "    ${DIM}請依 server/nginx.conf 設定${RESET}" ;;
    403|404) ok "內部 PHP 已擋住  ${DIM}回 ${code}${RESET}" ;;
    *) warn "內部 PHP 檢查回 ${code}，請確認檢查網址" ;;
  esac
}

# 逐頁確認腳本與樣式載得到，細節見 tools/assetcheck.py
selfcheck_assets() {
  local base out
  base="$(read_check_url)"
  [ -n "$base" ] || return 0
  if ! command -v python3 >/dev/null 2>&1; then
    warn "找不到 python3，略過元件檢查"
    return 0
  fi
  if out="$(python3 -I tools/assetcheck.py "$base")"; then
    ok "$out"
  else
    CRIT=1
    fail "有腳本或樣式載入失敗"
    sed 's/^/    /' <<< "$out"
  fi
}

run_selfcheck() {
  step "網站檢查"
  selfcheck_web
  selfcheck_private_php
  selfcheck_assets
}

CHECK_ONLY=0
DEPLOY_APPS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --check-only) CHECK_ONLY=1 ;;
    --deploy-apps)
      [ $# -ge 2 ] && [ -n "$2" ] || { fail "請指定 all 或逗號分隔的子專案名稱"; exit 2; }
      DEPLOY_APPS="$2"
      shift ;;
    --set-check-url)
      set_check_url "${2:-}" || exit 2
      exit 0 ;;
    --configure-nginx)
      configure_nginx_git "${2:-}" || exit 2
      exit 0 ;;
    -h|--help)
      echo "用法：./deploy.sh [--check-only] [--set-check-url URL] [--configure-nginx FILE]"
      echo "  --check-only          不更新程式，只跑網站檢查"
      echo "  --set-check-url URL   儲存檢查網址，例如 ${EXAMPLE_URL}"
      echo "  --configure-nginx FILE 寫入 .git 封鎖規則並 reload Nginx（需 root）"
      echo "  --deploy-apps all|名稱,名稱  執行全部或指定工具的 deploy.sh，不更新母專案"
      echo "環境變數：DEPLOY_BRANCH、DEPLOY_RELOAD_CMD、DEPLOY_CHECK_URL"
      exit 0 ;;
    *) fail "未知參數：$1"; exit 2 ;;
  esac
  shift
done

if [ -n "$DEPLOY_APPS" ]; then
  [ "$CHECK_ONLY" -eq 0 ] || { fail "--deploy-apps 不可搭配 --check-only"; exit 2; }
  deploy_apps "$DEPLOY_APPS"
  exit $?
fi

if [ "$CHECK_ONLY" -eq 1 ]; then
  run_selfcheck
  [ "$CRIT" -eq 0 ]
  exit $?
fi

BRANCH="${DEPLOY_BRANCH:-main}"

# 一般部署對齊母專案記錄；--deploy-apps 可另外執行工具部署，不強制重設 Git。

step "檢查本機變更"
# 手動改過的檔案會讓 fast-forward 失敗，先列出並中止。
DIRTY="$(git status --porcelain --untracked-files=no --ignore-submodules=all)"
if [ -n "$DIRTY" ]; then
  fail "有尚未 commit 的修改，部署已中止"
  sed 's/^/    /' <<< "$DIRTY"
  echo "  ${DIM}確認不需要之後，先保留並處理本機修改，再重新執行 ./deploy.sh${RESET}"
  exit 1
fi
if ! git diff --cached --quiet; then
  fail '有已 stage 但未 commit 的修改，部署已中止'
  exit 1
fi
while IFS= read -r path; do
  [ -e "$path/.git" ] || continue
  if [ -n "$(git -C "$path" status --porcelain --untracked-files=no)" ]; then
    fail "$path 有尚未 commit 的檔案修改，部署已中止"
    git -C "$path" status --short
    exit 1
  fi
done < <(registered_apps)
ok "沒有未 commit 的修改"

HAS_PHP=0
if command -v php >/dev/null 2>&1; then
  HAS_PHP=1
  ok "PHP CLI：$(php -r 'echo PHP_VERSION;')"
else
  warn "找不到 php 指令，略過 PHP 執行環境檢查"
fi

step "取得 remote 版本"
BEFORE=$(git rev-parse --short HEAD)
git fetch --quiet origin "$BRANCH"
AFTER=$(git rev-parse --short FETCH_HEAD)
ok "remote branch ${BRANCH}：${AFTER}"

if [ "$(git rev-parse HEAD)" != "$(git rev-parse FETCH_HEAD)" ] && ! git merge-base --is-ancestor HEAD FETCH_HEAD; then
  fail "本機與 remote 版本已 diverge，無法 fast-forward 更新，部署已中止"
  echo "  ${DIM}請先保留並確認本機 commit：git log ${AFTER}..HEAD${RESET}"
  exit 1
fi

if [ "$BEFORE" = "$AFTER" ]; then
  ok "已是最新版本（${AFTER}）"
else
  step "更新程式"
  git -c submodule.recurse=false merge --ff-only --quiet FETCH_HEAD
  ok "${DIM}${BEFORE}${RESET} → ${GREEN}${BOLD}${AFTER}${RESET}"
  git log --oneline "${BEFORE}..${AFTER}" | sed 's/^/    /'
fi

# submodule 較舊時 fast-forward 到記錄版本，保留較新 commit；diverge 不重設。
step "同步子專案"
SUB_BEFORE="$(git submodule status | awk '{sha=$1; sub(/^[-+U]/,"",sha); print substr(sha,1,7), $2}')"
git submodule sync --quiet --recursive
while IFS= read -r path; do
  target="$(git rev-parse "HEAD:$path")"
  if [ ! -e "$path/.git" ]; then
    git submodule update --init --recursive -- "$path" || { fail "$path 初始化失敗"; exit 1; }
    continue
  fi
  current="$(git -C "$path" rev-parse HEAD)"
  [ "$current" != "$target" ] || continue
  if ! git -C "$path" cat-file -e "$target^{commit}" 2>/dev/null; then
    git -C "$path" fetch --quiet origin "$target" || { fail "$path 無法取得記錄的 commit"; exit 1; }
  fi
  if git -C "$path" merge-base --is-ancestor "$target" "$current"; then
    warn "${path#apps/}：保留比母專案記錄更新的 commit $(git -C "$path" rev-parse --short HEAD)"
  elif git -C "$path" merge-base --is-ancestor "$current" "$target"; then
    git -C "$path" -c submodule.recurse=false merge --ff-only --quiet "$target" || { fail "$path 更新失敗"; exit 1; }
  else
    fail "$path 與母專案記錄 diverge，保留目前版本並中止"
    exit 1
  fi
done < <(registered_apps)
SUB_AFTER="$(git submodule status | awk '{sha=$1; sub(/^[-+U]/,"",sha); print substr(sha,1,7), $2}')"
MOVED=0
while read -r sha path; do
  [ -n "$path" ] || continue
  old="$(awk -v p="$path" '$2==p {print $1}' <<< "$SUB_BEFORE")"
  if [ "$old" != "$sha" ]; then
    MOVED=$((MOVED + 1))
    ok "${path}  ${DIM}${old:-新增}${RESET} → ${GREEN}${sha}${RESET}"

  fi
done <<< "$SUB_AFTER"
while IFS= read -r path; do
  [ -n "$path" ] && app_summary "$path"
done < <(registered_apps)

report_app_differences

# 選用：opcache 不檢查檔案時間戳時，更新後需重載 PHP-FPM，例如
#   DEPLOY_RELOAD_CMD="systemctl reload php8.3-fpm" ./deploy.sh
if [ -n "${DEPLOY_RELOAD_CMD:-}" ] && { [ "$BEFORE" != "$AFTER" ] || [ "$MOVED" -gt 0 ]; }; then
  step "重載服務"
  if bash -c "$DEPLOY_RELOAD_CMD"; then
    ok "${DEPLOY_RELOAD_CMD}"
  else
    fail "重載失敗  ${DIM}${DEPLOY_RELOAD_CMD}${RESET}"
    echo "    ${DIM}程式碼已更新，請手動重載 PHP-FPM${RESET}"
    exit 1
  fi
fi

run_selfcheck
deployment_summary "" "$CRIT"
[ "$CRIT" -eq 0 ] || { echo; fail "網站檢查未通過，請依上方訊息處理"; exit 1; }
