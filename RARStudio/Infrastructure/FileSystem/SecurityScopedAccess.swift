import Foundation

/// Thin wrapper around security-scoped resource access.
///
/// Paths returned by `NSOpenPanel` / `NSSavePanel` and dropped files are already
/// accessible through a sandbox extension for the app's lifetime. Persisted URLs
/// (bookmarks) need an explicit start/stop pair, which is what this helper
/// centralizes. Access started here must stay open while an inspection runs, so
/// callers keep the token instead of stopping immediately.
enum SecurityScopedAccess {
    /// Runs `body` while security-scoped access to `url` is active.
    @discardableResult
    static func withAccess<T>(to url: URL, perform body: (URL) throws -> T) rethrows -> T {
        let didStart = url.startAccessingSecurityScopedResource()
        defer {
            if didStart { url.stopAccessingSecurityScopedResource() }
        }
        return try body(url)
    }

    /// Starts access and reports whether a balanced `stopAccess` is required.
    static func beginAccess(to url: URL) -> Bool {
        url.startAccessingSecurityScopedResource()
    }

    static func endAccess(to url: URL) {
        url.stopAccessingSecurityScopedResource()
    }
}
