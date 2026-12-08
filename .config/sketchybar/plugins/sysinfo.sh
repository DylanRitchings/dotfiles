#!/bin/bash
# System resources popup. Stats are read only when the popup opens (no polling);
# each row's click_script opens the matching app/Settings pane.

if [ "$SENDER" != "mouse.clicked" ] || sketchybar --query sysinfo | grep -A1 '"popup"' | grep -q '"on"'; then
  sketchybar --set sysinfo popup.drawing=off
  exit 0
fi

cpu=$(ps -A -o %cpu= | awk -v n="$(sysctl -n hw.ncpu)" '{s+=$1} END {printf "%.0f%%", s/n}')
mem_free=$(memory_pressure | awk -F': ' '/free percentage/ {print $2+0}')
mem_gb=$(( $(sysctl -n hw.memsize) / 1073741824 ))
disk=$(df -H /System/Volumes/Data | awk 'NR==2 {print $5 " · " $4 " free"}')
batt=$(pmset -g batt | awk -F'\t' 'NR==2 {split($2, a, "; "); print a[1] " " a[2]}')

sketchybar --set sysinfo.cpu label="$cpu" \
           --set sysinfo.mem label="$((100 - mem_free))% of ${mem_gb}GB" \
           --set sysinfo.disk label="$disk" \
           --set sysinfo.batt label="$batt" \
           --set sysinfo popup.drawing=on
