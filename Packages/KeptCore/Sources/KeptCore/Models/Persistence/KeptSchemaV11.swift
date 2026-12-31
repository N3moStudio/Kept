import Foundation
import SwiftData

/// An optional archive date preserves existing trackers and their reset relationships.
public enum KeptSchemaV11: VersionedSchema {
    public static let versionIdentifier = Schema.Version(11, 0, 0)
    public static var models: [any PersistentModel.Type] {
        [KeptSchemaV9.HabitRecord.self, KeptSchemaV9.CompletionRecord.self,
         TimeSinceRecord.self, TimeSinceResetRecord.self, KeptSchemaV6.RecentlyDeletedRecord.self]
    }
}

public extension KeptSchemaV11 {
    @Model
    public final class TimeSinceRecord {
        public var id: UUID = UUID()
        public var name: String = ""
        public var startedAt: Date = Date()
        public var archivedAt: Date?
        public var icon: String?
        public var sortOrder: Int? = nil
        private var colorRaw: String = "green"
        @Relationship(deleteRule: .cascade, inverse: \TimeSinceResetRecord.tracker)
        public var resets: [TimeSinceResetRecord]? = []
        public init(id: UUID = UUID(), name: String = "", startedAt: Date = .now, color: HabitColor = .green) {
            self.id = id
            self.name = name
            self.startedAt = startedAt
            self.colorRaw = color.rawValue
        }
        public var color: HabitColor {
            get { HabitColor(rawValue: colorRaw) ?? .green }
            set { colorRaw = newValue.rawValue }
        }
        public var snapshot: TimeSinceTracker {
            TimeSinceTracker(id: id, name: name, startedAt: startedAt, color: color,
                resets: (resets ?? []).map { TimeSinceReset(id: $0.id, date: $0.date) }, sortOrder: sortOrder, icon: icon, archivedAt: archivedAt)
        }
    }
    @Model
    public final class TimeSinceResetRecord {
        public var id: UUID = UUID()
        public var date: Date = Date()
        public var tracker: TimeSinceRecord?
        public init(id: UUID = UUID(), date: Date = .now, tracker: TimeSinceRecord? = nil) {
            self.id = id
            self.date = date
            self.tracker = tracker
        }
    }
}
public typealias TimeSinceRecord = KeptSchemaV11.TimeSinceRecord
public typealias TimeSinceResetRecord = KeptSchemaV11.TimeSinceResetRecord
