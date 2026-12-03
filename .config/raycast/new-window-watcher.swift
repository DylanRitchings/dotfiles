// Raycast opening an app that already has windows on another workspace makes
// AeroSpace jump there. Instead, go back to the workspace Raycast was opened
// from and open a new window of the app there by clicking its File > New Window
// menu item (new-window.applescript), which doesn't activate the app, so the
// window opens on that workspace with a single jump back.
// Started from aerospace.toml after-startup-command.
// ponytail: any Raycast action that focuses an app counts, so Raycast's "switch to window" also opens a new window
import AppKit

let aerospace = "/opt/homebrew/bin/aerospace"
let newWindow = NSString("~/dev/repos/dotfiles/.config/raycast/new-window.applescript").expandingTildeInPath

@discardableResult
func run(_ args: [String]) -> String {
    let p = Process(), out = Pipe()
    p.executableURL = URL(fileURLWithPath: args[0])
    p.arguments = Array(args.dropFirst())
    p.standardOutput = out
    try? p.run()
    p.waitUntilExit()
    return String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

// Activations and decisions, for debugging
let logURL = URL(fileURLWithPath: "/tmp/new-window-watcher.log")
func log(_ s: String) {
    let line = Data("\(Date()) \(s)\n".utf8)
    if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(line); try? h.close() }
    else { try? line.write(to: logURL) }
}

// The Raycast hotkey shows its bar without activating Raycast, so watch for the
// bar's window instead (a Raycast-owned window above layer 0).
// ponytail: 250ms poll of the window list (~0.3% CPU compiled); an Accessibility observer on Raycast would avoid it
func raycastBarVisible() -> Bool {
    guard let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return false }
    return list.contains { ($0[kCGWindowOwnerName as String] as? String) == "Raycast" && ($0[kCGWindowLayer as String] as? Int ?? 0) > 0 }
}

var barOpen = false
var launchedFrom: String?   // workspace focused when the Raycast bar opened
var appBeforeBar: String?   // app in front then; it getting focus back just means the bar closed
var barClosedAt = Date.distantPast

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { _ in
    let visible = raycastBarVisible()
    if visible && !barOpen {
        launchedFrom = run([aerospace, "list-workspaces", "--focused"])
        appBeforeBar = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        log("bar opened ws=\(launchedFrom ?? "-") app=\(appBeforeBar ?? "-")")
    } else if !visible && barOpen {
        barClosedAt = Date()
    }
    barOpen = visible
}

NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
) { note in
    guard let activated = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
          let id = activated.bundleIdentifier, id != "com.raycast.macos" else { return }
    log("activated \(id) launchedFrom=\(launchedFrom ?? "-") barOpen=\(barOpen)")
    // Only activations while the bar is up or just after it closed come from Raycast
    guard let ws = launchedFrom, barOpen || Date().timeIntervalSince(barClosedAt) < 1.5,
          id != appBeforeBar else { launchedFrom = nil; return }
    launchedFrom = nil
    // Nothing to fix if the app already has a window here, or none anywhere (a fresh launch opens here)
    let here = run([aerospace, "list-windows", "--workspace", ws, "--app-bundle-id", id, "--count"])
    let all = Int(run([aerospace, "list-windows", "--monitor", "all", "--app-bundle-id", id, "--count"])) ?? 0
    log("  ws=\(ws) here=\(here) all=\(all)")
    guard here == "0", all > 0 else { return }
    DispatchQueue.global().async {
        run([aerospace, "workspace", ws])
        let item = run(["/usr/bin/osascript", newWindow, id])
        log("  clicked '\(item)' for \(ws)")
        // No New Window menu item: let the app have focus where it is, as Raycast intended
        guard !item.isEmpty else { run(["/usr/bin/open", "-b", id]); return }
        for _ in 0..<20 {
            let win = run([aerospace, "list-windows", "--workspace", ws, "--app-bundle-id", id, "--format", "%{window-id}"])
            if let w = win.split(separator: "\n").first { run([aerospace, "focus", "--window-id", String(w)]); return }
            Thread.sleep(forTimeInterval: 0.1)
        }
    }
}

app.run()
