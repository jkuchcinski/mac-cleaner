import Foundation

public enum ByteFormat: Sendable {
    public static func display(bytes: Int64) -> String {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useGB, .useMB, .useKB]
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }
}
