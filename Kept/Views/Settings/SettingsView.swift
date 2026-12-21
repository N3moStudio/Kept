import SwiftUI
import SwiftData
import KeptCore

struct SettingsView: View {
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt != nil }) private var archived: [HabitRecord]
    @Query private var deleted: [RecentlyDeletedRecord]

    private var recoveryCount: Int { deleted.filter { $0.expiresAt > .now }.count }
    private var recoverySubtitle: LocalizedStringKey? {
        guard recoveryCount > 0 else { return nil }
        return recoveryCount == 1 ? "1 item" : "\(recoveryCount) items"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink { AppearanceView() } label: {
                        SettingsIdentityLabel()
                    }.accessibilityIdentifier(AccessibilityID.Settings.appearanceRow)
                }.listRowBackground(Color.keptBackgroundSecondary)
                Section("Your habits") {
                    NavigationLink { HabitCalendarSettingsView() } label: {
                        SettingsRow(title: "Day & week", symbol: "calendar")
                    }.accessibilityIdentifier("settings.calendar")
                    NavigationLink {
                        if DesignStudy.splitDates { VacationPlanView() }
                        else { VacationModeView() }
                    } label: {
                        if DesignStudy.splitDates { VacationPlanLabel() }
                        else { BreakStudyLabel() }
                    }.accessibilityIdentifier("settings.vacation")
                    NavigationLink { NotificationSettingsView() } label: {
                        SettingsRow(title: "Notifications", symbol: "bell")
                    }.accessibilityIdentifier("settings.notifications")
                }.listRowBackground(Color.keptBackgroundSecondary)
                Section {
                    NavigationLink(value: ArchivedHabitsRoute.list) {
                        SettingsRow(title: "Archived habits", symbol: "archivebox", subtitle: archived.isEmpty ? nil : "\(archived.count) saved")
                    }.accessibilityIdentifier(AccessibilityID.Settings.archivedRow)
                    NavigationLink { RecentlyDeletedView() } label: {
                        SettingsRow(title: "Recently Deleted", symbol: "trash", subtitle: recoverySubtitle)
                    }.accessibilityIdentifier("settings.recentlyDeleted")
                    NavigationLink { ImportExportSettingsView() } label: {
                        SettingsRow(title: "Import & export", symbol: "externaldrive")
                    }.accessibilityIdentifier("settings.importExport")
                    NavigationLink { PrivacyResetView() } label: {
                        SettingsRow(title: "Privacy & reset", symbol: "hand.raised")
                    }.accessibilityIdentifier("settings.privacy")
                } header: { Text("Your data") }
                footer: { Text("Saved on this device. You're in control of what stays.") }
                .listRowBackground(Color.keptBackgroundSecondary)
                Section("About") {
                    NavigationLink {
                        Form { SupportSection() }
                            .keptSettingsPage()
                            .navigationTitle("About Kept").navigationBarTitleDisplayMode(.inline)
                    } label: { SettingsRow(title: "About Kept", symbol: "info.circle") }
                    .accessibilityIdentifier("settings.about")
                    NavigationLink { AdvancedSettingsView() } label: {
                        SettingsRow(title: "Advanced", symbol: "wrench.and.screwdriver")
                    }.accessibilityIdentifier("settings.advanced")
                }.listRowBackground(Color.keptBackgroundSecondary)
                Section {} footer: {
                    Text(KeptCopy.welcome).multilineTextAlignment(.center)
                        .font(.footnote).foregroundStyle(Color.keptForegroundTertiary)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
            }
            .keptSettingsPage()
            .contentMargins(.top, 12, for: .scrollContent)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: ArchivedHabitsRoute.self) { $0.destination }
        }
        .keptSettingsAppearance()
    }
}
