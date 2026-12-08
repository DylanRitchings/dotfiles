// Hide the bar while the front window covers a whole display. topmost=on would
// otherwise draw it over fullscreen games (native or borderless, e.g. Civ 6).
// Run by the fullscreen item (every 5s + focus/space/display events); built by
// sketchybarrc with `swiftc -O`. Reads the window list directly (no Apple events,
// ~1ms) and only calls sketchybar when the state changes.
import CoreGraphics
import Foundation

let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
    as? [[String: Any]] ?? []
// Front-to-back order: the first normal-layer window not owned by sketchybar
let front = windows.first {
    $0[kCGWindowLayer as String] as? Int == 0 && $0[kCGWindowOwnerName as String] as? String != "sketchybar"
}
let frame = (front?[kCGWindowBounds as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0) } ?? .null

var count: UInt32 = 0
var displays = [CGDirectDisplayID](repeating: 0, count: 16)
CGGetActiveDisplayList(16, &displays, &count)
let full = displays.prefix(Int(count)).map(CGDisplayBounds).contains { d in
    frame.intersects(d) && frame.minY <= d.minY && frame.height >= d.height
}

let want = full ? "on" : "off"
let state = URL(fileURLWithPath: NSTemporaryDirectory() + "sketchybar_fullscreen.state") // cleared by sketchybarrc
if (try? String(contentsOf: state, encoding: .utf8)) == want { exit(0) }
try? want.write(to: state, atomically: true, encoding: .utf8)
let p = Process()
p.executableURL = URL(fileURLWithPath: "/run/current-system/sw/bin/sketchybar")
p.arguments = ["--bar", "hidden=\(want)"]
try? p.run()
p.waitUntilExit()
