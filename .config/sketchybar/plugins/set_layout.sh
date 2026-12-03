#!/bin/bash
# Set the focused workspace's layout (tile.sh), or toggle floating/fullscreen on
# the focused window. Used by the hyper layout bindings and the sketchybar layout popup.
# Usage: set_layout.sh (floating|fullscreen|flip|<tile.sh layout>)

AEROSPACE="/opt/homebrew/bin/aerospace"

layout=$1
if [ "$layout" = flip ]; then
  # Swap to the same layout split the other way (horizontal <-> vertical)
  current=$(cat "/tmp/aerospace-tile-$USER/$("$AEROSPACE" list-workspaces --focused).layout" 2>/dev/null)
  case ${current:-spiral} in
    master) layout=bstack ;;   bstack) layout=master ;;
    columns) layout=rows ;;    rows) layout=columns ;;
    monocle) layout=stacked ;; stacked) layout=monocle ;;
    spiral) layout=vspiral ;;  vspiral) layout=spiral ;;
    *) exit 0 ;;               # grid, centered, deck have no other way round
  esac
fi

case "$layout" in
  floating) "$AEROSPACE" layout floating tiling ;;
  fullscreen) "$AEROSPACE" fullscreen ;;
  *) "$(dirname "$0")/tile.sh" -l "$layout" ;;
esac

/run/current-system/sw/bin/sketchybar --trigger layout_change
