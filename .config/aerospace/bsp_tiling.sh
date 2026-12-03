#!/bin/bash
# dwm-style tiling: each new window becomes the master and the rest shift down
# the workspace's layout (see sketchybar/plugins/tile.sh).
# Started from after-startup-command; restarting it replaces the old instance.
# ponytail: tile.sh works on the focused workspace, so a window opening on another workspace is laid out when you next focus there

pgrep -f "aerospace subscribe window-detected" >/dev/null && pkill -f "aerospace subscribe window-detected"

aerospace subscribe window-detected --no-send-initial | while read -r event; do
  [[ $event =~ \"windowId\":([0-9]+) ]] || continue
  "${HOME}/.config/sketchybar/plugins/tile.sh" -m "${BASH_REMATCH[1]}"
done
