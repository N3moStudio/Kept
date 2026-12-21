import SwiftUI
import SwiftData
import KeptCore

struct SettingsView: View {
    @State private var search = ""
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt != nil }) private var archived: [HabitRecord]
    @Query private var deleted: [RecentlyDeletedRecord]

    private var recoveryCount: Int { deleted.filter { $0.expiresAt > .now }.count }
    private var recoverySubtitle: LocalizedStringKey? {
        guard recoveryCount > 0 else { return nil }
        return recoveryCount == 1 ? "1 item" : "\(recoveryCount) items"
    }

    var body: some View {
        let query = StudioQuery(search)
        let appearance = query.matches("Appearance theme text spacing interface size ultra extra compact small standard large largest font color dark light display")
        let calendar = query.matches("Your habits Day & week calendar start")
        let vacation = query.matches("Your habits Vacation mode pause break")
        let notifications = query.matches("Your habits Notifications alerts reminders")
        let archive = query.matches("Data Archived habits restore")
        let trash = query.matches("Data Recently Deleted trash recover")
        let transfer = query.matches("Data Import & export backup")
        let privacy = query.matches("Data Privacy & reset erase")
        let about = query.matches("Help About Kept support version")
        let advanced = query.matches("Help Advanced developer demo")
        return NavigationStack {
            Form {
                if appearance {
                    Section {
                        NavigationLink { AppearanceView() } label: {
                            SettingsIdentityLabel()
                        }.accessibilityIdentifier(AccessibilityID.Settings.appearanceRow)
                    }.listRowBackground(Color.keptBackgroundSecondary)
                }
                if calendar || vacation || notifications {
                    Section {
                        if calendar {
                            NavigationLink { HabitCalendarSettingsView() } label: {
                                SettingsRow(title: "Day & week", symbol: "calendar")
                            }.accessibilityIdentifier("settings.calendar")
                        }
                        if vacation {
                            NavigationLink { VacationPlanView() } label: { VacationPlanLabel() }
                                .accessibilityIdentifier("settings.vacation")
                        }
                        if notifications {
                            NavigationLink { NotificationSettingsView() } label: {
                                SettingsRow(title: "Notifications", symbol: "bell")
                            }.accessibilityIdentifier("settings.notifications")
                        }
                    } header: { StudioHeading("Your habits") }
                    .listRowBackground(Color.keptBackgroundSecondary)
                }
                if archive || trash || transfer || privacy {
                    Section {
                        if archive {
                            NavigationLink(value: ArchivedHabitsRoute.list) {
                                SettingsRow(title: "Archived habits", symbol: "archivebox", subtitle: archived.isEmpty ? nil : "\(archived.count) saved")
                            }.accessibilityIdentifier(AccessibilityID.Settings.archivedRow)
                        }
                        if trash {
                            NavigationLink { RecentlyDeletedView() } label: {
                                SettingsRow(title: "Recently Deleted", symbol: "trash", subtitle: recoverySubtitle)
                            }.accessibilityIdentifier("settings.recentlyDeleted")
                        }
                        if transfer {
                            NavigationLink { ImportExportSettingsView() } label: {
                                SettingsRow(title: "Import & export", symbol: "externaldrive")
                            }.accessibilityIdentifier("settings.importExport")
                        }
                        if privacy {
                            NavigationLink { PrivacyResetView() } label: {
                                SettingsRow(title: "Privacy & reset", symbol: "hand.raised")
                            }.accessibilityIdentifier("settings.privacy")
                        }
                    } header: { StudioHeading("Data & privacy") }
                    footer: {
                        if query.isEmpty { Text("Saved on this device. You're in control of what stays.") }
                    }
                    .listRowBackground(Color.keptBackgroundSecondary)
                }
                if about || advanced {
                    Section {
                        if about {
                            NavigationLink {
                                Form { SupportSection() }.keptSettingsPage()
                                    .navigationTitle("About Kept").navigationBarTitleDisplayMode(.inline)
                            } label: { SettingsRow(title: "About Kept", symbol: "info.circle") }
                            .accessibilityIdentifier("settings.about")
                        }
                        if advanced {
                            NavigationLink { AdvancedSettingsView() } label: {
                                SettingsRow(title: "Advanced", symbol: "wrench.and.screwdriver")
                            }.accessibilityIdentifier("settings.advanced")
                        }
                    } header: { StudioHeading("Help & about") }
                    .listRowBackground(Color.keptBackgroundSecondary)
                }
                if query.isEmpty {
                    Section {} footer: {
                        Text(KeptCopy.welcome).multilineTextAlignment(.center)
                            .font(.footnote).foregroundStyle(Color.keptForegroundTertiary)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                } else if !(appearance || calendar || vacation || notifications || archive || trash || transfer || privacy || about || advanced) {
                    ContentUnavailableView.search(text: search).listRowBackground(Color.clear)
                }
            }
            .keptSettingsPage(largeTitle: true)
            .studioDirectory(title: "Settings", search: $search, largeTitle: true)
            .navigationDestination(for: ArchivedHabitsRoute.self) { $0.destination }
        }
        .keptSettingsAppearance()
    }
}
