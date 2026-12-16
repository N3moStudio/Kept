import Foundation
import Testing
import KeptCore
@testable import Kept

@Suite("Counter goals and vacation history")
struct HabitOptionsTests {
    private let calendar = TestCalendar.utc(firstWeekday: 2)
    private func day(_ index: Int) -> Date { TestCalendar.day(index) }

    private func water(_ frequency: Frequency = .daily) -> Habit {
        Habit(name: "Drink water", frequency: frequency, type: .counter(target: 8),
              createdAt: day(0), options: HabitOptions(unit: "  water\n bottles  "))
    }

    @Test("The first bottle has a tint and zero has none, with either appearance setting")
    func bottleProgress() {
        let habit = water()
        #expect(habit.counterUnit == "water bottles")
        #expect(HabitOptions(unit: " \n ").unit == nil)
        #expect(HabitOptions(unit: String(repeating: "a", count: 50)).unit?.count == HabitOptions.unitLimit)
        var prior = -1.0
        for i in 0...9 {
            let record = Completion(habitID: habit.id, date: day(0), value: Double(i))
            let state = HabitRowState.resolve(habit: habit, completions: [record], calendar: calendar, asOf: day(0))
            let progressive = HabitHistoryGrid.tintAmount(progress: state.progress, progressive: true)
            let fixed = HabitHistoryGrid.tintAmount(progress: state.progress, progressive: false)
            #expect(state.status == (i == 0 ? .none : (i < 8 ? .partial : .complete)))
            #expect(fixed == (i == 0 ? 0 : (i < 8 ? 0.45 : 1)))
            if i <= 8 { #expect(progressive > prior) }
            if i == 0 { #expect(progressive == 0) }
            if i == 1 { #expect(progressive >= 0.32) }
            if i >= 8 { #expect(progressive == 1) }
            prior = progressive
        }
    }

    @Test("Vacation preserves scores, suppresses reminders, and excludes paused entries from goals")
    func pauseAndResume() throws {
        var habit = water()
        habit.options.vacations = [HabitVacation(start: day(1), end: day(5), calendar: calendar)]
        let logs = [0, 2, 4].map { Completion(habitID: habit.id, date: day($0), value: 8) }
        let evaluator = DefaultFrequencyEvaluator(calendar: calendar)
        let calculator = DefaultHabitScoreCalculator(calendar: calendar)
        let streak = DefaultStreakCalculator(calendar: calendar)
        for offset in 1...3 {
            #expect(!evaluator.isOutstanding(habit: habit, on: day(offset), completions: logs))
            #expect(!evaluator.isDue(habit: habit, on: day(offset), completions: logs))
            #expect(streak.current(for: habit, completions: logs, asOf: day(offset)) == 1)
            #expect(calculator.currentScore(for: habit, completions: logs, asOf: day(offset)) ==
                    calculator.currentScore(for: habit, completions: logs, asOf: day(0)))
        }
        habit.options.resume(on: day(4), calendar: calendar)
        #expect(habit.isOnVacation(on: day(3), calendar: calendar))
        #expect(evaluator.isDue(habit: habit, on: day(4), completions: logs))
        #expect(streak.current(for: habit, completions: logs, asOf: day(4)) == 2)
        #expect(streak.best(for: habit, completions: logs, asOf: day(4)) == 2)
        #expect(PersonalRecords(habit: habit, completions: logs, logicalToday: day(4), calendar: calendar).bestMonth?.days == 2)
        let week = try #require(WeeklyReview(habits: [habit], completions: logs, logicalToday: day(4),
                                             calendar: calendar, frequencyEvaluator: evaluator)?.habits.first)
        #expect(week.current.entries.filter { $0.status == .met }.count == 2)
        #expect(week.current.entries.filter { $0.status == .missed }.isEmpty)
        #expect(week.current.entries.contains { $0.status == .outsideTracking && $0.completions.count == 1 })
    }

    @Test("Vacation stays on local civil dates over DST and an immediate resume removes the pause")
    func vacationDates() throws {
        let paris = TestCalendar.paris
        let first = TestCalendar.instant(paris, 2026, 3, 28, 23)
        let last = TestCalendar.instant(paris, 2026, 3, 30)
        var options = HabitOptions(vacations: [HabitVacation(start: first, end: last, calendar: paris)])
        let decoded = try JSONDecoder().decode(HabitOptions.self, from: JSONEncoder().encode(options))
        let trip = try #require(decoded.vacations.first)
        for day in 27...31 {
            #expect(trip.contains(TestCalendar.instant(calendar, 2026, 3, day, 12), calendar: calendar) == (28...30).contains(day))
        }
        options.resume(on: first, calendar: paris)
        #expect(options.vacations.isEmpty)
        let invalid = Data(#"{"startDay":20260230,"endDay":20260305}"#.utf8)
        #expect((try? JSONDecoder().decode(HabitVacation.self, from: invalid)) == nil)
    }

    @Test("Paused logs never shift the every-three-days cycle")
    func interval() {
        var habit = water(.everyNDays(3))
        habit.options.vacations = [HabitVacation(start: day(1), end: day(2), calendar: calendar)]
        let logs = [0, 2, 3].map { Completion(habitID: habit.id, date: day($0), value: 8) }
        let evaluator = DefaultFrequencyEvaluator(calendar: calendar)
        #expect(!evaluator.isCounted(habit: habit, on: day(2), completions: logs, calendar: calendar))
        #expect(evaluator.isDue(habit: habit, on: day(3), completions: logs))
        #expect(DefaultStreakCalculator(calendar: calendar).best(for: habit, completions: logs, asOf: day(3)) == 2)
        let grid = HabitHistoryGrid(habit: habit, completions: logs, today: day(3), calendar: calendar)
        #expect(grid.days.first(where: { $0.isToday })?.state == .scored(1))
    }

    @Test("A full week off carries the streak without adding a week")
    func protectedQuota() {
        var habit = water(.daysPerWeek(2))
        habit.options.vacations = [HabitVacation(start: day(7), end: day(13), calendar: calendar)]
        let logs = [0, 1, 8, 9, 14, 15].map { Completion(habitID: habit.id, date: day($0), value: 8) }
        let streak = DefaultStreakCalculator(calendar: calendar)
        #expect(streak.current(for: habit, completions: logs, asOf: day(13)) == 1)
        #expect(streak.current(for: habit, completions: logs, asOf: day(15)) == 2)
        #expect(streak.best(for: habit, completions: logs, asOf: day(15)) == 2)
        #expect(DefaultFrequencyEvaluator(calendar: calendar).isDue(habit: habit, on: day(14), completions: logs))
    }

    @Test("Old backups omit extra columns and new ones preserve units, pauses and tracker order")
    func backup() throws {
        var habit = water()
        habit.options.setUnit("cups, \"large\"")
        habit.options.vacations = [HabitVacation(start: day(1), end: day(3), calendar: calendar)]
        let records = [0, 1].map { Completion(habitID: habit.id, date: day($0), value: 2, note: "sample") }
        let dto = HabitBackup(habit: habit, completions: records)
        let tracker = TimeSinceTracker(name: "Visit", startedAt: day(0), sortOrder: 5)
        let document = BackupDocument(exportedAt: day(2), appVersion: "1.0.15", habits: [dto], timeSinceTrackers: [tracker])
        let json = try JSONDecoder().decode(BackupDocument.self, from: JSONEncoder().encode(document))
        #expect(json.habits.first?.habitSnapshot.options == habit.options)
        let csv = CSVBackupCoder()
        let restored = try csv.decode(csv.encode(document))
        #expect(restored.habits.first?.habitSnapshot.options == habit.options)
        #expect(restored.habits.first?.completions.count == 2)
        #expect(restored.timeSinceTrackers.first?.sortOrder == 5)
        habit.options = HabitOptions()
        let old = BackupDocument(exportedAt: day(2), appVersion: "1.0", habits: [HabitBackup(habit: habit, completions: [])])
        let text = String(decoding: csv.encode(old), as: UTF8.self)
        #expect(!text.contains("habit_options") && !text.contains("tracker_order"))
        let legacy = try csv.decode(Data(text.utf8))
        #expect(legacy.habits.first?.habitSnapshot.options == HabitOptions())
        let legacyJSON = try JSONEncoder().encode(old)
        #expect(!String(decoding: legacyJSON, as: UTF8.self).contains("\"options\""))
        let restoredOld = try JSONDecoder().decode(BackupDocument.self, from: legacyJSON)
        #expect(restoredOld.habits.first?.habitSnapshot.options == HabitOptions())
    }
}
