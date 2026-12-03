#!/bin/bash
# dwm-style layouts for AeroSpace, applied to the focused workspace.
# Usage: tile.sh [-l layout] [-m window-id|zoom] [-r next|prev] [-s ±pixels]
#   -l  master bstack centered grid deck spiral columns rows monocle stacked
#       (omitted: the workspace's current layout, default master)
#   -m  make that window (zoom: the focused one) the master
#   -r  rotate the window order so the next/previous window becomes master
#   -s  resize the master window (width or height, whichever splits it off)
# Runs on every focus change and new window; does nothing while the tree still
# matches what it last built, so it only rebuilds after windows open/close/move.
# The master-first window order is kept per workspace in $STATE/<ws>.order.
# ponytail: a rebuild resets split sizes, so -s is lost when windows open/close

AEROSPACE="/opt/homebrew/bin/aerospace"
STATE="/tmp/aerospace-tile-$USER"
mkdir -p "$STATE"

# Focus-change and new-window runs fire together; serialise them so one build
# can't interleave with another.
[ -n "$TILE_LOCKED" ] || TILE_LOCKED=1 exec /usr/bin/lockf -k -t 5 "$STATE/lock" "$0" "$@"

while getopts "l:m:r:s:" opt; do
  case $opt in
    l) layout=$OPTARG ;;
    m) master=$OPTARG ;;
    r) rotate=$OPTARG ;;
    s) size=$OPTARG ;;
  esac
done

ws=$("$AEROSPACE" list-workspaces --focused)

if [ -n "$size" ]; then
  # First window of the saved order that is still tiled on this workspace
  tiled=$("$AEROSPACE" list-windows --workspace focused --format '%{window-id} %{window-layout}' | awk '$2 != "floating" {print $1}')
  for id in $(cat "$STATE/$ws.order" 2>/dev/null) $tiled; do
    grep -qx "$id" <<< "$tiled" && exec "$AEROSPACE" resize --window-id "$id" smart "$size"
  done
  exit 0
fi
explicit=$layout
[ -n "$layout" ] || layout=$(cat "$STATE/$ws.layout" 2>/dev/null)
[ -n "$layout" ] || layout=master
[ "$master" = "zoom" ] && master=$("$AEROSPACE" list-windows --focused --format '%{window-id}')

signature() { "$AEROSPACE" list-windows --workspace focused --format '%{window-id} %{window-layout} %{window-parent-container-layout}'; }

# window-detected can fire before the window is in the workspace tree
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ -z "$master" ] || signature | grep -q "^$master " && break
  sleep 0.1
done

[ "$("$AEROSPACE" list-windows --focused --format '%{window-is-fullscreen}' 2>/dev/null)" = "true" ] && exit 0
if [ -z "$explicit$master$rotate" ] && [ "$(signature)" = "$(cat "$STATE/$ws.sig" 2>/dev/null)" ]; then
  exit 0
fi

# An explicit layout choice pulls floating windows back into the tiling
if [ -n "$explicit" ]; then
  for id in $(signature | awk '$2 == "floating" {print $1}'); do
    "$AEROSPACE" layout --window-id "$id" tiling
  done
fi

cur=($(signature | awk '$2 != "floating" {print $1}'))
n=${#cur[@]}

# Master-first order: the saved one (minus closed windows), new windows at the end
ord=()
for id in $(cat "$STATE/$ws.order" 2>/dev/null) "${cur[@]}"; do
  [[ " ${cur[*]} " == *" $id "* && " ${ord[*]} " != *" $id "* ]] && ord+=("$id")
done
if [ -n "$master" ]; then
  rest=()
  for id in "${ord[@]}"; do [ "$id" = "$master" ] || rest+=("$id"); done
  ord=("$master" "${rest[@]}")
fi
if [ "$n" -gt 1 ]; then
  case $rotate in
    next) ord=("${ord[@]:1}" "${ord[0]}") ;;
    prev) ord=("${ord[n - 1]}" "${ord[@]:0:n-1}") ;;
  esac
fi

if [ "$n" -gt 0 ]; then
  case $layout in
    bstack|grid|rows) root=v_tiles back=up fwd=down ;;
    monocle) root=h_accordion back=left fwd=right ;;
    stacked) root=v_accordion back=up fwd=down ;;
    *) root=h_tiles back=left fwd=right ;;
  esac
  "$AEROSPACE" flatten-workspace-tree
  "$AEROSPACE" layout --window-id "${cur[0]}" "$root" &>/dev/null

  # Put the flat row in the given order. list-windows isn't in tree order, so
  # push each window to the far end in turn rather than trusting positions.
  reorder() {
    local id k
    for id in "$@"; do
      for ((k = 0; k < n; k++)); do
        "$AEROSPACE" move --window-id "$id" --boundaries workspace --boundaries-action fail "$fwd" 2>/dev/null || break
      done
    done
    cur=("$@")
  }

  # Wrap cur[s..e] in a container (opposite orientation of the root)
  group() {
    local s=$1 e=$2 k
    [ "$e" -gt "$s" ] || return 0
    "$AEROSPACE" join-with --window-id "${cur[$s + 1]}" "$back"
    for ((k = s + 2; k <= e; k++)); do "$AEROSPACE" move --window-id "${cur[$k]}" "$back"; done
  }

  reorder "${ord[@]}"

  [ "$layout" = "centered" ] && [ "$n" -le 2 ] && layout=master
  case $layout in
    master|bstack|deck)
      [ "$n" -ge 3 ] && group 1 $((n - 1))
      [ "$layout" = "deck" ] && [ "$n" -ge 3 ] && "$AEROSPACE" layout --window-id "${cur[1]}" v_accordion
      ;;
    centered)
      # master in the middle, the rest alternate right/left
      left=() right=()
      for ((k = 1; k < n; k++)); do
        if ((k % 2)); then right+=("${cur[$k]}"); else left=("${cur[$k]}" "${left[@]}"); fi
      done
      reorder "${left[@]}" "${cur[0]}" "${right[@]}"
      group $((${#left[@]} + 1)) $((n - 1))
      group 0 $((${#left[@]} - 1))
      # Three equal columns otherwise; widen the master (~half of a 1512px screen)
      "$AEROSPACE" resize --window-id "${ord[0]}" smart +250
      ;;
    grid)
      for ((cols = 1; cols * cols < n; cols++)); do :; done
      for ((s = 0; s < n; s += cols)); do
        e=$((s + cols - 1)); [ "$e" -lt "$n" ] || e=$((n - 1))
        group "$s" "$e"
      done
      ;;
    spiral)
      # each window splits what is left with the next one, alternating direction
      for ((k = n - 2; k >= 1; k--)); do "$AEROSPACE" join-with --window-id "${cur[$k]}" right; done
      ;;
  esac
fi

[ -n "$rotate" ] && [ "$n" -gt 0 ] && "$AEROSPACE" focus --window-id "${ord[0]}"

echo "$layout" > "$STATE/$ws.layout"
echo "${ord[*]}" > "$STATE/$ws.order"
signature > "$STATE/$ws.sig"
