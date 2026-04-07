import Foundation

/// Obraz Docker wytypowany do usunięcia (brak kontenera odnoszącego się do tej warstwy).
public struct DockerImageCandidate: Identifiable, Hashable, Sendable {
    public let id: String
    public let repository: String
    public let tag: String
    public let imageId: String
    public let sizeBytes: Int64
    public let risk: Int
    public var isSelected: Bool

    public var displayReference: String {
        if repository == "<none>" || tag == "<none>" {
            return String(imageId.prefix(19))
        }
        return "\(repository):\(tag)"
    }

    public init(
        id: String,
        repository: String,
        tag: String,
        imageId: String,
        sizeBytes: Int64,
        risk: Int,
        isSelected: Bool = true
    ) {
        self.id = id
        self.repository = repository
        self.tag = tag
        self.imageId = imageId
        self.sizeBytes = sizeBytes
        self.risk = risk
        self.isSelected = isSelected
    }

    /// Argument dla `docker rmi` (tagowany ref lub ID przy wiszących).
    public var rmiReference: String {
        if repository != "<none>", tag != "<none>", !repository.isEmpty {
            return "\(repository):\(tag)"
        }
        return imageId
    }
}
