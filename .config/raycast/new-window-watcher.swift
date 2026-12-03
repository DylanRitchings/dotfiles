// Raycast opening an app that already has windows on another workspace makes
// AeroSpace jump there. Instead, go back to the workspace Raycast was opened
// from and open a new window of the app there (scripts/open-here.sh).
// Started from aerospace.toml after-startup-command.
// ponytail: any Raycast action that focuses an app counts, so Raycast's "switch to window" also opens a new window
import AppKit

let aerospace = "/opt/homebrew/bin/aerospace"
let openHere = NSString("~/dev/repos/dotfiles/.config/raycast/scripts/open-here.sh").expandingTildeInPath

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

var launchedFrom: String? // workspace focused when Raycast came to the front
var lastApp: String?      // app in front before Raycast; it getting focus back just means Raycast closed

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
) { note in
    guard let activated = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
          let id = activated.bundleIdentifier else { return }
    log("activated \(id) launchedFrom=\(launchedFrom ?? "-") lastApp=\(lastApp ?? "-")")
    if id == "com.raycast.macos" {
        launchedFrom = run([aerospace, "list-workspaces", "--focused"])
        return
    }
    let previous = lastApp
    lastApp = id
    guard let ws = launchedFrom, id != previous else { launchedFrom = nil; return }
    launchedFrom = nil
    // Nothing to fix if the app already has a window here, or none anywhere (a fresh launch opens here)
    let here = run([aerospace, "list-windows", "--workspace", ws, "--app-bundle-id", id, "--count"])
    let all = Int(run([aerospace, "list-windows", "--monitor", "all", "--app-bundle-id", id, "--count"])) ?? 0
    log("  ws=\(ws) here=\(here) all=\(all)")
    guard here == "0", all > 0 else { return }
    log("  opening new window on \(ws)")
    DispatchQueue.global().async {
        run([aerospace, "workspace", ws])
        run([openHere, id])
    }
}

app.run()
