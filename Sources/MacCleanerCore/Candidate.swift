import Foundation

public struct Candidate: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let url: URL
    public var sizeBytes: Int64
    public let category: String
    public let risk: Int
    public let requiresAdmin: Bool
    public var isSelected: Bool

    public init(
        id: UUID = UUID(),
        url: URL,
        sizeBytes: Int64,
        category: String,
        risk: Int,
        requiresAdmin: Bool,
        isSelected: Bool = true
    ) {
        self.id = id
        self.url = url
        self.sizeBytes = sizeBytes
        self.category = category
        self.risk = risk
        self.requiresAdmin = requiresAdmin
        self.isSelected = isSelected
    }

    public var displayPath: String {
        url.path
    }
}
