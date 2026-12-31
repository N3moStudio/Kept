import SwiftUI
import SwiftData
import KeptCore

struct SettingsView: View {
    @State private var search = ""
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt != nil }) private var archived: [HabitRecord]
    @Query(filter: #Predicate<TimeSinceRecord> { $0.archivedAt != nil }) private var archivedTrackers: [TimeSinceRecord]
    @Query private var deleted: [RecentlyDeletedRecord]

    private var recoveryCount: Int { deleted.filter { $0.expiresAt > .now }.count }
    private var recoverySubtitle: LocalizedStringKey? {
        guard recoveryCount > 0 else { return nil }
        return recoveryCount == 1 ? "1 item" : "\(recoveryCount) items"
    }

    var body: some View {
        let query = StudioQuery(search)
        let names = HabitTheme.selectable.map { $0 == .kept ? "Kept" : $0.rawValue }.joined(separator: " ")
        let appearance = query.matches("Appearance theme text spacing interface size ultra extra compact small standard large largest font color colour dark light display system " + names)
        let calendar = query.matches("Your habits Day & week calendar start time first weekday")
        let vacation = query.matches("Your habits Vacation mode pause break resume dates schedule")
        let notifications = query.matches("Your habits Notifications alerts reminders")
        let archive = query.matches("Data Archived habits trackers time since restore")
        let trash = query.matches("Data Recently Deleted trash recover restore")
        let transfer = query.matches("Data Import & export backup restore files CSV JSON")
        let privacy = query.matches("Data Privacy & reset erase")
        let about = query.matches("Help About Kept support feedback credits version build")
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
                        if archive {
                            NavigationLink { ArchivedTrackersView() } label: {
                                SettingsRow(title: "Archived trackers", symbol: "clock.arrow.circlepath",
                                    subtitle: archivedTrackers.isEmpty ? nil : "\(archivedTrackers.count) saved")
                            }.accessibilityIdentifier("settings.archivedTrackers")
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
                if !(appearance || calendar || vacation || notifications || archive || trash || transfer || privacy || about || advanced) {
                    ContentUnavailableView.search(text: search)
                        .listRowBackground(Color.clear)
                        .accessibilityIdentifier("settings.noResults")
                }
            }
            .keptSettingsPage(largeTitle: true)
            .studioDirectory(title: "Settings", search: $search, largeTitle: true)
            .navigationDestination(for: ArchivedHabitsRoute.self) { $0.destination }
        }
        .keptSettingsAppearance()
    }
}

private struct ArchivedTrackersView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.habitTheme) private var theme
    @Query(filter: #Predicate<TimeSinceRecord> { $0.archivedAt != nil },
           sort: \TimeSinceRecord.archivedAt, order: .reverse) private var records: [TimeSinceRecord]
    @State private var failure: String?

    var body: some View {
        List {
            if !records.isEmpty {
                Section {
                    ForEach(records.map { $0.snapshot }) { tracker in
                        HStack {
                            Image(systemName: tracker.displayIcon).foregroundStyle(tracker.color.color(in: theme))
                                .frame(width: 28).accessibilityHidden(true)
                            VStack(alignment: .leading) {
                                Text(tracker.name).font(.headline)
                                Text("Resets: \(tracker.resets.count)").font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Unarchive") { restore(tracker.id) }
                                .buttonStyle(.bordered).accessibilityIdentifier("tracker.unarchive.\(tracker.id)")
                        }
                        .contextMenu {
                            Button("Unarchive", systemImage: "arrow.uturn.backward") { restore(tracker.id) }
                        }
                    }
                } footer: {
                    Text("Archived trackers keep their original start time and reset history. Time continues to count.")
                }
                .listRowBackground(Color.keptBackgroundSecondary)
            }
        }
        .overlay {
            if records.isEmpty { ContentUnavailableView("No archived trackers", systemImage: "archivebox") }
        }
        .keptSettingsPage()
        .navigationTitle("Archived trackers")
        .alert("Couldn’t unarchive tracker", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK") { failure = nil }
        } message: { Text(failure ?? "") }
    }

    private func restore(_ id: UUID) {
        do { try TimeSinceStore().setArchived(false, id: id, in: context) }
        catch { failure = error.localizedDescription }
    }
}
