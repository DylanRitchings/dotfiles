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

var launchedFrom: String? // workspace focused when Raycast came to the front

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
) { note in
    guard let activated = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
          let id = activated.bundleIdentifier else { return }
    if id == "com.raycast.macos" {
        launchedFrom = run([aerospace, "list-workspaces", "--focused"])
        return
    }
    guard let ws = launchedFrom else { return }
    launchedFrom = nil
    // Nothing to fix if the app already has a window here, or none anywhere (a fresh launch opens here)
    let here = run([aerospace, "list-windows", "--workspace", ws, "--app-bundle-id", id, "--count"])
    let all = run([aerospace, "list-windows", "--all", "--app-bundle-id", id, "--count"])
    guard here == "0", all != "0" else { return }
    DispatchQueue.global().async {
        run([aerospace, "workspace", ws])
        run([openHere, id])
    }
}

app.run()
