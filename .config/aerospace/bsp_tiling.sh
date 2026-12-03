#!/bin/bash
# dwm-style tiling: each new window becomes the master and the rest shift into
# the stack (see sketchybar/plugins/master_stack.sh).
# Started from after-startup-command; restarting it replaces the old instance.
# ponytail: master_stack.sh works on the focused workspace, so a window opening on another workspace is laid out when you next focus there

pgrep -f "aerospace subscribe window-detected" >/dev/null && pkill -f "aerospace subscribe window-detected"

aerospace subscribe window-detected --no-send-initial | while read -r event; do
  [[ $event =~ \"windowId\":([0-9]+) ]] || continue
  "${HOME}/.config/sketchybar/plugins/master_stack.sh" "${BASH_REMATCH[1]}"
done
