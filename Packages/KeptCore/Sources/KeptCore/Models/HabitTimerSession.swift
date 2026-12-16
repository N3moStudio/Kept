import Foundation

nonisolated public struct HabitTimerSession: Codable, Equatable, Identifiable, Sendable {
    public struct End: Codable, Equatable, Sendable {
        public let stoppedAt: Date
        public let loggingInstant: Date
    }

    public let id: UUID
    public let startedAt: Date
    public private(set) var end: End?

    // Optional fields let existing encoded sessions resume with zero paused time.
    public private(set) var pausedAt: Date?
    private var excludedSeconds: TimeInterval?

    public func changingPause(to paused: Bool, at date: Date) -> Self? {
        guard end == nil, paused != (pausedAt != nil), date >= startedAt else { return nil }
        var result = self
        if let pause = pausedAt {
            guard date >= pause else { return nil }
            result.excludedSeconds = (excludedSeconds ?? 0) + date.timeIntervalSince(pause)
            result.pausedAt = nil
        } else {
            result.pausedAt = date
        }
        return result
    }

    public init(startedAt: Date) {
        self.id = UUID()
        self.startedAt = startedAt
    }

    public func stopped(at date: Date, dayBoundary: DayBoundary) -> Self {
        var session = self
        session.end = End(stoppedAt: date, loggingInstant: dayBoundary.loggingInstant(for: date))
        return session
    }

    public func elapsedSeconds(at date: Date) -> Int {
        let elapsed = (pausedAt ?? end?.stoppedAt ?? date).timeIntervalSince(startedAt) - (excludedSeconds ?? 0)
        guard elapsed.isFinite, elapsed > 0 else { return 0 }
        return Int(exactly: elapsed.rounded(.down)) ?? Int.max
    }
}
