import Foundation

/// Only two distinct, recorded resets close a gap. The start of tracking
/// might be long after the last occurrence, and the open timer is still growing.
public struct ResetIntervals: Sendable {
    public let gaps: [TimeInterval]
    public let latest: Date?
    public let shortest: TimeInterval?
    public let longest: TimeInterval?
    public let average: TimeInterval?

    public init(_ tracker: TimeSinceTracker, asOf now: Date) {
        let dates = tracker.orderedResets.map(\.date).filter { $0 >= tracker.startedAt && $0 <= now }
        let intervals = zip(dates, dates.dropFirst()).compactMap { start, end -> TimeInterval? in
            let delta = end.timeIntervalSince(start)
            return delta > 0 && delta.isFinite ? delta : nil
        }
        gaps = intervals
        latest = dates.last
        shortest = intervals.min()
        longest = intervals.max()
        average = intervals.isEmpty ? nil : intervals.reduce(0, +) / Double(intervals.count)
    }

    public func shorterCount(than duration: TimeInterval) -> Int {
        gaps.filter { $0 < duration }.count
    }
}
