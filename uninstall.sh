#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
. ./service.sh

stop_service || die "常駐を止められませんでした。ファイルは削除していません: $SERVICE"

if [ -d "$APP" ]; then
  tccutil reset ListenEvent "$LABEL" >/dev/null 2>&1 ||
    echo "入力監視の許可を消せませんでした。システム設定から削除してください" >&2
fi
rm -f "$PLIST" || die "削除できませんでした: $PLIST"
rm -rf "$APP" || die "削除できませんでした: $APP"
echo "削除しました。"
