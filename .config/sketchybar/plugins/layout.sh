#!/bin/bash
# AeroSpace layout of the focused window, with a popup to switch layouts.
# Popup items are named layout.<key>; their click_script runs the aerospace command.

AEROSPACE="/opt/homebrew/bin/aerospace"

case "$SENDER" in
  mouse.clicked) sketchybar --set layout popup.drawing=toggle ;;
  mouse.exited.global) sketchybar --set layout popup.drawing=off; exit 0 ;;
esac

read -r current fs <<< "$("$AEROSPACE" list-windows --focused --format '%{window-layout} %{window-is-fullscreen}' 2>/dev/null)"
[ "$fs" = "true" ] && current=fullscreen

case "$current" in
  h_tiles) name="Tiles H" ;;
  v_tiles) name="Tiles V" ;;
  v_accordion) name="Stacked" ;;
  h_accordion) name="Tabbed" ;;
  floating) name="Floating" ;;
  fullscreen) name="Fullscreen" ;;
  *) name="–" ;;
esac

args=(--set layout label="$name")
for key in h_tiles v_tiles v_accordion h_accordion floating fullscreen; do
  if [ "$key" = "$current" ]; then
    args+=(--set "layout.$key" icon.highlight=on label.highlight=on)
  else
    args+=(--set "layout.$key" icon.highlight=off label.highlight=off)
  fi
done
sketchybar "${args[@]}"
