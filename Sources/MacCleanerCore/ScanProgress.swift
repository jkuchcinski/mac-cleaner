import Foundation

public struct ScanProgress: Sendable {
    public var itemsProcessed: Int
    public var candidatesFound: Int
    public var skippedCloudItems: Int

    public init(itemsProcessed: Int = 0, candidatesFound: Int = 0, skippedCloudItems: Int = 0) {
        self.itemsProcessed = itemsProcessed
        self.candidatesFound = candidatesFound
        self.skippedCloudItems = skippedCloudItems
    }
}
