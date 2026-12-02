import AppKit

/// Minimal application delegate.
///
/// SwiftUI owns the window lifecycle; the delegate only applies process-wide
/// appearance and lifecycle decisions that SwiftUI does not express directly.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // RAR Studio is a dark-only experience; forcing the dark appearance keeps the
        // window chrome (title bar, menus, sheets) consistent with the glass surface.
        NSApp.appearance = NSAppearance(named: .darkAqua)

        AppLog.app.info("RAR Studio launched")
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
