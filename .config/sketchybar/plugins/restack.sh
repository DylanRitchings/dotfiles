#!/bin/bash
# Clicking empty bar space orders the black bar window above the item windows.
# Re-applying topmost fixes the stacking but recreates every window (visible
# flash), so only do it when the full-width bar window is actually in front.

front=$(osascript -l JavaScript <<'EOF'
ObjC.import('CoreGraphics');
const list = ObjC.castRefToObject($.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly, 0)).js;
const w = list.map(w => w.js).find(w => w.kCGWindowOwnerName.js == 'sketchybar' && w.kCGWindowBounds.js.X.js >= 0);
w ? w.kCGWindowBounds.js.Width.js : 0;
EOF
)

[ "$front" -ge 1000 ] && sketchybar --bar topmost=on
