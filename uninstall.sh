#!/bin/bash
set -u
LABEL=local.esc2abc
launchctl bootout "gui/$UID/$LABEL" 2>/dev/null
tccutil reset ListenEvent "$LABEL" >/dev/null 2>&1
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Applications/esc2abc.app"
echo "削除しました。"
