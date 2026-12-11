#!/bin/bash
# Run by sleep-watcher on wake, screen wake and unlock. Windows come back one by one (some only
# after unlock) and AeroSpace piles them onto the focused workspace, so move each window to its
# saved workspace as it reappears. Watches until 60s after the last wake/unlock, then lets
# save.sh record again.
aero=${AERO:-/opt/homebrew/bin/aerospace}   # AERO: stub for testing
log=/tmp/sleepwatcher.log
touch /tmp/aerospace_wake_trigger
# Redraw sketchybar now rather than on its next 5s fullscreen poll / next focus change:
# the lock screen can leave the bar hidden as "fullscreen", and the pills stale.
fullscreen="$(getconf DARWIN_USER_TEMP_DIR)sketchybar_fullscreen"
echo "  $(date +%T) trigger, bar hidden=$(cat "${fullscreen}.state" 2>/dev/null)" >> /tmp/sleepwatcher.log
"$fullscreen"
"$HOME/.config/sketchybar/plugins/space_windows.sh" &
/usr/bin/shlock -f /tmp/aerospace_wake.lock -p $$ || exit 0   # one already running; it sees the new trigger
trap 'rm -f /tmp/aerospace_wake.lock /tmp/aerospace_frozen' EXIT
[ -f /tmp/aerospace_layout ] || exit 0
echo "$(date): wake" >> $log

# Check each window when it (re)appears: windows can vanish and come back piled again, e.g. at unlock
prev=" "
last=
focused=$(cat /tmp/aerospace_focused_workspace 2>/dev/null)
while [ $(( $(date +%s) - $(stat -f %m /tmp/aerospace_wake_trigger) )) -lt 60 ]; do
    moved=0
    cur=$($aero list-windows --all --format "%{window-id} %{workspace}" 2>/dev/null)
    state=$(echo $cur)
    [ "$state" != "$last" ] && echo "  $(date +%T) windows: $state (bar hidden=$(cat "${fullscreen}.state" 2>/dev/null))" >> $log
    last=$state
    present=" "
    while read -r id ws; do
        [ -n "$id" ] || continue
        present+="$id "
        [[ $prev == *" $id "* ]] && continue
        want=$(awk -v id="$id" '$1 == id { print $2; exit }' /tmp/aerospace_layout)
        if [ -n "$want" ] && [ "$want" != "$ws" ]; then
            $aero move-node-to-workspace --window-id "$id" "$want" 2>/dev/null && moved=1
            echo "  $(date +%T) window $id: $ws -> $want" >> $log
        fi
    done <<< "$cur"
    prev=$present
    if [ $moved = 1 ]; then
        # Put focus back once, the first time windows return; later moves don't yank you around
        [ -n "$focused" ] && $aero workspace "$focused" 2>/dev/null
        focused=
        AEROSPACE_FOCUSED_WORKSPACE="$($aero list-workspaces --focused)" "$HOME/.config/sketchybar/plugins/space_windows.sh"
    fi
    sleep 2
done
echo "$(date): wake done" >> $log
