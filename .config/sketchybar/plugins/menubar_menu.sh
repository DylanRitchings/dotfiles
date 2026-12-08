#!/bin/bash
# "<" dropdown: one row per real menu bar extra (hidden under sketchybar).
# Clicking a row presses the real item, so its own menu opens below the bar.
# The list is rebuilt each time the popup opens; nothing runs while it's closed.

if [ "$SENDER" != "mouse.clicked" ] || sketchybar --query ice_toggle | grep -A1 '"popup"' | grep -q '"on"'; then
  sketchybar --set ice_toggle popup.drawing=off
  exit 0
fi

exec 2>>/tmp/sketchybar_menubar.log
sketchybar --remove '/ice_toggle\.item\..*/' 2>/dev/null

args=()
n=0
while IFS='|' read -r ref name; do
  [ -n "$ref" ] || continue
  n=$((n + 1))
  press="osascript -e 'tell application \"System Events\" to tell process \"MenuBarAgent\" to perform action \"AXPress\" of $ref of menu bar 1'"
  args+=(--add item "ice_toggle.item.$n" popup.ice_toggle
         --set "ice_toggle.item.$n" icon="$name" icon.padding_left=10 icon.padding_right=10 label.drawing=off
                                    click_script="sketchybar --set ice_toggle popup.drawing=off; $press")
done < <(osascript -l JavaScript ~/.config/sketchybar/plugins/menubar_items.js)

# Fallback: the old behaviour, revealing the real menu bar for 10s
n=$((n + 1))
args+=(--add item "ice_toggle.item.$n" popup.ice_toggle
       --set "ice_toggle.item.$n" icon="Show real menu bar" icon.color=0xFF888888 icon.padding_left=10 icon.padding_right=10 label.drawing=off
                                  click_script="sketchybar --set ice_toggle popup.drawing=off; ~/.config/sketchybar/plugins/toggle_hiddenbar.sh")

sketchybar "${args[@]}" --set ice_toggle popup.drawing=on
