#!/bin/bash
# "<" dropdown of the real menu bar extras (hidden under sketchybar).
#   click "<"      -> the extras; click a row to open its real menu, cmd-click to hide it
#   cmd-click "<"  -> the hidden extras (also via the "Hidden items" row); cmd-click unhides
# Hidden keys: `defaults read sketchybar.menubar hidden`, one per line (kept out of the
# config folder, where any write would trigger a hotload reload).
# The popup opens at once from the last list, then rows are rebuilt only if the
# extras, the hidden set or the mode changed. Nothing runs while it's closed.

exec 2>>/tmp/sketchybar_menubar.log
source ~/.config/sketchybar/theme.sh
SELF=~/.config/sketchybar/plugins/menubar_menu.sh
EXTRAS="$(getconf DARWIN_USER_TEMP_DIR)sketchybar_menubar_extras" # built by sketchybarrc
CACHE="$EXTRAS.list"   # last `menubar_extras list`
SHOWN="$EXTRAS.shown"  # what the popup rows currently show

hidden_keys() { defaults read sketchybar.menubar hidden 2>/dev/null; }

render() { # mode: main | hidden
  local mode=$1 hidden list sig n=0 nhidden=0 args=(--remove '/ice_toggle\.item\..*/')
  hidden=$(hidden_keys)
  list=$(cat "$CACHE" 2>/dev/null)
  sig=$(printf '%s\n--\n%s\n--\n%s' "$mode" "$hidden" "$list")
  [ "$sig" = "$(cat "$SHOWN" 2>/dev/null)" ] && return
  printf '%s' "$sig" > "$SHOWN"

  row() { # label, click_script, extra --set properties...
    n=$((n + 1))
    args+=(--add item "ice_toggle.item.$n" popup.ice_toggle
           --set "ice_toggle.item.$n" "${ROW_STYLE[@]}" label="$1" label.color=$TEXT
                                      padding_left=12 icon.padding_left=0 icon.padding_right=10 icon.width=20
                                      click_script="$2" "${@:3}")
  }
  while IFS='|' read -r pid name bundle key; do
    [ -n "$pid" ] || continue
    if grep -Fxq -- "$key" <<< "$hidden"; then
      nhidden=$((nhidden + 1)); [ "$mode" = hidden ] || continue
    else
      [ "$mode" = main ] || continue
    fi
    # MenuBarAgent / TextInputMenuAgent have no icon of their own
    [[ $bundle == com.apple.MenuBarAgent || $bundle == com.apple.TextInputMenuAgent ]] && bundle=com.apple.systempreferences
    row "$name" "$SELF click $mode $pid '$name' '$key'" \
        icon.background.drawing=on icon.background.image="app.$bundle" icon.background.image.scale=0.5
  done <<< "$list"

  if [ "$mode" = main ]; then
    [ "$nhidden" -gt 0 ] && row "Hidden items ($nhidden) ›" "$SELF show hidden" label.color=$TEXT_2 icon=""
    # Fallback: the old behaviour, revealing the real menu bar for 10s
    row "Show real menu bar" "sketchybar --set ice_toggle popup.drawing=off; ~/.config/sketchybar/plugins/toggle_hiddenbar.sh" \
        label.color=$TEXT_2 icon=""
  else
    [ "$nhidden" -gt 0 ] || row "No hidden items" "" label.color=$TEXT_3 icon=""
    row "‹ All items (cmd-click to unhide)" "$SELF show main" label.color=$TEXT_2 icon=""
  fi
  # Rows added to an open popup sit under its background and get no clicks;
  # re-showing it in the same message restacks them without a visible redraw.
  sketchybar --query ice_toggle | grep -A1 '"popup"' | grep -q '"on"' \
    && args+=(--set ice_toggle popup.drawing=off --set ice_toggle popup.drawing=on)
  sketchybar "${args[@]}"
}

case "$1" in
  click) # click <mode> <pid> <name> <key>, from a row
    if [ "$MODIFIER" = cmd ]; then
      if grep -Fxq -- "$5" <<< "$(hidden_keys)"; then
        new=$(hidden_keys | grep -Fxv -- "$5")
      else
        new=$(printf '%s\n%s' "$(hidden_keys)" "$5" | grep -v '^$')
      fi
      defaults write sketchybar.menubar hidden -string "$new"
      render "$2"
    else
      sketchybar --set ice_toggle popup.drawing=off
      "$EXTRAS" press "$3" "$4"
    fi
    exit 0 ;;
  show) render "$2"; exit 0 ;;
esac

# Item script: a click on "<" toggles the popup; anything else (mouse.exited.global) closes it
if [ "$SENDER" != "mouse.clicked" ] || sketchybar --query ice_toggle | grep -A1 '"popup"' | grep -q '"on"'; then
  sketchybar --set ice_toggle popup.drawing=off
  exit 0
fi

mode=main
[ "$MODIFIER" = cmd ] && mode=hidden
render "$mode"
sketchybar --set ice_toggle popup.drawing=on
list=$("$EXTRAS" list)
[ -n "$list" ] && [ "$list" != "$(cat "$CACHE" 2>/dev/null)" ] && printf '%s' "$list" > "$CACHE" && render "$mode"
