import SwiftUI
import KeptCore

struct SettingsRow: View {
    @Environment(\.studioSize) private var scale
    let title: LocalizedStringKey
    let symbol: String
    var subtitle: LocalizedStringKey? = nil
    var body: some View {
        HStack(spacing: 14) {
            StudioIcon(symbol: symbol, color: Color.keptAccent)
            VStack(alignment: .leading, spacing: 4 + scale.extraTextSpacing) {
                Text(title).foregroundStyle(Color.keptForeground)
                if let subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
        }.studioIconRow()
            .accessibilityElement(children: .combine)
    }
}

struct ImportExportSettingsView: View {
    var body: some View {
        BackupSettingsContainer { sections in
            Form { sections }
                .keptSettingsPage()
                .navigationTitle("Import & export")
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct HabitCalendarSettingsView: View {
    var body: some View {
        Form { DayStartSection(); WeekStartSection() }
            .keptSettingsPage()
            .navigationTitle("Day & week")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct NotificationSettingsView: View {
    var body: some View {
        Form { NotificationsSection() }
            .keptSettingsPage()
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct AdvancedSettingsView: View {
    var body: some View {
        Form { DevModeSection() }
            .keptSettingsPage()
            .navigationTitle("Advanced")
            .navigationBarTitleDisplayMode(.inline)
    }
}
