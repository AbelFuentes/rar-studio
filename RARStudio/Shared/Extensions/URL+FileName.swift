import Foundation

extension URL {
    /// Last path component, falling back to the full path for degenerate URLs.
    var displayFileName: String {
        let name = lastPathComponent
        return name.isEmpty ? path : name
    }

    /// Lowercased path extension, e.g. `RAR` becomes `rar`.
    var normalizedFileExtension: String {
        pathExtension.lowercased()
    }
}
