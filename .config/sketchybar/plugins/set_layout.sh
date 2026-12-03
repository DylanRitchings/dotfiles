#!/bin/bash
# Apply an AeroSpace layout to the whole focused workspace. Used by the hyper
# layout bindings and the sketchybar layout popup.
# Usage: set_layout.sh (tiles|h_tiles|v_tiles|h_accordion|v_accordion|floating|fullscreen)
# tiles toggles horizontal/vertical.

AEROSPACE="/opt/homebrew/bin/aerospace"

case "$1" in
  floating) "$AEROSPACE" layout floating tiling ;;
  fullscreen) "$AEROSPACE" fullscreen ;;
  *)
    # `layout` can't move a floating window into tiles/accordion, and with the
    # dwindle tree it only changes the focused split, so tile and flatten first.
    for id in $("$AEROSPACE" list-windows --workspace focused --format '%{window-id} %{window-layout}' | awk '$2 == "floating" {print $1}'); do
      "$AEROSPACE" layout --window-id "$id" tiling
    done
    "$AEROSPACE" flatten-workspace-tree
    if [ "$1" = "tiles" ]; then
      "$AEROSPACE" layout tiles horizontal vertical
    else
      "$AEROSPACE" layout "$1"
    fi
    ;;
esac

/run/current-system/sw/bin/sketchybar --trigger layout_change
