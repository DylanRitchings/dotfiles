#!/bin/bash
# Workspace pills: app icons per workspace and the active highlight.
# Run by the "spaces" item and by AeroSpace's exec-on-workspace-change (auto-split.sh).

AEROSPACE="/opt/homebrew/bin/aerospace"
SKETCHYBAR="/run/current-system/sw/bin/sketchybar"
OCCUPIED="$(getconf DARWIN_USER_TEMP_DIR)sketchybar_spaces_occupied" # " 1 3 5 " from the last full run

source ~/.config/sketchybar/theme.sh

# Workspace switch (AeroSpace passes both): move the highlight first with one
# sketchybar call. AeroSpace and sketchybar are both busy during a switch, so the
# full refresh below waits 100-500ms on AeroSpace; this asks neither for anything.
prev=$AEROSPACE_PREV_WORKSPACE
if [ -n "$prev" ] && [ "$prev" != "$AEROSPACE_FOCUSED_WORKSPACE" ]; then
  read -r occupied < "$OCCUPIED" 2>/dev/null
  if [[ " $occupied " == *" $prev "* ]]; then
    prev_style=(background.drawing=on background.color=$SURFACE icon.color=$TEXT_2 label.color=$TEXT_2)
  else
    prev_style=(background.drawing=off icon.color=$TEXT_3)
  fi
  "$SKETCHYBAR" --set "space.$AEROSPACE_FOCUSED_WORKSPACE" background.drawing=on background.color=$SURFACE_HI icon.color=$TEXT label.color=$TEXT \
                --set "space.$prev" "${prev_style[@]}"
fi

source ~/.config/sketchybar/plugins/icon_map.sh > /dev/null 2>&1 || true

all_windows=$("$AEROSPACE" list-windows --all --format "%{workspace}	%{app-name}" 2>/dev/null)

current_space="${AEROSPACE_FOCUSED_WORKSPACE:-$("$AEROSPACE" list-workspaces --focused 2>/dev/null)}"

sketchybar_args=()
occupied=""
for s in {1..9}; do
  icon_strip=""
  while IFS=$'\t' read -r ws app; do
    [[ "$ws" != "$s" || -z "$app" ]] && continue
    __icon_map "$app"
    icon_strip+=" $icon_result"
  done <<< "$all_windows"

  if [ -z "$icon_strip" ]; then
    set_args=(--set "space.$s" label="" label.padding_right=0 icon.padding_right=8)
  else
    set_args=(--set "space.$s" label="${icon_strip# }" label.padding_right=8 icon.padding_right=9)
    occupied+=" $s"
  fi

  # active: bright pill; occupied: dim pill; empty: just a dim number
  if [ "$s" = "$current_space" ]; then
    set_args+=(background.drawing=on background.color=$SURFACE_HI icon.color=$TEXT label.color=$TEXT)
  elif [ -n "$icon_strip" ]; then
    set_args+=(background.drawing=on background.color=$SURFACE icon.color=$TEXT_2 label.color=$TEXT_2)
  else
    set_args+=(background.drawing=off icon.color=$TEXT_3)
  fi

  sketchybar_args+=("${set_args[@]}")
done

"$SKETCHYBAR" "${sketchybar_args[@]}"
echo "$occupied " > "$OCCUPIED"
