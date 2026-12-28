#!/bin/bash
# ビルドして ~/Applications に入れ、ログイン時に自動で起動するようにする。
# 使い方: ./install.sh [切り替え先の入力ソースID]
set -euo pipefail
cd "$(dirname "$0")"
. ./service.sh

SOURCE_ID="${1:-}"

[ "$(uname)" = Darwin ] || die "macOS 専用です"
if [[ -n "$SOURCE_ID" && ! "$SOURCE_ID" =~ ^[A-Za-z0-9._-]+$ ]]; then
  die "入力ソースIDの形式が正しくありません: $SOURCE_ID"
fi
xcrun --find swiftc >/dev/null 2>&1 ||
  die "Swift がありません。xcode-select --install を実行してください"

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/esc2abc.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
NEW_APP="$STAGE/esc2abc.app"
NEW_PLIST="$STAGE/new.plist"
BIN_PATH=Contents/MacOS/esc2abc

# 動いているものを止める前に、署名まで済ませた一式を用意する
mkdir -p "$NEW_APP/Contents/MacOS"
xcrun swiftc -O -swift-version 5 Sources/*.swift -o "$NEW_APP/$BIN_PATH"

if [[ -n "$SOURCE_ID" ]] && ! "$NEW_APP/$BIN_PATH" --list | cut -f1 | grep -Fxq -- "$SOURCE_ID"; then
  echo "入力ソースが見つかりません: $SOURCE_ID" >&2
  echo "選べる入力ソース:" >&2
  "$NEW_APP/$BIN_PATH" --list >&2
  exit 1
fi

cat > "$NEW_APP/Contents/Info.plist" <<PLIST_END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$LABEL</string>
  <key>CFBundleName</key><string>esc2abc</string>
  <key>CFBundleExecutable</key><string>esc2abc</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST_END
codesign --force --sign - "$NEW_APP"

cat > "$NEW_PLIST" <<PLIST_END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array/>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
  <key>ProcessType</key><string>Interactive</string>
</dict></plist>
PLIST_END
plutil -insert ProgramArguments.0 -string "$APP/$BIN_PATH" "$NEW_PLIST"
[ -z "$SOURCE_ID" ] || plutil -insert ProgramArguments.1 -string "$SOURCE_ID" "$NEW_PLIST"

# ここから入れ替える。途中で失敗しても元には戻さず、再実行で直す
stop_service || die "常駐を止められませんでした: $SERVICE"
mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$APP"
mv "$NEW_APP" "$APP"
mv "$NEW_PLIST" "$PLIST"
# ビルドし直すと署名が変わり、以前の許可は効かなくなるので消しておく
tccutil reset ListenEvent "$LABEL" >/dev/null 2>&1 || true
launchctl bootstrap "$DOMAIN" "$PLIST" ||
  die "自動起動を登録できませんでした。もう一度 ./install.sh を実行してください"

echo "インストールしました。"
echo "システム設定 > プライバシーとセキュリティ > 入力監視 で esc2abc をオンにしてください。"
echo "オンにすると 20 秒以内に動き出します。"
