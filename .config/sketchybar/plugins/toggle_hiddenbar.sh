#!/bin/bash
# macOS 27 hides overflow menu bar items behind a native chevron in the real
# menu bar, which sketchybar covers. Hide sketchybar, expand the chevron,
# then put everything back after a few seconds.
# ponytail: fixed timeout, restore on mouse-exit if it feels too short/long.

press_chevron() {
  "$(getconf DARWIN_USER_TEMP_DIR)sketchybar_menubar_extras" overflow
}

exec 2>>/tmp/sketchybar_toggle.log
sketchybar --bar hidden=on
press_chevron
sleep 10
press_chevron
sketchybar --bar hidden=off
