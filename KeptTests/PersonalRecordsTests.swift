import Foundation
import Testing
import KeptCore

@Suite("Personal records")
struct PersonalRecordsTests {
    private let calendar = TestCalendar.utc(firstWeekday: 2)

    private func day(_ offset: Int) -> Date {
        calendar.startOfDay(for: TestCalendar.day(offset))
    }

    @Test("Only full goals count, including extra days, with several entries worth at most one day")
    func counterGoals() {
        let habit = Habit(
            name: "Water", frequency: .specificDays([.monday]), type: .counter(target: 8), createdAt: day(0)
        )
        let history = [
            Completion(habitID: habit.id, date: day(0), value: 3),
            Completion(habitID: habit.id, date: TestCalendar.day(0), value: 5),
            Completion(habitID: habit.id, date: day(1), value: 7),
            Completion(habitID: UUID(), date: day(1), value: 8),
            Completion(habitID: habit.id, date: day(2), value: 16),
            Completion(habitID: habit.id, date: day(3), value: 0, note: "Rest"),
            Completion(habitID: habit.id, date: day(4), value: 10)
        ]
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(3), calendar: calendar)
        #expect(records.strongestWeek?.firstDay == day(0))
        #expect(records.strongestWeek?.lastDay == day(3))
        #expect(records.strongestWeek?.days == 2)
        #expect(records.bestMonth?.days == 2)
    }

    @Test("Changing the week start changes the winner and ties prefer the latest week")
    func weekStart() {
        let habit = Habit(name: "Read", frequency: .daily, type: .binary, createdAt: day(0))
        let history = [7, 6].map { Completion(habitID: habit.id, date: day($0)) }
        let monday = PersonalRecords(habit: habit, completions: history, logicalToday: day(7), calendar: calendar)
        let sunday = PersonalRecords(
            habit: habit, completions: history, logicalToday: day(7), calendar: TestCalendar.utc(firstWeekday: 1)
        )
        #expect(monday.strongestWeek?.firstDay == day(7))
        #expect(monday.strongestWeek?.days == 1)
        #expect(sunday.strongestWeek?.firstDay == day(6))
        #expect(sunday.strongestWeek?.days == 2)
    }

    @Test("A quota streak measures weeks while the records inside each period measure days")
    func flexibleQuota() {
        let habit = Habit(name: "Run", frequency: .daysPerWeek(2), type: .binary, createdAt: day(0))
        let history = [0, 1, 7, 8, 14].map { Completion(habitID: habit.id, date: day($0)) }
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(14), calendar: calendar)
        #expect(records.longestStreak == 2)
        #expect(records.strongestWeek?.firstDay == day(7))
        #expect(records.strongestWeek?.lastDay == day(13))
        #expect(records.strongestWeek?.days == 2)
        #expect(records.bestMonth?.days == 5)
    }

    @Test("The archive day is inclusive and the latest tied month wins across a year boundary")
    func archivedTimer() {
        let december = TestCalendar.instant(calendar, 2025, 12, 31)
        let january = TestCalendar.instant(calendar, 2026, 1, 1)
        let habit = Habit(
            name: "Piano", frequency: .daily, type: .timer(targetSeconds: 600),
            createdAt: december, archivedAt: january
        )
        let history = [
            Completion(habitID: habit.id, date: december, value: 600),
            Completion(habitID: habit.id, date: january, value: 300),
            Completion(habitID: habit.id, date: TestCalendar.instant(calendar, 2026, 1, 1, 19), value: 300),
            Completion(habitID: habit.id, date: TestCalendar.instant(calendar, 2026, 1, 2), value: 600)
        ]
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(0), calendar: calendar)
        #expect(records.longestStreak == 2)
        #expect(records.bestMonth?.firstDay == january)
        #expect(records.bestMonth?.days == 1)
        #expect(records.strongestWeek?.lastDay == january)
        #expect(records.strongestWeek?.days == 2)
    }

    @Test("Avoid counts only scheduled slip-free days through today even with a future archive date")
    func scheduledAvoid() {
        let habit = Habit(
            name: "Avoid caffeine", frequency: .specificDays([.monday, .wednesday]), type: .negative,
            createdAt: day(0), archivedAt: day(21)
        )
        let history = [
            Completion(habitID: habit.id, date: day(-1)),
            Completion(habitID: habit.id, date: day(2), value: 0, note: "Decaf"),
            Completion(habitID: habit.id, date: day(7)),
            Completion(habitID: UUID(), date: day(9))
        ]
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(9), calendar: calendar)
        #expect(records.longestStreak == 2)
        #expect(records.strongestWeek?.days == 2)
        #expect(records.strongestWeek?.firstDay == day(0))
        #expect(records.bestMonth?.days == 3)
    }

    @Test("Avoid with a flexible quota credits every active day without a slip")
    func flexibleAvoid() {
        let habit = Habit(name: "Avoid caffeine", frequency: .daysPerWeek(3), type: .negative, createdAt: day(0))
        let history = [Completion(habitID: habit.id, date: day(0))]
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(6), calendar: calendar)
        #expect(records.strongestWeek?.days == 6)
        #expect(records.bestMonth?.days == 6)
    }

    @Test("A vacation skips both endpoints without breaking a streak", arguments: [HabitType.binary, .negative])
    func vacation(type: HabitType) {
        var habit = Habit(name: "Habit", frequency: .daily, type: type, createdAt: day(0))
        habit.options.vacations = [HabitVacation(start: day(1), end: day(2), calendar: calendar)]
        let history: [Completion] = type == .negative
            ? [] : (0...3).map { Completion(habitID: habit.id, date: day($0)) }
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(3), calendar: calendar)
        #expect(records.longestStreak == 2)
        #expect(records.strongestWeek?.days == 2)
        #expect(records.bestMonth?.days == 2)
    }

    @Test("No data, note-only records and future logs leave the record rows empty")
    func noRecords() {
        let habit = Habit(name: "Read", frequency: .daily, type: .binary, createdAt: day(0))
        let empty = PersonalRecords(habit: habit, completions: [], logicalToday: day(1), calendar: calendar)
        let history = [
            Completion(habitID: habit.id, date: day(0), value: 0, note: "Travelling"),
            Completion(habitID: habit.id, date: day(2))
        ]
        let records = PersonalRecords(habit: habit, completions: history, logicalToday: day(1), calendar: calendar)
        #expect(records == empty)
        #expect(records.longestStreak == 0)
        #expect(records.strongestWeek == nil)
        #expect(records.bestMonth == nil)
    }

    @Test("One day is counted on each side of a midnight daylight saving change")
    func midnightTransition() {
        let havana = TestCalendar.havana
        let habit = Habit(
            name: "Avoid caffeine", frequency: .daily, type: .negative,
            createdAt: TestCalendar.instant(havana, 2026, 3, 7)
        )
        let records = PersonalRecords(
            habit: habit, completions: [], logicalToday: TestCalendar.instant(havana, 2026, 3, 9), calendar: havana
        )
        #expect(records.bestMonth?.days == 3)
        #expect(records.strongestWeek?.days == 2)
        #expect(records.strongestWeek?.lastDay == TestCalendar.instant(havana, 2026, 3, 8, 1))
    }
}
