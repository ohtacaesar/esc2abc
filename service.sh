# install.sh と uninstall.sh で共有する、常駐サービスの操作。

LABEL=local.esc2abc
SERVICE="gui/$UID/$LABEL"

# 常駐を止める。bootout の完了は非同期なので、登録が消えるまで待つ。
stop_service() {
  local attempt
  for attempt in 1 2 3 4 5; do
    launchctl print "$SERVICE" >/dev/null 2>&1 || return 0
    launchctl bootout "$SERVICE" 2>/dev/null || true
    sleep 1
  done
  ! launchctl print "$SERVICE" >/dev/null 2>&1
}
