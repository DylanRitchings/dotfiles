#!/bin/bash
# Hyper+q: close the focused window (quitting the app only if it was its last
# window), then return to the workspace it was on (otherwise macOS may focus
# another app and AeroSpace follows it to another workspace).

AEROSPACE="/opt/homebrew/bin/aerospace"
ws=$("$AEROSPACE" list-workspaces --focused)
"$AEROSPACE" close --quit-if-last-window
"$AEROSPACE" workspace "$ws"
