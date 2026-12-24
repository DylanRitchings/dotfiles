#!/bin/bash
# dwm-style layouts for AeroSpace, applied to the focused workspace.
# Usage: tile.sh [-l layout] [-m window-id|zoom] [-r next|prev] [-s ±pixels]
#   -l  master bstack centered grid deck spiral vspiral columns rows monocle stacked
#       (omitted: the workspace's current layout, default spiral)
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
saved=$(cat "$STATE/$ws.layout" 2>/dev/null)
[ -n "$layout" ] || layout=$saved
[ -n "$layout" ] || layout=spiral
# Main window on the right: these are built mirrored, the master-first order running right to left
# (tree/dfs order is the reverse of $ord). Vertical layouts keep the master on top.
mirrored() { case $1 in master|deck|columns|spiral|centered) return 0 ;; esac; return 1; }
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

# A window missing from the saved order is new: make it master here too, in
# case the focus hook gets the lock before the window-detected one.
if [ -z "$master$explicit$rotate" ] && [ -f "$STATE/$ws.order" ]; then
  for id in "${cur[@]}"; do
    [[ " $(cat "$STATE/$ws.order") " == *" $id "* ]] || { master=$id; break; }
  done
fi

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
# fwd/back: from the master towards the stack and back; toward: the swap that walks to the master slot
[ "$layout" = master ] && main=h_tiles stack=v_tiles fwd=left back=right toward=dfs-next ||
  main=v_tiles stack=h_tiles fwd=down back=up toward=dfs-prev

# Is master/bstack in shape for $ord: master's parent is the root, the rest share the stack container?
in_shape() {
  local sig k want
  sig=$(signature)
  for ((k = 0; k < n; k++)); do
    want=$stack; { [ "$k" = 0 ] || [ "$n" -le 2 ]; } && want=$main
    grep -q "^${ord[$k]} [^ ]* $want\$" <<< "$sig" || return 1
  done
}
save() {
  echo "$layout" > "$STATE/$ws.layout"
  echo "${ord[*]}" > "$STATE/$ws.order"
  signature > "$STATE/$ws.sig"
}

if [ -z "$explicit$rotate" ] && [ "$n" -gt 0 ] && { [ "$layout" = master ] || [ "$layout" = bstack ]; }; then
  if [ -z "$master" ]; then
    # A window closing from the stack leaves it in shape; only rebuild (and
    # redraw everything) when it isn't, e.g. the master closed.
    in_shape && { save; exit 0; }
  elif [ "$(signature | grep -vc "^$master ")" -gt 0 ]; then
    # New window / zoom: AeroSpace put it next to the focused window (in the
    # stack, or right after the master). Three quick steps instead of a rebuild:
    # step it out of the stack, swap it into the master slot, push the old
    # master to the top of the stack. Falls back to rebuilding below.
    old=${ord[1]}
    [ "$(signature | awk -v id="$master" '$1 == id {print $3}')" = "$stack" ] && [ "$n" -ge 3 ] &&
      "$AEROSPACE" move --window-id "$master" "$back"
    for ((k = 0; k < n; k++)); do "$AEROSPACE" swap --window-id "$master" "$toward" 2>/dev/null || break; done
    if [ "$n" -ge 3 ] && [ "$(signature | awk -v id="$old" '$1 == id {print $3}')" = "$main" ]; then
      if signature | grep -v "^$master \|^$old " | grep -q " $stack\$"; then
        "$AEROSPACE" move --window-id "$old" "$fwd"
      else
        "$AEROSPACE" join-with --window-id "$old" "$fwd"
      fi
    fi
    if in_shape; then
      "$AEROSPACE" focus --window-id "$master"
      # Where the old master and the stack end up depends on where AeroSpace
      # inserted the window, so read the real order off the screen: master,
      # then the stack (left-to-right for bstack; bottom-to-top for the mirrored master).
      ord=($(osascript -l JavaScript - "$layout" "${ord[@]}" <<'JS'
ObjC.import('CoreGraphics');
function run(argv) {
  const bstack = argv[0] === 'bstack', ids = argv.slice(1).map(Number);
  const list = ObjC.castRefToObject($.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly, 0)).js;
  const pos = {};
  list.forEach(w => { w = w.js; const id = w.kCGWindowNumber.js; if (ids.includes(id)) pos[id] = w.kCGWindowBounds.js; });
  if (ids.some(id => !pos[id])) return ids.join(' ');
  // master is mirrored: exactly the reverse of screen order, so rotating by swaps stays right
  const key = id => bstack ? [pos[id].Y.js, pos[id].X.js] : [-pos[id].X.js, -pos[id].Y.js];
  return ids.slice().sort((a, b) => key(a)[0] - key(b)[0] || key(a)[1] - key(b)[1]).join(' ');
}
JS
))
      save
      exit 0
    fi
  fi
