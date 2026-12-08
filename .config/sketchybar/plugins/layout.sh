#!/bin/bash
# Layout of the focused workspace/window, with a popup to switch layouts.
# Popup items are named layout.<key>; their click_script runs set_layout.sh <key>.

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

# Workspace layout from tile.sh, unless the focused window floats or is fullscreen
# One AeroSpace query (it's busy during workspace switches); the second only runs on
# an empty workspace, where there's no focused window to report its workspace
read -r win fs ws <<< "$("$AEROSPACE" list-windows --focused --format '%{window-layout} %{window-is-fullscreen} %{workspace}' 2>/dev/null)"
[ -n "$ws" ] || ws=$("$AEROSPACE" list-workspaces --focused)
current=$(cat "/tmp/aerospace-tile-$USER/$ws.layout" 2>/dev/null)
[ -n "$current" ] || current=spiral # tile.sh's default
[ "$win" = "floating" ] && current=floating
[ "$fs" = "true" ] && current=fullscreen

KEYS="master bstack centered grid deck spiral columns rows monocle stacked floating fullscreen"
case "$current" in
  master) name="Master" ;;
  bstack) name="Bottom stack" ;;
  centered) name="Centered" ;;
  grid) name="Grid" ;;
  deck) name="Deck" ;;
  spiral) name="Spiral" ;;
  vspiral) name="Spiral V"; current=spiral ;; # highlights the Spiral row
  columns) name="Columns" ;;
  rows) name="Rows" ;;
  monocle) name="Monocle" ;;
  stacked) name="Stacked" ;;
  floating) name="Floating" ;;
  fullscreen) name="Fullscreen" ;;
esac

args=(--set layout label="$name")
for key in $KEYS; do
  if [ "$key" = "$current" ]; then
    args+=(--set "layout.$key" icon.highlight=on label.highlight=on)
  else
    args+=(--set "layout.$key" icon.highlight=off label.highlight=off)
  fi
done
sketchybar "${args[@]}"
