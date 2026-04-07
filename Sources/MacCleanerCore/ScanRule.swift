import Foundation

/// Preset scan root: enumerate immediate children and aggregate size per child (directory or file).
public struct ScanRule: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let rootURL: URL
    public let category: String
    public let risk: Int
    public let requiresAdmin: Bool

    public init(
        id: UUID = UUID(),
        rootURL: URL,
        category: String,
        risk: Int,
        requiresAdmin: Bool
    ) {
        self.id = id
        self.rootURL = rootURL
        self.category = category
        self.risk = risk
        self.requiresAdmin = requiresAdmin
    }
}
