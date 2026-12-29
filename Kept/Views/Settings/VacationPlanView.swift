import SwiftUI
import SwiftData
import KeptCore

// The user picks the first day back. Persist the inclusive last day off.
private struct BreakDates: Equatable {
    var start: Date
    var back: Date
    func vacation(_ calendar: Calendar) -> HabitVacation {
        let end = calendar.date(byAdding: .day, value: -1, to: back) ?? start
        return HabitVacation(start: start, end: end, calendar: calendar)
    }
}

private struct PlannedBreak: Identifiable {
    let habit: HabitRecord
    let original: HabitVacation
    let dates: BreakDates
    var id: UUID { habit.id }

    // The planner allows one current or upcoming break per habit. Keep all history.
    static func next(for habit: HabitRecord, today: Date, calendar: Calendar) -> Self? {
        habit.options.vacations.compactMap { item -> PlannedBreak? in
            guard let start = item.startDate(calendar: calendar),
                  let end = item.endDate(calendar: calendar),
                  let back = calendar.date(byAdding: .day, value: 1, to: end), back > today else { return nil }
            return PlannedBreak(habit: habit, original: item, dates: BreakDates(start: start, back: back))
        }.min { $0.dates.start < $1.dates.start }
    }
}

struct VacationPlanLabel: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt == nil }) private var habits: [HabitRecord]

    private var detail: LocalizedStringKey {
        let plans = habits.compactMap { PlannedBreak.next(for: $0, today: today, calendar: calendar) }
        let now = plans.filter { $0.dates.start <= today }
        if let day = now.map({ $0.dates.back }).min() {
            let date = day.formatted(.dateTime.month(.abbreviated).day())
            if now.count < plans.count { return "\(now.count) paused · \(plans.count - now.count) scheduled" }
            if now.allSatisfy({ $0.dates.back == day }) { return "\(now.count) paused · Back \(date)" }
            return "\(now.count) paused · Next return \(date)"
        }
        if let day = plans.map({ $0.dates.start }).min() {
            let date = day.formatted(.dateTime.month(.abbreviated).day())
            return "\(plans.count) scheduled · Starts \(date)"
        }
        return "Off · All habits active"
    }
    var body: some View {
        SettingsRow(title: "Vacation mode", symbol: "beach.umbrella", subtitle: detail)
    }
}

private struct EditBreak: Identifiable {
    let habit: HabitRecord
    let dates: BreakDates
    let existing: PlannedBreak?
    var id: UUID { habit.id }
}

