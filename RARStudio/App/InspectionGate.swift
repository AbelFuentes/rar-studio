import Foundation

/// Limits how many `lsar` processes run at the same time.
///
/// Importing a folder of archives must not spawn an unbounded number of child
/// processes, so inspections acquire a slot first.
actor InspectionGate {
    private let limit: Int
    private var activeCount = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(limit: Int = 2) {
        self.limit = max(1, limit)
    }

    func acquire() async {
        if activeCount < limit {
            activeCount += 1
            return
        }

        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }

    func release() {
        if waiters.isEmpty {
            activeCount = max(0, activeCount - 1)
        } else {
            // The resumed waiter takes over the slot that was just released.
            waiters.removeFirst().resume()
        }
    }
}
