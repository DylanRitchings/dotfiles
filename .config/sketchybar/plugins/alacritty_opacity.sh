#!/bin/bash
# Make Alacritty opaque while one of its windows on the focused workspace has
# other windows behind it (floating, stacked/tabbed, fullscreen); otherwise
# reset to the configured opacity.
# Decided per Alacritty process and sent to that process's own socket:
# `alacritty msg` without one can pick a stale socket from an exited process
# and the message silently goes nowhere.
# ponytail: per process, not per window; alacritty's window ids can't be mapped from aerospace's

AEROSPACE="/opt/homebrew/bin/aerospace"
ALACRITTY="/opt/homebrew/bin/alacritty"
SOCKDIR=$(getconf DARWIN_USER_TEMP_DIR)

pids=$(pgrep -x alacritty) || exit 0
behind=$("$AEROSPACE" list-windows --workspace focused --format '%{app-name}|%{app-pid}|%{window-layout}|%{window-is-fullscreen}' |
  awk -F'|' '$1 == "Alacritty" && ($3 == "floating" || $3 ~ /_accordion$/ || $4 == "true") {print $2}')

for pid in $pids; do
  want=reset
  grep -qx "$pid" <<< "$behind" && want=opaque
  # Runs on every focus/workspace change: only message a process when its state changes
  state="${SOCKDIR}sketchybar_alacritty_$pid.state"
  [ "$(cat "$state" 2>/dev/null)" = "$want" ] && continue
  export ALACRITTY_SOCKET="${SOCKDIR}Alacritty-$pid.sock"
  if [ "$want" = opaque ]; then
    "$ALACRITTY" msg config -w -1 window.opacity=1 && echo "$want" > "$state"
  else
    "$ALACRITTY" msg config -w -1 -r && echo "$want" > "$state"
  fi
done
