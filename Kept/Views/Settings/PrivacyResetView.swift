import SwiftUI
import KeptCore

struct PrivacyResetView: View {
    @Environment(\.eraseAllKeptData) private var erase
    @State private var confirming = false
    @State private var error: String?

    var body: some View {
        Form {
            Section {
                SettingsRow(title: "Saved on this device", symbol: "iphone")
                Text("Kept doesn't need an account. Your habits and trackers stay on this device.")
                    .foregroundStyle(Color.keptForegroundSecondary)
            }.listRowBackground(Color.keptBackgroundSecondary)
            Section {
                Text("Updates keep your data. Importing a backup merges it with what's already saved.")
                Text("To start fresh, erase the saved data here before importing a different backup.")
                    .foregroundStyle(Color.keptForegroundSecondary)
            } header: { StudioHeading("Updates & restores") }
            .listRowBackground(Color.keptBackgroundSecondary)
            Section {
                Button("Erase all data", systemImage: "trash", role: .destructive) { confirming = true }
                    .frame(minHeight: 44).accessibilityIdentifier("settings.erase")
                    .alert("Erase all Kept data?", isPresented: $confirming) {
                        Button("Erase all data", role: .destructive) {
                            do { try erase() } catch { self.error = error.localizedDescription }
                        }.accessibilityIdentifier("settings.eraseConfirm")
                        Button("Cancel", role: .cancel) {}
                    } message: { Text("This also empties Recently Deleted. It cannot be undone. Export a backup first if you want to keep anything.") }
            } header: { StudioHeading("Start fresh") }
            footer: {
                Text("Permanently removes habits, history, trackers, Recently Deleted and app settings. Backups saved in Files and iOS permissions stay unchanged.")
            }
            .listRowBackground(Color.keptBackgroundSecondary)
        }
        .keptSettingsPage()
        .navigationTitle("Privacy & reset")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Reset not complete", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? "") }
    }
}
