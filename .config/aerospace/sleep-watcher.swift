// macOS piles every window onto one workspace after sleep. Save each window's
// workspace on sleep (sleep.sh) and put them back on wake (wake.sh).
import Foundation
import AppKit

let dir = NSHomeDirectory() + "/dev/repos/dotfiles/.config/aerospace/"

func run(_ script: String) {
    let t = Process()
    t.executableURL = URL(fileURLWithPath: dir + script)
    try? t.run()
    t.waitUntilExit()
}

// NSApplication.shared connects to the Aqua session so the sleep/wake notifications arrive
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

let nc = NSWorkspace.shared.notificationCenter
nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: nil) { _ in run("sleep.sh") }
nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: nil) { _ in run("wake.sh") }

app.run()
