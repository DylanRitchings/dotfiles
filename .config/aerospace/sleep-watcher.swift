// macOS drops windows from AeroSpace while the screen is off, and they come back piled onto one
// workspace. save.sh keeps the window -> workspace layout current while awake; this freezes it
// when the screen sleeps or locks, and runs wake.sh on wake/unlock (bsp_tiling.sh moves the windows back).
import Foundation
import AppKit

let wakeScript = NSHomeDirectory() + "/dev/repos/dotfiles/.config/aerospace/wake.sh"

func freeze() { FileManager.default.createFile(atPath: "/tmp/aerospace_frozen", contents: nil) }
func wake() { try? Process.run(URL(fileURLWithPath: wakeScript), arguments: []) }

// NSApplication.shared connects to the Aqua session so the sleep/wake notifications arrive
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

let ws = NSWorkspace.shared.notificationCenter
let dist = DistributedNotificationCenter.default()
for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
    ws.addObserver(forName: name, object: nil, queue: nil) { _ in freeze() }
}
dist.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: nil) { _ in freeze() }
for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
    ws.addObserver(forName: name, object: nil, queue: nil) { _ in wake() }
}
dist.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: nil) { _ in wake() }

app.run()
