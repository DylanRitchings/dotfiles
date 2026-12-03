#!/bin/bash
# Hide the bar while the front window covers the whole screen. topmost=on
# would otherwise draw it over fullscreen games (native or borderless, e.g. Civ 6).
# shortcut: compares against the desktop bounds, which span all displays; use per-display frames if a second monitor is added.

full=$(osascript <<'EOF'
tell application "System Events"
  try
    set w to front window of (first process whose frontmost is true)
    if value of attribute "AXFullScreen" of w then return true
    set winY to item 2 of (position of w as list)
    set winH to item 2 of (size of w as list)
  on error
    return false
  end try
end tell
tell application "Finder" to set screenH to item 4 of (bounds of window of desktop as list)
return (winY is less than or equal to 0) and (winH is greater than or equal to screenH)
EOF
)

want=off
[ "$full" = "true" ] && want=on
# Only touch the bar on a change; re-sending hidden every poll redraws it.
sketchybar --query bar | grep -q "\"hidden\": \"$want\"" || sketchybar --bar hidden=$want