struct VacationPlanView: View {
    @Environment(\.studioSize) private var scale
    private var gap: CGFloat { scale.metric(regular: 17, compact: 16, accessibility: typeSize.isAccessibilitySize) }
    @Environment(\.modelContext) private var context
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Environment(\.habitTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt == nil }, sort: \HabitRecord.sortOrder)
    private var habits: [HabitRecord]

    @State private var selected: Set<UUID> = []
    @State private var individual = false
    @State private var shared: BreakDates?
    @State private var overrides: [UUID: BreakDates] = [:]
    @State private var planning = false
    @State private var choosingDates = false
    @State private var editing: EditBreak?
    @State private var saveFailed = false

    private var tint: Color { Color.keptAccent }
    private var muted: Color { Color.keptForegroundSecondary }
    private var card: Color { Color.keptBackgroundSecondary }
    private var plans: [PlannedBreak] {
        habits.compactMap { PlannedBreak.next(for: $0, today: today, calendar: calendar) }
    }
    private var paused: [PlannedBreak] {
        plans.filter { $0.dates.start <= today }.sorted { $0.dates.back < $1.dates.back }
    }
    private var scheduled: [PlannedBreak] {
        plans.filter { $0.dates.start > today }.sorted { $0.dates.start < $1.dates.start }
    }
    private var available: [HabitRecord] {
        let busy = Set(plans.map(\.id))
        return habits.filter { !busy.contains($0.id) }
    }
    private var chosen: [HabitRecord] { available.filter { selected.contains($0.id) } }
    private var common: BreakDates {
        shared ?? BreakDates(start: today, back: calendar.date(byAdding: .day, value: 3, to: today) ?? today)
    }
    private func dates(for habit: HabitRecord) -> BreakDates {
        individual ? overrides[habit.id] ?? common : common
    }
    private func dayName(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }
    private func short(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: gap) {
                if habits.isEmpty {
                    ContentUnavailableView("No active habits", systemImage: "calendar")
                } else if !plans.isEmpty && !planning {
                    dashboard
                } else if choosingDates {
                    review
                } else {
                    tiles
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(.horizontal, 19).padding(.top, 10).padding(.bottom, 28)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.keptBackground.ignoresSafeArea())
        .navigationTitle("Vacation mode")
        .navigationBarTitleDisplayMode(.inline)
        .keptSettingsAppearance()
        .tint(tint)
        .sheet(item: $editing) { item in
            BreakEditor(item: item, today: today) { dates in
                if let plan = item.existing {
                    replace(plan, with: dates)
                } else {
                    overrides[item.id] = dates
                }
                editing = nil
            }
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [
                .height(item.existing != nil && item.dates.start <= today ? 315 : 420), .large
            ])
            .presentationDragIndicator(.visible)
        }
        .alert("Your change wasn’t saved. Try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private var tiles: some View {
        VStack(alignment: .leading, spacing: gap) {
            if !plans.isEmpty {
                Button("Back to vacation mode") { clearDraft() }
            }
            Text("What needs a break?").font(.custom("Fraunces-Regular", size: 29)).fontDesign(nil)
            Text("Choose habits, then set the same dates or different ones for each.")
                .font(.subheadline).foregroundStyle(muted)
            HStack {
                Text("\(chosen.count) of \(available.count) selected").font(.headline)
                Spacer()
                Button(chosen.count == available.count ? "Clear" : "Select all") {
                    selected = chosen.count == available.count ? [] : Set(available.map(\.id))
                }.font(.subheadline.weight(.medium))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                     count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                ForEach(available, id: \.id) { record in tile(record) }
            }
            note
            action("Choose dates", id: "plan.next", enabled: !chosen.isEmpty) { choosingDates = true }
        }
    }

    private func tile(_ record: HabitRecord) -> some View {
        let on = selected.contains(record.id)
        let color = record.color.color(in: theme)
        return Button {
            if on { selected.remove(record.id) } else { selected.insert(record.id) }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    symbol(record)
                    Spacer()
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20, weight: .medium)).foregroundStyle(on ? color : muted)
                }
                Text(record.name).font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.keptForeground).lineLimit(typeSize.isAccessibilitySize ? nil : 2).fixedSize(horizontal: false, vertical: true)
            }.padding(12).background(on ? color.opacity(0.17) : card, in: RoundedRectangle(cornerRadius: 17))
                .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(on ? color : .clear, lineWidth: 1.3))
                .contentShape(Rectangle())
        }.buttonStyle(StudioPress()).accessibilityAddTraits(on ? .isSelected : [])
            .accessibilityIdentifier("plan.pick.\(record.sortOrder)")
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: gap) {
            Text("When are you away?").font(.custom("Fraunces-Regular", size: 29)).fontDesign(nil)
            Picker("Dates", selection: $individual) {
                Text("Same dates").tag(false)
                Text("Per habit").tag(true)
            }.pickerStyle(.segmented).accessibilityIdentifier("plan.mode")
            if !individual {
                BreakDateControls(dates: Binding(get: { common }, set: { shared = $0 }), today: today, lockedStart: false)
            } else {
                Text("Tap a habit to set its first day off and the day it returns.")
                    .font(.subheadline).foregroundStyle(muted)
            }
            HStack {
                Text(chosen.count == 1 ? "1 habit" : "\(chosen.count) habits").font(.headline)
                Spacer()
                Button("Change selection") { choosingDates = false }.font(.subheadline.weight(.medium))
            }
            VStack(spacing: 0) {
                ForEach(chosen, id: \.id) { record in
                    if individual {
                        Button {
                            editing = EditBreak(habit: record, dates: dates(for: record), existing: nil)
                        } label: {
                            HStack(spacing: 12) {
                                symbol(record)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(record.name).font(.body.weight(.medium))
                                    Text(range(dates(for: record))).font(.subheadline).foregroundStyle(muted)
                                }
                                Spacer()
                                Image(systemName: "pencil").foregroundStyle(tint)
                            }.frame(minHeight: 68).contentShape(Rectangle())
                        }.buttonStyle(StudioPress()).accessibilityIdentifier("plan.change.\(record.sortOrder)")
                    } else {
                        HStack(spacing: 12) {
                            symbol(record)
                            Text(record.name).font(.body.weight(.medium))
                            Spacer()
                        }.frame(minHeight: 43)
                    }
                }
            }.padding(.horizontal, 15).padding(.vertical, 5).background(card, in: RoundedRectangle(cornerRadius: 19))
            note
            action(saveLabel, id: "plan.save", enabled: !chosen.isEmpty) { savePlan() }
        }
    }

    private var saveLabel: String {
        let count = chosen.count
        if chosen.allSatisfy({ dates(for: $0).start == today }) {
            return count == 1 ? "Pause 1 habit" : "Pause \(count) habits"
        }
        return count == 1 ? "Save break" : "Save \(count) breaks"
    }
    private func range(_ dates: BreakDates) -> String {
        let first = dates.start == today ? "Today" : short(dates.start)
        return "\(first)  →  Back \(short(dates.back))"
    }

    private var dashboard: some View {
        VStack(alignment: .leading, spacing: gap) {
            if let first = paused.first {
                summary(first)
                section("Paused", items: paused, future: false)
            }
            if !scheduled.isEmpty {
                section("Scheduled", items: scheduled, future: true)
            }
            if !available.isEmpty {
                HStack {
                    Text("\(available.count) \(scheduled.isEmpty ? "still active" : "without a break")").font(.headline)
                    Spacer()
                    Button("Pause more") { planning = true }.font(.subheadline.weight(.medium))
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 40, maximum: 44), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(available, id: \.id) { record in symbol(record, active: true).accessibilityLabel(record.name) }
                }
            }
            savedNote
            if !paused.isEmpty {
                action(paused.count == 1 ? "Resume now" : "Resume all now", id: "plan.resumeAll") {
                    resume(paused)
                }
            }
        }
    }
    private func summary(_ first: PlannedBreak) -> some View {
        let count = paused.count
        let next = first.dates.back
        let firstGroup = paused.filter { $0.dates.back == next }
        let same = firstGroup.count == count
        let title = same ? "Back \(dayName(next))" : "Next return · \(short(next))"
        let explanation = same ? "Tracking and reminders resume automatically." :
            (firstGroup.count == 1 ? "\(first.habit.name) resumes first." : "\(firstGroup.count) habits resume first.")
        return VStack(alignment: .leading, spacing: 9) {
            Label(count == 1 ? "1 habit paused" : "\(count) habits paused", systemImage: "beach.umbrella.fill")
                .font(.headline).foregroundStyle(tint)
            Text(title).font(.title.bold()).accessibilityIdentifier("plan.headline")
            Text(explanation).font(.subheadline).foregroundStyle(muted)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(17)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 21))
    }

    private func section(_ title: String, items: [PlannedBreak], future: Bool) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.headline)
            VStack(spacing: 0) {
                ForEach(items) { item in
                    if item.id != items.first?.id { Divider().padding(.leading, 43) }
                    let layout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                        : AnyLayout(HStackLayout(spacing: 10))
                    layout {
                        Button {
                            editing = EditBreak(habit: item.habit, dates: item.dates, existing: item)
                        } label: {
                            HStack(spacing: 11) {
                                symbol(item.habit)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.habit.name).font(.body.weight(.medium))
                                    HStack(spacing: 5) {
                                        Text(future ? range(item.dates) : "Back \(dayName(item.dates.back))")
                                        Image(systemName: "pencil").imageScale(.small)
                                    }.font(.subheadline).foregroundStyle(muted)
                                }
                                Spacer(minLength: 1)
                            }.frame(minHeight: 63).contentShape(Rectangle())
                        }.buttonStyle(StudioPress())
                            .accessibilityIdentifier(future ? "plan.scheduled.\(item.habit.sortOrder)" : "plan.paused.\(item.habit.sortOrder)")
                        Button(future ? "Cancel" : "Resume") {
                            if future { replace(item, with: nil) } else { resume([item]) }
                        }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("plan.end.\(item.habit.sortOrder)")
                    }
                }
            }.padding(.horizontal, 14).padding(.vertical, 3).background(card, in: RoundedRectangle(cornerRadius: 20))
        }
    }
    private func symbol(_ record: HabitRecord, active: Bool = false) -> some View {
        let color = record.color.color(in: theme)
        return StudioIcon(symbol: record.icon, color: color)
            .frame(width: active ? 40 : 32, height: active ? 40 : 32)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: active ? 20 : 10))
    }
    private var note: some View {
        message("Streaks freeze and reminders pause only on each habit’s days off.")
    }
    private var savedNote: some View {
        message("Streaks are protected. Your history and trackers stay unchanged.")
    }
    private func message(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "shield.lefthalf.filled").foregroundStyle(tint)
            Text(text).font(.subheadline).foregroundStyle(muted).fixedSize(horizontal: false, vertical: true)
        }.padding(.horizontal, 3)
    }
    private func action(_ text: String, id: String, enabled: Bool = true, task: @escaping () -> Void) -> some View {
        Button(action: task) {
            Text(text).multilineTextAlignment(.center)
        }
        .buttonStyle(StudioAction())
        .disabled(!enabled)
        .accessibilityIdentifier(id)
    }

    private func clearDraft() {
        selected.removeAll()
        overrides.removeAll()
        shared = nil
        individual = false
        planning = false
        choosingDates = false
    }
    private func savePlan() {
        let batch = chosen.map { ($0, dates(for: $0)) }
        guard !batch.isEmpty, batch.allSatisfy({ $0.1.start >= today && $0.1.back > $0.1.start }) else {
            saveFailed = true
            return
        }
        if save({
            for (record, span) in batch {
                var options = record.options
                options.vacations.append(span.vacation(calendar))
                record.options = options
            }
        }) { clearDraft() }
    }
    private func replace(_ plan: PlannedBreak, with span: BreakDates?) {
        var options = plan.habit.options
        guard let i = options.vacations.firstIndex(of: plan.original) else { saveFailed = true; return }
        if let span {
            guard span.back > max(today, span.start) else { saveFailed = true; return }
            options.vacations[i] = span.vacation(calendar)
        } else {
            guard plan.dates.start > today else { return }
            options.vacations.remove(at: i)
        }
        save { plan.habit.options = options }
    }
    private func resume(_ items: [PlannedBreak]) {
        save {
            for item in items {
                var options = item.habit.options
                options.resume(on: today, calendar: calendar)
                item.habit.options = options
            }
        }
    }
    @discardableResult private func save(_ changes: () -> Void) -> Bool {
        do {
            if context.hasChanges { try context.save() }
            changes()
            do { try context.save() } catch { context.rollback(); throw error }
            WidgetReloader.reloadAll(using: context)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}

private struct BreakEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.habitTheme) private var theme
    let item: EditBreak
    let today: Date
    let save: (BreakDates) -> Void
    @State private var draft: BreakDates
    init(item: EditBreak, today: Date, save: @escaping (BreakDates) -> Void) {
        self.item = item
        self.today = today
        self.save = save
        _draft = State(initialValue: item.dates)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 10) {
                    Image(systemName: item.habit.icon).foregroundStyle(item.habit.color.color(in: theme))
                    Text(item.habit.name).font(.title2.bold())
                    Spacer()
                    Button("Cancel") { dismiss() }
                }
                BreakDateControls(dates: $draft, today: today,
                                  lockedStart: item.existing != nil && item.dates.start <= today)
                Button {
                    save(draft)
                } label: {
                    Text(item.existing == nil ? "Done" : "Save changes")
                }.buttonStyle(StudioAction()).accessibilityIdentifier("plan.done")
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.keptBackground.ignoresSafeArea()).tint(Color.keptAccent)
    }
}

