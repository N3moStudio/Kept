import Foundation
import SwiftData
import Testing
import KeptCore
@testable import Kept

@Suite("Quick check-in Undo")
@MainActor
struct CheckInUndoTests {
    private let calendar = TestCalendar.utc
    private let date = TestCalendar.day(0)

    private func makeStore() throws -> ModelContainer {
        let schema = Schema(versionedSchema: KeptSchemaV10.self)
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: KeptMigrationPlan.self,
                                  configurations: config).usingExplicitTestSaves()
    }

    @Test("Undo deletes only the newly inserted entry", arguments: [HabitType.binary, .negative, .counter(target: 8), .timer(targetSeconds: 600)])
    func undoInsertion(type: HabitType) throws {
        let store = try makeStore()
        let context = store.mainContext
        let habit = HabitRecord(name: "Test", type: type)
        context.insert(habit)
        let previous = CompletionRecord(date: TestCalendar.day(-1), value: 1, note: "Keep", habit: habit)
        context.insert(previous)
        try context.save()
        let before = CheckInUndo.Snapshot(habit, on: date, calendar: calendar)
        let logger = CompletionLogger(calendar: calendar)
        switch type {
        case .binary, .negative:
            _ = try logger.saveChanges(for: habit, on: date, in: context) {
                CompletionToggler(calendar: calendar).toggleToday(for: habit, on: date, in: context)
            }
        case .counter, .timer:
            let step: CompletionLogger.Step = type == .counter(target: 8) ? .increment : .addFiveMinutes
            _ = try logger.logStep(step, for: habit, on: date, in: context)
        }
        let action = try #require(CheckInUndo(before: before, record: habit, calendar: calendar))
        let restored = try action.restore(habit, today: date, calendar: calendar, in: context)
        #expect(restored)
        let saved = try context.fetch(FetchDescriptor<CompletionRecord>())
        #expect(saved.map(\.id) == [previous.id])
        #expect(saved.first?.note == "Keep")
    }

    @Test("Zeroing a counter can delete the entry or leave a note", arguments: [false, true])
    func undoDecrement(hasNote: Bool) throws {
        let store = try makeStore()
        let context = store.mainContext
        let habit = HabitRecord(name: "Water", type: .counter(target: 8))
        context.insert(habit)
        let id = UUID()
        let note = hasNote ? "After lunch" : nil
        let timestamp = date.addingTimeInterval(-120)
        context.insert(CompletionRecord(id: id, date: timestamp, value: 1, note: note, habit: habit))
        try context.save()
        let before = CheckInUndo.Snapshot(habit, on: date, calendar: calendar)
        _ = try CompletionLogger(calendar: calendar).logStep(.decrement, for: habit, on: date, in: context)
        let action = try #require(CheckInUndo(before: before, record: habit, calendar: calendar))
        let restored = try action.restore(habit, today: date, calendar: calendar, in: context)
        #expect(restored)
        let saved = try context.fetch(FetchDescriptor<CompletionRecord>())
        #expect(saved.count == 1)
        #expect(saved.first?.id == id)
        #expect(saved.first?.value == 1)
        #expect(saved.first?.date == timestamp)
        #expect(saved.first?.note == note)
    }

    @Test("An intervening edit or day change makes a pending undo stale")
    func stale() throws {
        let store = try makeStore()
        let context = store.mainContext
        let habit = HabitRecord(name: "Water", type: .counter(target: 8))
        context.insert(habit)
        try context.save()
        let logger = CompletionLogger(calendar: calendar)
        let before = CheckInUndo.Snapshot(habit, on: date, calendar: calendar)
        _ = try logger.logStep(.increment, for: habit, on: date, in: context)
        let action = try #require(CheckInUndo(before: before, record: habit, calendar: calendar))
        let wrongDay = try action.restore(habit, today: TestCalendar.day(1), calendar: calendar, in: context)
        #expect(!wrongDay)
        let entry = try #require(habit.completions?.first)
        entry.note = "Newer edit"
        try context.save()
        let overwritten = try action.restore(habit, today: date, calendar: calendar, in: context)
        #expect(!overwritten)
        #expect(entry.note == "Newer edit")
        #expect(entry.value == 1)
    }
}
