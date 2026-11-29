// Run from any directory: swift path/to/test_background_launch.swift
import AppKit
import ApplicationServices
import CoreGraphics

let workspace = NSWorkspace.shared
guard let front = workspace.frontmostApplication?.processIdentifier else {
    print("Focus check requires an active macOS desktop.")
    exit(1)
}
let app = AXUIElementCreateApplication(front)
func focused(_ attribute: CFString) -> CFTypeRef? {
    guard AXIsProcessTrusted() else { return nil }
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(app, attribute, &value) == .success ? value : nil
}
guard let window = focused(kAXFocusedWindowAttribute as CFString),
      let element = focused(kAXFocusedUIElementAttribute as CFString) else {
    print("Focus check requires Accessibility access and a focused window and control.")
    exit(1)
}
func stillFocused(_ initial: CFTypeRef, _ attribute: CFString) -> Bool {
    guard let current = focused(attribute) else { return false }
    return CFEqual(initial, current)
}

func visibleGames() -> Set<pid_t> {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0) as? [[String: Any]] ?? []
    return Set(windows.compactMap { w in
        guard (w[kCGWindowLayer as String] as? Int) == 0,
              (w[kCGWindowName as String] as? String)?.hasPrefix("Ascend") == true
        else { return nil }
        return w[kCGWindowOwnerPID as String] as? pid_t
    })
}
let previous = visibleGames()
var interrupted = false
let observer = workspace.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification,
        object: nil, queue: nil) { notification in
    let activated = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
    if activated?.processIdentifier != front { interrupted = true }
}
let child = Process()
child.executableURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Ascend.command")
child.arguments = ["--max-fps", "30", "--quit-after", "60"]
try child.run()
var sawGame = false
let timeout = Date(timeIntervalSinceNow: 90)
while child.isRunning && Date() < timeout {
    if workspace.frontmostApplication?.processIdentifier != front
            || !stillFocused(window, kAXFocusedWindowAttribute as CFString)
            || !stillFocused(element, kAXFocusedUIElementAttribute as CFString) { interrupted = true }
    if !sawGame { sawGame = !visibleGames().subtracting(previous).isEmpty }
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.02))
}
workspace.notificationCenter.removeObserver(observer)
guard !child.isRunning, child.terminationStatus == 0, sawGame, !interrupted else {
    print("Background launch failed: new window visible=\(sawGame), focus changed=\(interrupted)")
    exit(1)
}
print("Background window opened. The foreground app, focused window and focused control stayed the same.")
