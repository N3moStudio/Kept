import Foundation

public struct DefaultHabitScoreCalculator: HabitScoreCalculating {
    public let alpha: Double
    public let calendar: Calendar
    public let frequencyEvaluator: any FrequencyEvaluating

    public init(
        alpha: Double = 0.05,
        calendar: Calendar = .current,
        frequencyEvaluator: (any FrequencyEvaluating)? = nil
    ) {
        self.alpha = alpha
        self.calendar = calendar
        self.frequencyEvaluator = frequencyEvaluator
            ?? DefaultFrequencyEvaluator(calendar: calendar)
    }

    public func currentScore(
        for habit: Habit,
        completions: [Completion],
        asOf date: Date
    ) -> Double {
        let start = habit.effectiveStart(completions: completions, calendar: calendar)
        let history = scoreHistory(
            for: habit,
            completions: completions,
            from: start,
            to: date
        )
        return history.last?.score ?? 0.0
    }

    public func scoreHistory(
        for habit: Habit,
        completions: [Completion],
        from startDate: Date,
        to endDate: Date
    ) -> [DailyScore] {
        let effectiveStartDay = calendar.startOfDay(
            for: habit.effectiveStart(completions: completions, calendar: calendar)
        )
        let firstDay = max(calendar.startOfDay(for: startDate), effectiveStartDay)
        let lastDay = calendar.startOfDay(for: endDate)
        guard firstDay <= lastDay else { return [] }

        let habitCompletions = completions.filter { $0.habitID == habit.id }
        let completionsByDay = Dictionary(grouping: habitCompletions) { calendar.startOfDay(for: $0.date) }
        let due = (frequencyEvaluator as? DefaultFrequencyEvaluator)?
            .preparedDueCheck(for: habit, completions: habitCompletions)

        func counted(_ day: Date) -> Bool {
            guard !habit.isOnVacation(on: day, calendar: calendar) else { return false }
            guard let due else {
                return frequencyEvaluator.isCounted(
                    habit: habit, on: day, completions: habitCompletions, calendar: calendar
                )
            }
            if due(day) { return true }
            // An early completion restarts an interval. Count that work even
            // though it was not due. Negative habits never re-anchor on slips.
            guard case .everyNDays = habit.frequency, EveryNDaysCycle.canReanchor(habit) else { return false }
            return completionsByDay[day]?.contains { $0.value > 0 } == true
        }

        var score = 0.0
        var result: [DailyScore] = []
        var day = firstDay
        while day <= lastDay {
            if counted(day) {
                let value = DailyValue.compute(
                    for: habit,
                    completionsOnDay: completionsByDay[day] ?? []
                )
                score = (1 - alpha) * score + alpha * value
            }
            result.append(DailyScore(date: day, score: score))
            // Re-anchored, because adding a day to a midnight does not
            // always land on one: in a zone whose DST transition happens
            // *at* 00:00 (America/Havana) the day's first instant is
            // 01:00, and every step after keeps that hour — while the
            // completions being scored are bucketed at true midnights.
            day = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: day)!)
        }
        return result
    }
}
