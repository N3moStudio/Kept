import Foundation

/// One habit's records through the displayed logical day. A streak follows the
/// habit's schedule. Week and month records count distinct goal days, so two
/// sessions on Tuesday can reach a target but cannot earn two days.
public struct PersonalRecords: Equatable, Sendable {
    public struct Period: Equatable, Sendable {
        public let firstDay: Date
        public let lastDay: Date
        public let days: Int
    }

    public let longestStreak: Int
    public let strongestWeek: Period?
    public let bestMonth: Period?

    public init(habit: Habit, completions: [Completion], logicalToday: Date, calendar: Calendar) {
        let end = calendar.startOfDay(for: min(logicalToday, habit.archivedAt ?? logicalToday))
        let history = completions.filter {
            $0.habitID == habit.id && $0.value > 0 && calendar.startOfDay(for: $0.date) <= end
                && !habit.isOnVacation(on: $0.date, calendar: calendar)
        }
        // The shared streak calculator uses archivedAt as its upper bound.
        // Cap even a future archive date at the day shown on screen.
        var tracked = habit
        if tracked.archivedAt != nil { tracked.archivedAt = end }
        longestStreak = DefaultStreakCalculator(calendar: calendar)
            .best(for: tracked, completions: history, asOf: end)

        var weeks: [DateInterval: Int] = [:]
        var months: [DateInterval: Int] = [:]
        func count(_ day: Date) {
            if let week = calendar.dateInterval(of: .weekOfYear, for: day) {
                weeks[week, default: 0] += 1
            }
            if let month = calendar.dateInterval(of: .month, for: day) {
                months[month, default: 0] += 1
            }
        }

        if habit.type == .negative {
            // A slip is a recorded event. Find successes among the scheduled
            // dates without one, including weeks that have no records at all.
            let slips = Set(history.map { calendar.startOfDay(for: $0.date) })
            let isDue: (Date) -> Bool
            if case .daysPerWeek(let quota) = habit.frequency {
                // Any active day can contribute to a flexible weekly quota.
                isDue = { _ in quota > 0 }
            } else {
                isDue = DefaultFrequencyEvaluator(calendar: calendar)
                    .preparedDueCheck(for: habit, completions: history)
            }
            var day = calendar.startOfDay(for: habit.createdAt)
            while day <= end {
                if isDue(day), !slips.contains(day), !habit.isOnVacation(on: day, calendar: calendar) {
                    count(day)
                }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day), next > day else { break }
                day = calendar.startOfDay(for: next)
            }
        } else {
            let byDay = Dictionary(grouping: history) { calendar.startOfDay(for: $0.date) }
            for (day, entries) in byDay where DailyValue.compute(for: habit, completionsOnDay: entries) >= 1 {
                count(day)
            }
        }

        func best(_ totals: [DateInterval: Int]) -> Period? {
            guard let winner = totals.max(by: { lhs, rhs in
                lhs.value == rhs.value ? lhs.key.start < rhs.key.start : lhs.value < rhs.value
            }) else { return nil }
            // Take the final instant inside the period before finding that
            // day's start. Midnight itself can be missing at a DST boundary.
            let last = calendar.startOfDay(for: winner.key.end.addingTimeInterval(-1))
            return Period(
                firstDay: winner.key.start,
                lastDay: min(end, last),
                days: winner.value
            )
        }
        strongestWeek = best(weeks)
        bestMonth = best(months)
    }
}
