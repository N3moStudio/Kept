import Testing
import Foundation
import SwiftData
@testable import Kept
import KeptCore

@Suite("KeptSchema + KeptMigrationPlan")
@MainActor
struct KeptSchemaTests {
    @Test("V1 version identifier is 1.0.0")
    func v1Version() {
        #expect(KeptSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
    }

    @Test("V2 version identifier is 2.0.0")
    func v2Version() {
        #expect(KeptSchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
    }

    @Test("V3 version identifier is 3.0.0")
    func v3Version() {
        #expect(KeptSchemaV3.versionIdentifier == Schema.Version(3, 0, 0))
    }

    @Test("V4 version identifier is 4.0.0")
    func v4Version() {
        #expect(KeptSchemaV4.versionIdentifier == Schema.Version(4, 0, 0))
    }

    @Test("Migration plan includes every shipped schema through V11")
    func migrationPlanShape() {
        #expect(KeptMigrationPlan.schemas.count == 11)
        #expect(KeptMigrationPlan.stages.count == 10)
    }

    @Test("Opening build 23 preserves running timers and history, then saves units and vacations")
    func v8ToV9Migration() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("migration-\(UUID()).store")
        defer { try? FileManager.default.removeItem(at: url) }
        let start = TestCalendar.day(0)
        let timer = HabitTimerSession(startedAt: start)
        let id = UUID()
        do {
            let schema = Schema(versionedSchema: KeptSchemaV8.self)
            let config = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let store = try ModelContainer(for: schema, configurations: config).usingExplicitTestSaves()
            let habit = KeptSchemaV8.HabitRecord(id: id, name: "Read", type: .timer(targetSeconds: 600), createdAt: start)
            habit.timerSession = timer
            store.mainContext.insert(habit)
            store.mainContext.insert(KeptSchemaV8.CompletionRecord(date: start, value: 300, note: "Chapter 1", habit: habit))
            try store.mainContext.save()
        }
        let options = HabitOptions(unit: "bottles", vacations: [
            HabitVacation(start: start, end: TestCalendar.day(3), calendar: TestCalendar.utc)
        ])
        let schema = Schema(versionedSchema: KeptSchemaV11.self)
        let config = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        do {
            let store = try ModelContainer(for: schema, migrationPlan: KeptMigrationPlan.self,
                                           configurations: config).usingExplicitTestSaves()
            let rows = try store.mainContext.fetch(FetchDescriptor<HabitRecord>())
            let habit = try #require(rows.first)
            #expect(habit.id == id)
            #expect(habit.timerSession == timer)
            #expect(habit.options == HabitOptions())
            #expect(habit.completions?.first?.note == "Chapter 1")
            store.mainContext.insert(HabitRecord(name: "Water", type: .counter(target: 8), options: options))
            try store.mainContext.save()
        }
        let reopened = try ModelContainer(for: schema, migrationPlan: KeptMigrationPlan.self, configurations: config)
        let saved = try reopened.mainContext.fetch(FetchDescriptor<HabitRecord>())
        #expect(saved.count == 2)
        #expect(saved.first(where: { $0.name == "Water" })?.snapshot.options == options)
        #expect(saved.first(where: { $0.id == id })?.timerSession == timer)
    }

    @Test("In-memory ModelContainer constructs from the current V9 schema")
    func containerBuildsFromPlan() throws {
        let schema = Schema(versionedSchema: KeptSchemaV11.self)
        let container = try ModelContainer(
            for: schema,
            migrationPlan: KeptMigrationPlan.self,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        ).usingExplicitTestSaves()
        let habit = HabitRecord(name: "Smoke")
        container.mainContext.insert(habit)
        try container.mainContext.save()
        let fetched = try container.mainContext.fetch(FetchDescriptor<HabitRecord>())
        #expect(fetched.count == 1)
    }

    @Test("Lightweight migration from V1 populates default color and icon")
    func v1ToV2Migration() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("migration-test-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }

        // Step 1: open a V1 store at the temp URL and insert a habit.
        do {
            let schema = Schema(versionedSchema: KeptSchemaV1.self)
            let config = ModelConfiguration(schema: schema, url: url)
            let container = try ModelContainer(
                for: schema,
                migrationPlan: nil,
                configurations: config
            ).usingExplicitTestSaves()
            let habit = KeptSchemaV1.HabitRecord(name: "Pre-migration habit")
            container.mainContext.insert(habit)
            try container.mainContext.save()
        }

        // Step 2: reopen as V2 + migration plan; lightweight migration runs.
        let schema = Schema(versionedSchema: KeptSchemaV2.self)
        let config = ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(
            for: schema,
            migrationPlan: KeptMigrationPlan.self,
            configurations: config
        ).usingExplicitTestSaves()
        let habits = try container.mainContext.fetch(FetchDescriptor<KeptSchemaV2.HabitRecord>())
        #expect(habits.count == 1)
        let habit = try #require(habits.first)
        #expect(habit.name == "Pre-migration habit")
        #expect(habit.color == .blue)
        #expect(habit.icon == HabitIcon.default)
    }

    @Test("Lightweight migration from V2 populates default reminder fields")
    func v2ToV3Migration() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("migration-test-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }

        // Step 1: seed a V2 store.
        do {
            let schema = Schema(versionedSchema: KeptSchemaV2.self)
            let config = ModelConfiguration(schema: schema, url: url)
            let container = try ModelContainer(
                for: schema,
                migrationPlan: nil,
                configurations: config
            ).usingExplicitTestSaves()
            let habit = KeptSchemaV2.HabitRecord(name: "V2 habit", color: .orange)
            container.mainContext.insert(habit)
            try container.mainContext.save()
        }

        // Step 2: reopen as V3; lightweight stage fills reminder defaults.
        let schema = Schema(versionedSchema: KeptSchemaV3.self)
        let config = ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(
            for: schema,
            migrationPlan: KeptMigrationPlan.self,
            configurations: config
        ).usingExplicitTestSaves()
        let habits = try container.mainContext.fetch(FetchDescriptor<KeptSchemaV3.HabitRecord>())
        #expect(habits.count == 1)
        let habit = try #require(habits.first)
        #expect(habit.name == "V2 habit")
        #expect(habit.color == .orange)
        #expect(habit.remindersEnabled == false)
        #expect(habit.reminderHour == 9)
        #expect(habit.reminderMinute == 0)
    }

    @Test("Lightweight migration from V3 populates default sortOrder")
    func v3ToV4Migration() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("migration-test-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }

        // Step 1: seed a V3 store.
        do {
            let schema = Schema(versionedSchema: KeptSchemaV3.self)
            let config = ModelConfiguration(schema: schema, url: url)
            let container = try ModelContainer(
                for: schema,
                migrationPlan: nil,
                configurations: config
            ).usingExplicitTestSaves()
            let habit = KeptSchemaV3.HabitRecord(name: "V3 habit", color: .green)
            container.mainContext.insert(habit)
            try container.mainContext.save()
        }

        // Step 2: reopen as V4; lightweight stage fills sortOrder default.
        let schema = Schema(versionedSchema: KeptSchemaV4.self)
        let config = ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(
            for: schema,
            migrationPlan: KeptMigrationPlan.self,
            configurations: config
        ).usingExplicitTestSaves()
        let habits = try container.mainContext.fetch(FetchDescriptor<KeptSchemaV4.HabitRecord>())
        #expect(habits.count == 1)
        let habit = try #require(habits.first)
        #expect(habit.name == "V3 habit")
        #expect(habit.color == .green)
        #expect(habit.sortOrder == 0)
    }
}
