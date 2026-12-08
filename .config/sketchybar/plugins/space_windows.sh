#!/bin/bash

: ${SENDER:=space_change}

AEROSPACE="/opt/homebrew/bin/aerospace"
SKETCHYBAR="/run/current-system/sw/bin/sketchybar"

source ~/.config/sketchybar/plugins/icon_map.sh > /dev/null 2>&1 || true
source ~/.config/sketchybar/theme.sh

all_windows=$("$AEROSPACE" list-windows --all --format "%{workspace}	%{app-name}" 2>/dev/null)

current_space="${AEROSPACE_FOCUSED_WORKSPACE:-$("$AEROSPACE" list-workspaces --focused 2>/dev/null)}"

sketchybar_args=()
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
    set_args=(--set "space.$s" label="${icon_strip# }" label.padding_right=8 icon.padding_right=5)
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