fi

# Switching to the same layout split the other way (master/bstack, columns/rows,
# spiral/vspiral, monocle/stacked) is one command: nested containers take the
# opposite orientation of their parent (normalization in aerospace.toml), so
# re-orienting the root flips the whole tree. One redraw, sizes kept.
# Not between a mirrored layout and an unmirrored one (master/bstack, columns/rows, spiral/vspiral):
# the master must move from the right to the top, so that's a rebuild.
root_of() {
  case $1 in
    master|columns|spiral) echo h_tiles ;;
    bstack|rows|vspiral) echo v_tiles ;;
    monocle) echo h_accordion ;;
    stacked) echo v_accordion ;;
  esac
}
pair() { case $1 in master|bstack) echo ms ;; columns|rows) echo cr ;; spiral|vspiral) echo sp ;; monocle|stacked) echo ac ;; esac; }
if [ -n "$explicit" ] && [ "$n" -gt 0 ] && [ -n "$(pair "$explicit")" ] && [ "$(pair "$explicit")" = "$(pair "${saved:-spiral}")" ] &&
   [ "$(mirrored "$explicit" && echo m)" = "$(mirrored "${saved:-spiral}" && echo m)" ] && [ "$(signature)" = "$(cat "$STATE/$ws.sig" 2>/dev/null)" ]; then
  [ "$explicit" = "${saved:-spiral}" ] || "$AEROSPACE" layout --window-id "${ord[0]}" "$(root_of "$explicit")"
  save
  exit 0
fi

if [ "$n" -gt 1 ] && [ -n "$rotate" ]; then
  # Fast path: the tree is as last built, and (except centered) its window
  # order is the master-first order, so walk one window to the other end with
  # swaps instead of rebuilding. Far less redrawing, and split sizes survive.
  intact=$([ "$layout" != centered ] && [ "$(signature)" = "$(cat "$STATE/$ws.sig" 2>/dev/null)" ] && echo 1)
  nx=dfs-next pv=dfs-prev
  mirrored "$layout" && nx=dfs-prev pv=dfs-next
  case $rotate in
    next)
      [ -n "$intact" ] && for ((k = 1; k < n; k++)); do "$AEROSPACE" swap --window-id "${ord[0]}" "$nx"; done
      ord=("${ord[@]:1}" "${ord[0]}") ;;
    prev)
      [ -n "$intact" ] && for ((k = 1; k < n; k++)); do "$AEROSPACE" swap --window-id "${ord[n - 1]}" "$pv"; done
      ord=("${ord[n - 1]}" "${ord[@]:0:n-1}") ;;
  esac
  if [ -n "$intact" ]; then
    "$AEROSPACE" focus --window-id "${ord[0]}"
    echo "${ord[*]}" > "$STATE/$ws.order"
    signature > "$STATE/$ws.sig"
    exit 0
  fi
fi

if [ "$n" -gt 0 ]; then
  # Full rebuilds are the flickery path; log them to see when the fast paths miss
  echo "$(date +%T) ws$ws $layout n=$n master=$master rotate=$rotate explicit=$explicit" >> "$STATE/rebuild.log"
  case $layout in
    bstack|grid|rows|vspiral) root=v_tiles back=up fwd=down ;;
    monocle) root=h_accordion back=left fwd=right ;;
    stacked) root=v_accordion back=up fwd=down ;;
    *) root=h_tiles back=right fwd=left ;;   # master deck centered columns spiral: mirrored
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

  # Centered with 1-2 windows is just master (but keep saving it as centered)
  build=$layout
  [ "$layout" = "centered" ] && [ "$n" -le 2 ] && build=master
  case $build in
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
    spiral|vspiral)
      # each window splits what is left with the next one, alternating direction
      # (vspiral starts with a top/bottom split)
      for ((k = n - 2; k >= 1; k--)); do "$AEROSPACE" join-with --window-id "${cur[$k]}" "$fwd"; done
      ;;
  esac
fi

[ -n "$rotate" ] && [ "$n" -gt 0 ] && "$AEROSPACE" focus --window-id "${ord[0]}"

echo "$layout" > "$STATE/$ws.layout"
echo "${ord[*]}" > "$STATE/$ws.order"
signature > "$STATE/$ws.sig"