private struct BreakDateControls: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding var dates: BreakDates
    let today: Date
    let lockedStart: Bool
    private var length: Int { max(1, calendar.dateComponents([.day], from: dates.start, to: dates.back).day ?? 1) }
    private func add(_ offset: Int, to day: Date) -> Date {
        calendar.date(byAdding: .day, value: offset, to: day) ?? day
    }
    private func begin(on date: Date) {
        let span = length
        dates = BreakDates(start: date, back: add(span, to: date))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if lockedStart {
                LabeledContent("First day off", value: dates.start.formatted(.dateTime.month(.abbreviated).day()))
            } else {
                DatePicker("First day off", selection: Binding(get: { dates.start }, set: { begin(on: $0) }),
                           in: today..., displayedComponents: .date)
                let shortcuts = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(spacing: 18))
                shortcuts {
                    Button("Today") { begin(on: today) }.frame(minHeight: 44).accessibilityIdentifier("plan.today")
                    Button("Tomorrow") { begin(on: add(1, to: today)) }.frame(minHeight: 44).accessibilityIdentifier("plan.tomorrow")
                }.font(.subheadline.weight(.medium))
            }
            Divider()
            DatePicker("Resume on", selection: Binding(get: { dates.back }, set: { dates.back = $0 }),
                       in: add(1, to: max(today, dates.start))..., displayedComponents: .date)
            if !lockedStart {
                let columns = typeSize.isAccessibilitySize ? 1 : (typeSize >= .xxLarge ? 2 : 4)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                    ForEach([1, 3, 5, 7], id: \.self) { days in
                        let active = length == days
                        Button {
                            dates.back = add(days, to: dates.start)
                        } label: {
                            Text(days == 1 ? "1 day" : "\(days) days").font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(active ? Color.studioOnAccent : Color.keptForeground)
                                .background(active ? Color.keptAccent : Color.keptForeground.opacity(0.07), in: Capsule())
                        }.buttonStyle(StudioPress())
                            .accessibilityAddTraits(active ? .isSelected : [])
                            .accessibilityIdentifier("plan.days.\(days)")
                    }
                }
            }
            Text("Tracking and reminders restart on the return date.")
                .font(.footnote).foregroundStyle(Color.keptForegroundSecondary)
        }.padding(15).background(Color.keptBackgroundSecondary, in: RoundedRectangle(cornerRadius: 19))
    }
}
