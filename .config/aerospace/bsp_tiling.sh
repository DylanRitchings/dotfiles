#!/bin/bash
# dwm-style tiling: each new window becomes the master and the rest shift down
# the workspace's layout (see sketchybar/plugins/tile.sh).
# Also puts windows back after sleep: macOS drops them from AeroSpace while the screen is off and
# they come back (same id) piled onto the focused workspace, sometimes minutes after wake/unlock.
# A detected id already in save.sh's layout is one of those: move it straight back, don't tile it.
# Started from after-startup-command; restarting it replaces the old instance.
# ponytail: tile.sh works on the focused workspace, so a window opening on another workspace is laid out when you next focus there

aero=${AERO:-/opt/homebrew/bin/aerospace}   # AERO: stub for testing
log=/tmp/sleepwatcher.log
pkill -f "aerospace subscribe window-detected"

$aero subscribe window-detected --no-send-initial | while read -r event; do
  [[ $event =~ \"windowId\":([0-9]+) ]] || continue
  id=${BASH_REMATCH[1]}
  want=$(awk -v id="$id" '$1 == id { print $2; exit }' /tmp/aerospace_layout 2>/dev/null)
  if [ -z "$want" ]; then
    "${HOME}/.config/sketchybar/plugins/tile.sh" -m "$id"
    continue
  fi
  [[ $event =~ \"workspace\":\"([^\"]*)\" ]] && [ "${BASH_REMATCH[1]}" = "$want" ] && continue
  $aero move-node-to-workspace --window-id "$id" "$want" 2>/dev/null
  echo "  $(date +%T) window $id: ${BASH_REMATCH[1]} -> $want" >> $log
  # After a wake, put focus back on the pre-sleep workspace once (wake.sh leaves its name)
  if f=$(cat /tmp/aerospace_refocus 2>/dev/null); then
    rm -f /tmp/aerospace_refocus
    $aero workspace "$f" 2>/dev/null
  fi
  AEROSPACE_FOCUSED_WORKSPACE="$($aero list-workspaces --focused)" "$HOME/.config/sketchybar/plugins/space_windows.sh"
done
