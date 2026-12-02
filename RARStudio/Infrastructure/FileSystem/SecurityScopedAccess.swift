import Foundation

/// Thin wrapper around security-scoped resource access.
///
/// Paths returned by `NSOpenPanel` / `NSSavePanel` are already accessible while
/// the app is running. Persisted file URLs (bookmarks) need an explicit
/// `startAccessingSecurityScopedResource()` / `stopAccessingSecurityScopedResource()`
/// pair, which is what this helper centralizes.
enum SecurityScopedAccess {
    /// Runs `body` while security-scoped access to `url` is active.
    ///
    /// The pair is balanced even if `body` throws, and no error is raised for
    /// URLs that are not security scoped (the call simply returns `false`).
    @discardableResult
    static func withAccess<T>(to url: URL, perform body: (URL) throws -> T) rethrows -> T {
        let didStart = url.startAccessingSecurityScopedResource()
        defer {
            if didStart { url.stopAccessingSecurityScopedResource() }
        }
        return try body(url)
    }
}
