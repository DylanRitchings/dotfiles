#!/bin/bash
# Run by sleep-watcher on wake, screen wake and unlock. bsp_tiling.sh moves returning windows back;
# this keeps save.sh frozen until 60s after the last wake/unlock so a pile-up in the meantime is
# never saved.
aero=${AERO:-/opt/homebrew/bin/aerospace}   # AERO: stub for testing
log=/tmp/sleepwatcher.log
touch /tmp/aerospace_wake_trigger
# Redraw sketchybar now rather than on its next 5s fullscreen poll / next focus change:
# the lock screen can leave the bar hidden as "fullscreen", and the pills stale.
fullscreen="$(getconf DARWIN_USER_TEMP_DIR)sketchybar_fullscreen"
echo "  $(date +%T) trigger, bar hidden=$(cat "${fullscreen}.state" 2>/dev/null)" >> $log
"$fullscreen"
"$HOME/.config/sketchybar/plugins/space_windows.sh" &
/usr/bin/shlock -f /tmp/aerospace_wake.lock -p $$ || exit 0   # one already running; it sees the new trigger
trap 'rm -f /tmp/aerospace_wake.lock /tmp/aerospace_frozen' EXIT
state() { echo "on $($aero list-workspaces --focused 2>/dev/null) (was $(cat /tmp/aerospace_focused_workspace)), windows: $(echo $($aero list-windows --all --format "%{window-id} %{workspace}" 2>/dev/null))"; }
echo "$(date): wake, $(state)" >> $log
while [ $(( $(date +%s) - $(stat -f %m /tmp/aerospace_wake_trigger) )) -lt 60 ]; do sleep 5; done
echo "$(date): wake done, $(state)" >> $log
