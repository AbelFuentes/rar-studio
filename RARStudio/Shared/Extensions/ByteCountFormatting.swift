import Foundation

extension Int64 {
    /// Human readable file size, e.g. "1.2 MB".
    var formattedByteCount: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}

extension Int {
    var formattedByteCount: String {
        Int64(self).formattedByteCount
    }
}
