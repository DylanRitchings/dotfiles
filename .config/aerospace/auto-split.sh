#!/bin/bash

# Force any accordion container on the focused workspace back to tiles
aerospace list-windows --workspace focused --format '%{window-id}|%{window-parent-container-layout}' \
  | grep accordion | cut -d'|' -f1 \
  | while read -r id; do aerospace layout --window-id "$id" tiles; done

${HOME}/.config/sketchybar/plugins/space_windows.sh
