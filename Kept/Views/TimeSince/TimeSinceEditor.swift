import SwiftUI
import SwiftData
import KeptCore

struct TimeSinceEditor: View {
    let tracker: TimeSinceTracker?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.habitTheme) private var theme
    @Query private var trackers: [TimeSinceRecord]
    @State private var initialized = false
    @State private var pickedIcon: String?
    @State private var fallback = "hourglass"
    @State private var usedIcons = Set<String>()

    private var icon: String {
        pickedIcon ?? HabitIcon.suggestion(for: name, excluding: usedIcons) ?? fallback
    }
    @State private var name = ""
    @State private var start: Date = .now
    @State private var color: HabitColor = .green
    @State private var error: String?
    @FocusState private var nameFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What are you stepping away from?", text: $name, axis: .vertical)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .onSubmit(save)
                        .accessibilityIdentifier("timeSince.name")
                } footer: {
                    if tracker == nil {
                        Text("Choose a different start date to track a past or future event.")
                    }
                }
                .listRowBackground(Color.keptBackgroundSecondary)
                Section {
                    DisclosureGroup {
                        HabitIconPicker(selection: Binding(get: { icon }, set: { pickedIcon = $0 }), tint: color, symbols: TimeSinceTracker.symbols)
                    } label: {
                        Label {
                            Text("Icon")
                        } icon: {
                            StudioIcon(symbol: icon, color: color.color(in: theme))
                                .accessibilityIdentifier("tracker.iconPreview")
                        }
                    }
                    .accessibilityIdentifier("timeSince.icon")
                    DisclosureGroup("Start date & color") {
                        DatePicker("Start", selection: $start, in: ...latestStart, displayedComponents: [.date, .hourAndMinute])
                            .accessibilityIdentifier("timeSince.start")
                        HabitColorPicker(selection: $color)
                    }
                } footer: {
                    if tracker?.orderedResets.first != nil {
                        Text("The start must be before your first logged reset.")
                    }
                }
                .listRowBackground(Color.keptBackgroundSecondary)
            }
            .keptSettingsPage()
            .navigationTitle(tracker == nil ? "New tracker" : "Edit tracker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tracker == nil ? (start > .now ? "Schedule" : "Start") : "Save", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("timeSince.save")
                }
            }
            .onAppear {
                guard !initialized else { return }
                initialized = true
                let used = Set(trackers.map { $0.snapshot.displayIcon })
                usedIcons = used
                pickedIcon = tracker?.displayIcon
                fallback = TimeSinceTracker.suggestedIcon(excluding: used)
                name = tracker?.name ?? ""
                start = tracker?.startedAt ?? .now
                let colors = Dictionary(grouping: trackers, by: { $0.color }).mapValues { $0.count }
                let fewest = HabitColor.allCases.map { colors[$0, default: 0] }.min() ?? 0
                color = tracker?.color ?? HabitColor.allCases.filter { colors[$0, default: 0] == fewest }.randomElement() ?? .purple
                nameFocused = tracker == nil
            }
            .alert("Couldn't save tracker", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("Close", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private var latestStart: Date { tracker?.orderedResets.first?.date ?? .distantFuture }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        var value = tracker ?? TimeSinceTracker(name: name)
        value.name = name
        value.startedAt = start
        value.color = color
        value.icon = icon
        do {
            try TimeSinceStore().save(value, in: context)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
