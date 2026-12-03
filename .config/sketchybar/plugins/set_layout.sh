#!/bin/bash
# Set the focused workspace's layout (tile.sh), or toggle floating/fullscreen on
# the focused window. Used by the hyper layout bindings and the sketchybar layout popup.
# Usage: set_layout.sh (floating|fullscreen|<tile.sh layout>)

AEROSPACE="/opt/homebrew/bin/aerospace"

case "$1" in
  floating) "$AEROSPACE" layout floating tiling ;;
  fullscreen) "$AEROSPACE" fullscreen ;;
  *) "$(dirname "$0")/tile.sh" -l "$1" ;;
esac

/run/current-system/sw/bin/sketchybar --trigger layout_change
