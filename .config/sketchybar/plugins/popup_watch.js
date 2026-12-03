// Started by layout.sh when the layout popup opens. Closes it on a mouse press
// outside sketchybar's windows (clicks on the bar/popup are left to sketchybar),
// and exits once the popup is gone.
// ponytail: 50ms poll of the mouse buttons; no global click event without Accessibility/Input Monitoring
ObjC.import('AppKit');
ObjC.import('CoreGraphics');

const app = Application.currentApplication();
app.includeStandardAdditions = true;
const screenH = $.NSScreen.screens.objectAtIndex(0).frame.size.height;

function sketchybarWindows() {
  const list = ObjC.castRefToObject($.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly, 0)).js;
  return list.map(w => w.js)
    .filter(w => w.kCGWindowOwnerName.js === 'sketchybar')
    .map(w => { const b = w.kCGWindowBounds.js; return { x: b.X.js, y: b.Y.js, w: b.Width.js, h: b.Height.js }; });
}

function run() {
  for (let i = 0; i < 20 * 60 * 10; i++) { // give up after 10 minutes
    delay(0.05);
    const wins = sketchybarWindows();
    // Popup windows sit below the bar; none left means it was closed some other way
    if (i > 10 && !wins.some(b => b.y >= 30)) return;
    if (Number($.NSEvent.pressedMouseButtons) === 0) continue; // bridged as a string
    const p = $.NSEvent.mouseLocation;
    const x = p.x, y = screenH - p.y;
    if (wins.some(b => x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h)) continue;
    app.doShellScript("/run/current-system/sw/bin/sketchybar --set layout popup.drawing=off; " +
      "'/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli' --set-variables '{\"layout_popup\":0}'");
    return;
  }
}
