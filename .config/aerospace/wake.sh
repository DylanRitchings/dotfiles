#!/bin/bash
# Run by sleep-watcher on wake: put every window back on the workspace sleep.sh saved.

echo "$(date): wake triggered" >> /tmp/sleepwatcher.log
[ -f /tmp/aerospace_layout ] || { echo "no layout" >> /tmp/sleepwatcher.log; exit 0; }

for i in {1..30}; do
    count=$(/opt/homebrew/bin/aerospace list-windows --all --count 2>/dev/null)
    [ -n "$count" ] && [ "$count" -gt 0 ] && break
    sleep 1
done

echo "$(date): windows visible after $i attempts" >> /tmp/sleepwatcher.log
echo "=== state on wake ===" >> /tmp/sleepwatcher.log
/opt/homebrew/bin/aerospace list-windows --all --format "%{window-id} %{workspace} %{app-name}" >> /tmp/sleepwatcher.log 2>/dev/null

while IFS=' ' read -r window_id workspace; do
    /opt/homebrew/bin/aerospace move-node-to-workspace --window-id "$window_id" "$workspace" 2>/dev/null
done < /tmp/aerospace_layout

focused=$(cat /tmp/aerospace_focused_workspace 2>/dev/null)
[ -n "$focused" ] && /opt/homebrew/bin/aerospace workspace "$focused" 2>/dev/null

echo "=== state after restore ===" >> /tmp/sleepwatcher.log
/opt/homebrew/bin/aerospace list-windows --all --format "%{window-id} %{workspace} %{app-name}" >> /tmp/sleepwatcher.log 2>/dev/null

AEROSPACE_FOCUSED_WORKSPACE="$focused" \
    "$HOME/.config/sketchybar/plugins/space_windows.sh"
