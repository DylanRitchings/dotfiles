#!/bin/bash
# AeroSpace layout of the focused window, with a popup to switch layouts.
# Popup items are named layout.<key>; their click_script runs the aerospace command.

AEROSPACE="/opt/homebrew/bin/aerospace"
KARABINER="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"

# Any event other than clicking the item (focus/app/space change, mouse leaving
# the bar) closes the popup. While it is open, popup_watch.js closes it on a
# click elsewhere and a Karabiner rule gated on layout_popup on any key press.
popup_open=$(sketchybar --query layout | grep -A1 '"popup"' | grep -q '"on"' && echo 1 || echo 0)
if [ "$SENDER" = "mouse.clicked" ] && [ "$popup_open" = 0 ]; then
  sketchybar --set layout popup.drawing=on
  "$KARABINER" --set-variables '{"layout_popup":1}'
  pkill -f popup_watch.js
  osascript -l JavaScript ~/.config/sketchybar/plugins/popup_watch.js >/dev/null 2>&1 &
elif [ "$popup_open" = 1 ]; then
  sketchybar --set layout popup.drawing=off
  "$KARABINER" --set-variables '{"layout_popup":0}'
fi
[ "$SENDER" = "mouse.exited.global" ] && exit 0

read -r current fs <<< "$("$AEROSPACE" list-windows --focused --format '%{window-layout} %{window-is-fullscreen}' 2>/dev/null)"
[ "$fs" = "true" ] && current=fullscreen
# Stack windows sit in a v_tiles column of the master/stack layout
[ "$current" = "v_tiles" ] && current=h_tiles

case "$current" in
  h_tiles) name="Master" ;;
  v_accordion) name="Stacked" ;;
  h_accordion) name="Tabbed" ;;
  floating) name="Floating" ;;
  fullscreen) name="Fullscreen" ;;
  *) name="–" ;;
esac

args=(--set layout label="$name")
for key in h_tiles v_accordion h_accordion floating fullscreen; do
  if [ "$key" = "$current" ]; then
    args+=(--set "layout.$key" icon.highlight=on label.highlight=on)
  else
    args+=(--set "layout.$key" icon.highlight=off label.highlight=off)
  fi
done
sketchybar "${args[@]}"
