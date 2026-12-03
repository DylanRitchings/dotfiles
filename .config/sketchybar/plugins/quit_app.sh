#!/bin/bash
# Quit the focused app, then return to the workspace it was on (otherwise macOS
# focuses some other app and AeroSpace follows it to another workspace).

AEROSPACE="/opt/homebrew/bin/aerospace"
ws=$("$AEROSPACE" list-workspaces --focused)
app=$("$AEROSPACE" list-windows --focused --format '%{app-bundle-id}')
[ -n "$app" ] && osascript -e "quit app id \"$app\""
"$AEROSPACE" workspace "$ws"
