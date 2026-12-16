import SwiftUI
import SwiftData
import KeptCore

struct VacationModeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt == nil }, sort: \HabitRecord.sortOrder)
    private var habits: [HabitRecord]
    @State private var selected: Set<UUID> = []
    @State private var through: Date?
    @State private var saveFailed = false

    private var start: Date { calendar.startOfDay(for: today) }
    private var lastDay: Date { max(start, through ?? start) }

    private func trip(_ record: HabitRecord) -> HabitVacation? {
        record.options.vacations.first { $0.contains(today, calendar: calendar) }
    }

    var body: some View {
        let paused = habits.filter { trip($0) != nil }
        let active = habits.filter { trip($0) == nil }
        let choices = active.filter { selected.contains($0.id) }
        Form {
            if habits.isEmpty {
                ContentUnavailableView("No active habits", systemImage: "calendar")
            }
            if !paused.isEmpty {
                Section("On vacation") {
                    ForEach(paused, id: \.id) { record in
                        LabeledContent {
                            Button("Resume") {
                                change([record]) { $0.resume(on: today, calendar: calendar) }
                            }
                            .buttonStyle(.borderless)
                            .accessibilityHint(Text(record.name))
                            .accessibilityIdentifier("vacation.resume.\(record.id)")
                        } label: {
                            VStack(alignment: .leading) {
                                Text(record.name)
                                if let end = trip(record)?.endDate(calendar: calendar) {
                                    Text("Through \(end.formatted(date: .abbreviated, time: .omitted))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }.listRowBackground(Color.keptBackgroundSecondary)
            }
            if !active.isEmpty {
                Section {
                    ForEach(active, id: \.id) { record in
                        Toggle(isOn: Binding(
                            get: { selected.contains(record.id) },
                            set: { enabled in
                                if enabled { selected.insert(record.id) }
                                else { selected.remove(record.id) }
                            }
                        )) {
                            Label(record.name, systemImage: record.icon)
                        }
                        .accessibilityIdentifier("vacation.select.\(record.id)")
                    }
                } header: {
                    Text("Choose habits")
                } footer: {
                    Text("Starting today, paused days won’t break or extend your streak. Reminders pause too. Your entries stay in history.")
                }.listRowBackground(Color.keptBackgroundSecondary)
                Section {
                    DatePicker("Last day off", selection: Binding(get: { lastDay }, set: { through = $0 }),
                               in: start..., displayedComponents: .date)
                        .accessibilityIdentifier("vacation.through")
                    Button("Pause selected habits") {
                        let vacation = HabitVacation(start: today, end: lastDay, calendar: calendar)
                        if change(choices, update: { $0.vacations.append(vacation) }) {
                            selected.removeAll()
                        }
                    }
                    .disabled(choices.isEmpty)
                    .accessibilityIdentifier("vacation.pause")
                } footer: {
                    Text("Tracking resumes the next day. You can also resume early.")
                }.listRowBackground(Color.keptBackgroundSecondary)
            }
        }
        .keptSettingsPage()
        .keptSettingsAppearance()
        .navigationTitle("Vacation mode")
        .alert("Your change wasn’t saved. Try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    @discardableResult
    private func change(_ records: [HabitRecord], update: (inout HabitOptions) -> Void) -> Bool {
        do {
            if context.hasChanges { try context.save() }
            do {
                for record in records {
                    var options = record.options
                    update(&options)
                    record.options = options
                }
                try context.save()
            } catch {
                context.rollback()
                throw error
            }
            WidgetReloader.reloadAll(using: context)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}
