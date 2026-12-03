#!/bin/bash
# Dwindle tiling: once a workspace has 3+ windows, each new window is joined with
# the window it opened beside, so splits alternate direction and fill corners.
# Started from after-startup-command; restarting it replaces the old instance.

pgrep -f "aerospace subscribe window-detected" >/dev/null && pkill -f "aerospace subscribe window-detected"

aerospace subscribe window-detected --no-send-initial | while read -r event; do
  [[ $event =~ \"windowId\":([0-9]+) ]] || continue
  id=${BASH_REMATCH[1]}
  info=$(aerospace list-windows --all --format '%{window-id}|%{workspace}|%{window-parent-container-layout}' | grep "^$id|")
  IFS='|' read -r _ ws layout <<<"$info"
  [ -n "$ws" ] && [ "$(aerospace list-windows --workspace "$ws" --count)" -gt 2 ] || continue
  case $layout in
    h_tiles) aerospace join-with --window-id "$id" left ;;
    v_tiles) aerospace join-with --window-id "$id" up ;;
  esac
done
