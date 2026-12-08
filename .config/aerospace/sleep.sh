#!/bin/bash
# Run by sleep-watcher before sleep: remember which workspace each window is on.
/opt/homebrew/bin/aerospace list-windows --all --format "%{window-id} %{workspace}" > /tmp/aerospace_layout 2>/dev/null
/opt/homebrew/bin/aerospace list-workspaces --focused > /tmp/aerospace_focused_workspace 2>/dev/null
