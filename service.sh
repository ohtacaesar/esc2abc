# install.sh と uninstall.sh で共有する定義と操作。

LABEL=local.esc2abc
DOMAIN="gui/$UID"
SERVICE="$DOMAIN/$LABEL"
APP="$HOME/Applications/esc2abc.app"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

die() {
  echo "$*" >&2
  exit 1
}

# 常駐を止める。bootout の完了は非同期なので、登録が消えるまで待つ (最大約 5 秒)。
stop_service() {
  local attempt
  for ((attempt = 0; attempt < 25; attempt++)); do
    launchctl print "$SERVICE" >/dev/null 2>&1 || return 0
    launchctl bootout "$SERVICE" 2>/dev/null || true
    sleep 0.2
  done
  ! launchctl print "$SERVICE" >/dev/null 2>&1
}
