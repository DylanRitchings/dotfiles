// Real macOS menu bar extras, read straight from each app's AXExtrasMenuBar.
//   menubar_extras list               -> "pid|name|bundle-id|key" per item, left to right
//   menubar_extras press <pid> <name> -> open that item's menu below the bar
// macOS 27 only exposes items in the overflow ("Show Hidden Menu Bar Items" chevron)
// while it is expanded, so both commands expand it briefly and collapse it again.
// The chevron sits under sketchybar, so nothing visible changes.
// Built by sketchybarrc with `swiftc -O` (no interpreter left running).
import AppKit
import ApplicationServices

func attr(_ el: AXUIElement, _ name: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(el, name as CFString, &v) == .success ? v : nil
}

func children(_ el: AXUIElement) -> [AXUIElement] { (attr(el, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }

func extrasBar(_ pid: pid_t) -> AXUIElement? {
    attr(AXUIElementCreateApplication(pid), "AXExtrasMenuBar").map { $0 as! AXUIElement }
}

// Menu bar items of one app, in tree order (MenuBarAgent wraps each in a group).
func items(_ pid: pid_t) -> [AXUIElement] {
    var out: [AXUIElement] = []
    func walk(_ el: AXUIElement) {
        for k in children(el) {
            if attr(k, kAXRoleAttribute) as? String == kAXMenuBarItemRole { out.append(k) } else { walk(k) }
        }
    }
    if let bar = extrasBar(pid) { walk(bar) }
    return out
}

func width(_ el: AXUIElement) -> CGFloat {
    var s = CGSize.zero
    if let v = attr(el, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
    return s.width
}

func x(_ el: AXUIElement) -> CGFloat {
    var p = CGPoint.zero
    if let v = attr(el, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
    return p.x
}

// Apple's own extras only carry an identifier such as com.apple.menuextra.now-playing
let appleNames = ["controlcenter": "Control Centre", "airdrop": "AirDrop", "wifi": "Wi-Fi", "now-playing": "Now Playing",
                  "focusmode": "Focus", "screenmirroring": "Screen Mirroring", "textinput": "Text Input"]

func name(_ el: AXUIElement, _ app: NSRunningApplication) -> String {
    if let id = attr(el, kAXIdentifierAttribute) as? String, id.hasPrefix("com.apple.menuextra.") {
        let key = String(id.dropFirst("com.apple.menuextra.".count))
        return appleNames[key] ?? key.capitalized
    }
    let appName = app.localizedName ?? "?"
    let text = [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute]
        .compactMap { attr(el, $0) as? String }.first { !$0.isEmpty }
    var n = appName
    if let t = text, !t.localizedCaseInsensitiveContains(appName) {
        n = (app.bundleIdentifier ?? "").hasPrefix("com.apple.") ? t : "\(appName) – \(t)"
    } else if let t = text { n = t }
    // the name goes into a single-quoted click_script and a |-separated line
    return n.replacingOccurrences(of: "|", with: " ").replacingOccurrences(of: "\n", with: " ")
        .replacingOccurrences(of: "'", with: "")
}

// Every real item across running apps; spacers (Hidden Bar / Ice use ~5000pt ones) skipped.
// Background-only (prohibited) processes can't own status items; skipping them halves the scan.
func all() -> [(app: NSRunningApplication, el: AXUIElement)] {
    NSWorkspace.shared.runningApplications.filter { $0.activationPolicy != .prohibited }.flatMap { app in
        items(app.processIdentifier).filter { el in
            // MenuBarAgent also exposes an unnamed element while the overflow is expanded
            width(el) > 0 && width(el) <= 300 && (app.bundleIdentifier != "com.apple.MenuBarAgent"
                || (attr(el, kAXIdentifierAttribute) as? String)?.hasPrefix("com.apple.menuextra.") == true)
        }.map { (app, $0) }
    }
}

let agent = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent").first
let chevron = agent.flatMap { extrasBar($0.processIdentifier) }.flatMap { bar in
    children(bar).first { attr($0, kAXIdentifierAttribute) as? String == "menu-bar-overflow-indicator" }
}

// Toggle the chevron; the hidden apps' items appear in their AX trees shortly after
// ponytail: fixed settle delay; raise it if overflowed rows go missing
func toggleOverflow() {
    guard let c = chevron else { return }
    AXUIElementPerformAction(c, kAXPressAction as CFString)
    usleep(150_000)
}

func find(_ pid: pid_t, _ n: String) -> AXUIElement? {
    guard let app = NSRunningApplication(processIdentifier: pid) else { return nil }
    return items(pid).first { name($0, app) == n }
}

let args = CommandLine.arguments
if args.count == 4, args[1] == "press", let pid = pid_t(args[2]) {
    if let el = find(pid, args[3]) {
        exit(AXUIElementPerformAction(el, kAXPressAction as CFString) == .success ? 0 : 1)
    }
    toggleOverflow()
    let ok = find(pid, args[3]).map { AXUIElementPerformAction($0, kAXPressAction as CFString) == .success } ?? false
    toggleOverflow() // the opened menu stays open
    exit(ok ? 0 : 1)
}

var seen = Set<String>()
var rows: [(x: CGFloat, pid: pid_t, name: String, bundle: String)] = []
func collect() {
    for (app, el) in all() {
        let n = name(el, app), b = app.bundleIdentifier ?? ""
        if seen.insert("\(app.processIdentifier)|\(n)").inserted { rows.append((x(el), app.processIdentifier, n, b)) }
    }
}
collect()
toggleOverflow()
collect()
toggleOverflow()
// Last field is the key used to remember hidden items: the bundle id alone when the
// app has one item (names like "AeroSpace – 2" change), else bundle id + name.
let perApp = Dictionary(grouping: rows, by: { $0.pid }).mapValues { $0.count }
for r in rows.sorted(by: { $0.x < $1.x }) {
    print("\(r.pid)|\(r.name)|\(r.bundle)|\(perApp[r.pid]! > 1 ? "\(r.bundle):\(r.name)" : r.bundle)")
}
