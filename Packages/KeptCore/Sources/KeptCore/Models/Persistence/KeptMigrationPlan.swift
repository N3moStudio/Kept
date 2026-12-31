import Foundation
import SwiftData

/// Migration plan for Kept's persistent schema. Schemas are listed
/// oldest-to-newest; `stages` bridges each consecutive pair.
public enum KeptMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [KeptSchemaV1.self, KeptSchemaV2.self, KeptSchemaV3.self, KeptSchemaV4.self, KeptSchemaV5.self, KeptSchemaV6.self, KeptSchemaV7.self, KeptSchemaV8.self, KeptSchemaV9.self, KeptSchemaV10.self, KeptSchemaV11.self]
    }

    public static var stages: [MigrationStage] {
        [
            .lightweight(
                fromVersion: KeptSchemaV1.self,
                toVersion: KeptSchemaV2.self
            ),
            .lightweight(
                fromVersion: KeptSchemaV2.self,
                toVersion: KeptSchemaV3.self
            ),
            .lightweight(
                fromVersion: KeptSchemaV3.self,
                toVersion: KeptSchemaV4.self
            ),
            .lightweight(fromVersion: KeptSchemaV4.self, toVersion: KeptSchemaV5.self),
            .lightweight(fromVersion: KeptSchemaV5.self, toVersion: KeptSchemaV6.self),
            .lightweight(fromVersion: KeptSchemaV6.self, toVersion: KeptSchemaV7.self),
            .lightweight(fromVersion: KeptSchemaV7.self, toVersion: KeptSchemaV8.self),
            .lightweight(fromVersion: KeptSchemaV8.self, toVersion: KeptSchemaV9.self),
            .lightweight(fromVersion: KeptSchemaV9.self, toVersion: KeptSchemaV10.self),
            .lightweight(fromVersion: KeptSchemaV10.self, toVersion: KeptSchemaV11.self)
        ]
    }
}
