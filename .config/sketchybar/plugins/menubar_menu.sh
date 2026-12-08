#!/bin/bash
# "<" dropdown: one row per real menu bar extra (hidden under sketchybar).
# Clicking a row presses the real item (via menubar_extras, built by sketchybarrc),
# so its own menu opens below the bar. The popup opens at once with the last list,
# then the rows are rebuilt only if the extras changed. Nothing runs while it's closed.

if [ "$SENDER" != "mouse.clicked" ] || sketchybar --query ice_toggle | grep -A1 '"popup"' | grep -q '"on"'; then
  sketchybar --set ice_toggle popup.drawing=off
  exit 0
fi

exec 2>>/tmp/sketchybar_menubar.log
EXTRAS="$(getconf DARWIN_USER_TEMP_DIR)sketchybar_menubar_extras"
CACHE="${EXTRAS}.list"

sketchybar --set ice_toggle popup.drawing=on
list=$("$EXTRAS" list)
[ -n "$list" ] && [ "$list" = "$(cat "$CACHE" 2>/dev/null)" ] && exit 0
printf '%s' "$list" > "$CACHE"

args=(--remove '/ice_toggle\.item\..*/')
n=0
row() { # name, click action, extra --set properties...
  n=$((n + 1))
  args+=(--add item "ice_toggle.item.$n" popup.ice_toggle
         --set "ice_toggle.item.$n" label="$1" label.padding_left=8 label.padding_right=12
                                    padding_left=10 icon.width=18
                                    click_script="sketchybar --set ice_toggle popup.drawing=off; $2" "${@:3}")
}
while IFS='|' read -r pid name bundle; do
  [ -n "$pid" ] || continue
  # MenuBarAgent / TextInputMenuAgent have no icon of their own
  [[ $bundle == com.apple.MenuBarAgent || $bundle == com.apple.TextInputMenuAgent ]] && bundle=com.apple.systempreferences
  row "$name" "'$EXTRAS' press $pid '$name'" \
      icon.background.drawing=on icon.background.image="app.$bundle" icon.background.image.scale=0.5
done <<< "$list"

# Fallback: the old behaviour, revealing the real menu bar for 10s
row "Show real menu bar" "~/.config/sketchybar/plugins/toggle_hiddenbar.sh" label.color=0xFF888888 icon=""

sketchybar "${args[@]}"
