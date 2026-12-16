import Foundation
import SwiftData
import KeptCore

/// One quick action. Never retain a SwiftData object after it may have been deleted.
@MainActor
struct CheckInUndo {
    struct Entry: Equatable {
        let id: UUID
        let date: Date
        let value: Double
        let note: String?
    }

    struct Snapshot {
        let habitID: UUID
        let type: HabitType
        let instant: Date
        fileprivate let entries: [Entry]

        @MainActor
        init(_ habit: HabitRecord, on date: Date, calendar: Calendar) {
            habitID = habit.id
            type = habit.type
            instant = date
            entries = (habit.completions ?? []).filter {
                !$0.isDeleted && calendar.isDate($0.date, inSameDayAs: date)
            }.map {
                Entry(id: $0.id, date: $0.date, value: $0.value, note: $0.note)
            }.sorted { $0.id.uuidString < $1.id.uuidString }
        }
    }

    let id = UUID()
    let name: String
    let before: Snapshot
    private let after: Snapshot

    init?(before: Snapshot, record: HabitRecord, calendar: Calendar) {
        let after = Snapshot(record, on: before.instant, calendar: calendar)
        guard before.habitID == after.habitID, before.type == after.type,
              before.entries != after.entries else { return nil }
        name = record.name
        self.before = before
        self.after = after
    }

    /// Recheck the persisted result in case a shortcut, import or editor changed this day.
    func restore(_ record: HabitRecord, today: Date, calendar: Calendar, in context: ModelContext) throws -> Bool {
        guard !record.isDeleted, record.archivedAt == nil,
              record.id == before.habitID, record.type == before.type,
              calendar.isDate(today, inSameDayAs: before.instant),
              Snapshot(record, on: today, calendar: calendar).entries == after.entries else { return false }
        let entries = (record.completions ?? []).filter { !$0.isDeleted }
        // An entry moved to another date must never be recreated under the same ID.
        let removed = before.entries.filter { old in !after.entries.contains { $0.id == old.id } }
        guard !removed.contains(where: { old in entries.contains { $0.id == old.id } }) else { return false }
        try CompletionLogger(calendar: calendar).saveChanges(for: record, on: before.instant, in: context) {
            for current in after.entries {
                guard let live = entries.first(where: { $0.id == current.id }) else { continue }
                if let old = before.entries.first(where: { $0.id == current.id }) {
                    guard current != old else { continue }
                    live.date = old.date
                    live.value = old.value
                    live.note = old.note
                } else {
                    context.delete(live)
                }
            }
            for old in removed {
                context.insert(CompletionRecord(id: old.id, date: old.date, value: old.value, note: old.note, habit: record))
            }
        }
        return true
    }
}
