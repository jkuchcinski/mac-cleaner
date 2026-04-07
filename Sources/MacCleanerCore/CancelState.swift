import Foundation

final class CancelState: @unchecked Sendable {
    private var flag = false
    private let lock = NSLock()

    func reset() {
        lock.lock()
        flag = false
        lock.unlock()
    }

    func cancel() {
        lock.lock()
        flag = true
        lock.unlock()
    }

    func isCancelled() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return flag
    }
}
