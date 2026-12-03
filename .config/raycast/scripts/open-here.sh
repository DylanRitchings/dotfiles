#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Open Here
# @raycast.mode silent
# @raycast.argument1 { "type": "text", "placeholder": "App" }

# Optional parameters:
# @raycast.icon 🪟
# @raycast.packageName AeroSpace
# @raycast.description Open an app on the current AeroSpace workspace, with a new window if it is already open elsewhere

# Activating a running app makes AeroSpace jump to the workspace its windows
# are on, so: activate, ⌘N for a new window, then bring that window back here.
# ponytail: relies on ⌘N opening a window; apps where it doesn't (e.g. WhatsApp) just get focused

AEROSPACE="/opt/homebrew/bin/aerospace"
app="$1"
ws=$("$AEROSPACE" list-workspaces --focused)

# App name, or bundle id (from new-window-watcher.swift)
if [[ $app == *.* ]]; then
  flag=-b; ref="application id \"$app\""
else
  flag=-a; ref="application \"$app\""
fi

if [ "$(osascript -e "$ref is running" 2>/dev/null)" != "true" ]; then
  open $flag "$app" || exit 1
  exit 0
fi

before=$("$AEROSPACE" list-windows --all --format '%{window-id}')
open $flag "$app"
sleep 0.3
osascript -e 'tell application "System Events" to keystroke "n" using command down'

for _ in $(seq 1 30); do
  new=$("$AEROSPACE" list-windows --all --format '%{window-id}' | grep -vxF "$before" | head -1)
  [ -n "$new" ] && break
  sleep 0.1
done

if [ -n "$new" ]; then
  "$AEROSPACE" move-node-to-workspace --window-id "$new" "$ws"
  "$AEROSPACE" workspace "$ws"
  "$AEROSPACE" focus --window-id "$new"
else
  echo "No new $app window"
fi
