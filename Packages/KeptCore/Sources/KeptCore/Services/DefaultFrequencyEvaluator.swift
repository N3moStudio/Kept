import Foundation

public struct DefaultFrequencyEvaluator: FrequencyEvaluating {
    public let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func isDue(habit: Habit, on date: Date, completions: [Completion]) -> Bool {
        evaluate(habit: habit, on: date, completions: completions, countingOwnDay: false)
    }

    public func isOutstanding(habit: Habit, on date: Date, completions: [Completion]) -> Bool {
        evaluate(habit: habit, on: date, completions: completions, countingOwnDay: true)
    }

    /// Prepare once per habit when a view needs a whole run of dates.
    /// Keep duplicate positive records for weekly totals. Cycle anchors only
    /// need the latest earlier day, so duplicates have no effect there.
    func preparedDueCheck(for habit: Habit, completions: [Completion]) -> (Date) -> Bool {
        let start = calendar.startOfDay(for: habit.effectiveStart(completions: completions, calendar: calendar))
        let days: [Date]
        switch habit.frequency {
        case .daysPerWeek, .everyNDays:
            days = completions.compactMap { record in
                guard record.habitID == habit.id, record.value > 0,
                      !habit.isOnVacation(on: record.date, calendar: calendar) else { return nil }
                return calendar.startOfDay(for: record.date)
            }.sorted()
        case .daily, .specificDays:
            days = []
        }
        let history = History(start: start, days: days)
        return { day in
            evaluate(habit: habit, on: day, completions: completions, countingOwnDay: false, history: history)
        }
    }

    private struct History {
        let start: Date
        let days: [Date]

        /// First position outside a sorted prefix, including duplicate dates.
        func prefixCount(while matches: (Date) -> Bool) -> Int {
            var low = 0
            var high = days.count
            while low < high {
                let mid = low + (high - low) / 2
                if matches(days[mid]) { low = mid + 1 } else { high = mid }
            }
            return low
        }
    }

    private func evaluate(
        habit: Habit,
        on date: Date,
        completions: [Completion],
        countingOwnDay: Bool,
        history: History? = nil
    ) -> Bool {
        let day = calendar.startOfDay(for: date)
        guard !habit.isOnVacation(on: day, calendar: calendar) else { return false }
        let effectiveStartDay = history?.start ?? calendar.startOfDay(
            for: habit.effectiveStart(completions: completions, calendar: calendar)
        )
        guard day >= effectiveStartDay else { return false }
        if let archivedAt = habit.archivedAt {
            let archivedDay = calendar.startOfDay(for: archivedAt)
            guard day <= archivedDay else { return false }
        }

        switch habit.frequency {
        case .daily:
            return true

        case .specificDays(let weekdays):
            let weekdayInt = calendar.component(.weekday, from: day)
            guard let weekday = Weekday(rawValue: weekdayInt) else { return false }
            return weekdays.contains(weekday)

        case .everyNDays(let n):
            // Anchored to the last day the habit was done, not to a
            // fixed grid from `createdAt` — doing it early restarts
            // the clock. Only completions strictly before `day` are
            // read, so this stays monotonic and `isDue` /
            // `isOutstanding` still agree. See `EveryNDaysCycle`.
            //
            // Guarded here rather than left to `EveryNDaysCycle.isDue`:
            // the anchor is an argument expression, so it would be
            // computed — an O(completions) scan, per day, per habit —
            // before the interval was ever checked. A corrupt or
            // hand-edited backup can decode `.everyNDays(0)`; neither
            // `Frequency.init(from:)` nor `CSVBackupCoder` range-checks
            // it.
            guard n > 0 else { return false }
            let anchor: Date
            if let history {
                let created = calendar.startOfDay(for: habit.createdAt)
                anchor = EveryNDaysCycle.canReanchor(habit)
                    ? EveryNDaysCycle.anchorDay(before: day, in: history.days, fallback: created)
                    : created
            } else {
                anchor = EveryNDaysCycle.anchorDay(
                    for: habit, before: day, completions: completions, calendar: calendar
                )
            }
            return EveryNDaysCycle.isDue(interval: n, on: day, anchoredAt: anchor, calendar: calendar)

        case .daysPerWeek(let target):
            guard target > 0 else { return false }
            let windowStart = calendar.date(byAdding: .day, value: -6, to: day)!
            // `isDue` stops at the day before, so the answer can't be
            // rewritten by logging the day itself. `isOutstanding`
            // includes it, because doing the work is precisely what
            // clears the rest of the week.
            let windowEnd = countingOwnDay
                ? day
                : calendar.date(byAdding: .day, value: -1, to: day)!

            if let history {
                let before = history.prefixCount { $0 < windowStart }
                let through = history.prefixCount { $0 <= windowEnd }
                return through - before < target
            }
            let countInWindow = completions.reduce(into: 0) { count, completion in
                // `value > 0` matters: `CompletionToggler` leaves a
                // zeroed record behind when the day carries a note, and
                // an unchecked day is not a completion.
                guard completion.habitID == habit.id, completion.value > 0 else { return }
                let completionDay = calendar.startOfDay(for: completion.date)
                if completionDay >= windowStart && completionDay <= windowEnd,
                   !habit.isOnVacation(on: completionDay, calendar: calendar) {
                    count += 1
                }
            }
            return countInWindow < target
        }
    }
}
