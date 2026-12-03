#!/bin/bash
# Make Alacritty opaque while one of its windows on the focused workspace has
# other windows behind it (floating, stacked/tabbed, fullscreen); otherwise
# reset to the alacritty.toml opacity.
# ponytail: applies to every Alacritty window; alacritty's window ids can't be mapped from aerospace's

AEROSPACE="/opt/homebrew/bin/aerospace"
ALACRITTY="/opt/homebrew/bin/alacritty"

pgrep -xq alacritty || exit 0

if "$AEROSPACE" list-windows --workspace focused --format '%{app-name}|%{window-layout}|%{window-is-fullscreen}' \
    | grep -qE '^Alacritty\|(floating|[hv]_accordion)\||^Alacritty\|.*\|true$'; then
  "$ALACRITTY" msg config -w -1 window.opacity=1
else
  "$ALACRITTY" msg config -w -1 -r
fi
