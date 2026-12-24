#!/bin/bash
# Keeps /tmp/aerospace_layout ("window-id workspace" lines) current while awake; run from
# AeroSpace's focus and workspace hooks. Saving at sleep time is too late: windows have already
# dropped out of AeroSpace by then. sleep-watcher freezes this from screen sleep/lock until
# wake.sh has put the windows back, so the piled-up state never gets recorded.
[ -e /tmp/aerospace_frozen ] && exit 0
cur=$(/opt/homebrew/bin/aerospace list-windows --all --format "%{window-id} %{workspace}" 2>/dev/null)
[ -n "$cur" ] || exit 0
# Only windows present now: apps like Shottr and Tailscale hide a window and re-show it with the
# same id, and a stale line made bsp_tiling.sh "restore" it to the workspace it first opened on.
echo "$cur" > /tmp/aerospace_layout.$$ && mv /tmp/aerospace_layout.$$ /tmp/aerospace_layout
/opt/homebrew/bin/aerospace list-workspaces --focused > /tmp/aerospace_focused_workspace 2>/dev/null
