#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
. ./service.sh

APP="$HOME/Applications/esc2abc.app"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

stop_service || {
  echo "常駐を止められませんでした。ファイルは削除していません: $SERVICE" >&2; exit 1; }

if [ -d "$APP" ]; then
  tccutil reset ListenEvent "$LABEL" >/dev/null 2>&1 ||
    echo "入力監視の許可を消せませんでした。システム設定から削除してください" >&2
fi
rm -f "$PLIST" || { echo "削除できませんでした: $PLIST" >&2; exit 1; }
rm -rf "$APP" || { echo "削除できませんでした: $APP" >&2; exit 1; }
echo "削除しました。"
