#!/bin/bash
# macOS 27 hides overflow menu bar items behind a native chevron in the real
# menu bar, which sketchybar covers. Hide sketchybar, expand the chevron,
# then put everything back after a few seconds.
# ponytail: fixed timeout, restore on mouse-exit if it feels too short/long.

press_chevron() {
  osascript -e 'tell application "System Events" to tell process "MenuBarAgent" to perform action "AXPress" of last UI element of menu bar 1' >/dev/null
}

exec 2>>/tmp/sketchybar_toggle.log
sketchybar --bar hidden=on
press_chevron
sleep 10
press_chevron
sketchybar --bar hidden=off
