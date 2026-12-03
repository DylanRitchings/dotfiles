#!/bin/bash
# dwm-style master/stack for AeroSpace: first window fills the left half, the
# rest stack vertically on the right. Enforced whenever the workspace root is
# tiles (closing windows can leave it v_tiles); accordion / floating are left alone.
# Usage: master_stack.sh [window-id|zoom]   that window (zoom: the focused one) becomes master

AEROSPACE="/opt/homebrew/bin/aerospace"
master="$1"
[ "$master" = "zoom" ] && master=$("$AEROSPACE" list-windows --focused --format '%{window-id}')

# window-detected can fire before the window is in the workspace tree
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ -z "$master" ] || "$AEROSPACE" list-windows --workspace focused --format '%{window-id}' | grep -qx "$master" && break
  sleep 0.1
done

info=$("$AEROSPACE" list-windows --workspace focused --format '%{window-id} %{window-layout} %{window-parent-container-layout} %{workspace-root-container-layout}' | awk '$2 != "floating"')
[ -n "$info" ] || exit 0
case "$(awk 'NR==1 {print $4}' <<< "$info")" in h_tiles|v_tiles) ;; *) exit 0 ;; esac

ids=($(awk '{print $1}' <<< "$info"))
n=${#ids[@]}

# Already master/stack and master unchanged? Then leave it (runs on every focus change).
if [ -z "$master" ] || [ "$master" = "${ids[0]}" ]; then
  want=$(for i in "${!ids[@]}"; do [ "$i" = 0 ] || [ "$n" -le 2 ] && echo h_tiles || echo v_tiles; done)
  [ "$(awk '{print $3}' <<< "$info")" = "$want" ] && [ "$(awk 'NR==1 {print $4}' <<< "$info")" = h_tiles ] && exit 0
fi

"$AEROSPACE" flatten-workspace-tree
"$AEROSPACE" layout --window-id "${ids[0]}" h_tiles &>/dev/null

# Bubble the new master to the front of the flat row
if [ -n "$master" ]; then
  for i in "${!ids[@]}"; do [ "${ids[$i]}" = "$master" ] && pos=$i; done
  for ((i = 0; i < ${pos:-0}; i++)); do "$AEROSPACE" move --window-id "$master" left; done
  ids=($("$AEROSPACE" list-windows --workspace focused --format '%{window-id} %{window-layout}' | awk '$2 != "floating" {print $1}'))
fi

# Window 3 joins window 2 into the stack column; later windows move into it
[ "$n" -ge 3 ] && "$AEROSPACE" join-with --window-id "${ids[2]}" left
for ((i = 3; i < n; i++)); do "$AEROSPACE" move --window-id "${ids[$i]}" left; done
