import SwiftUI
import SwiftData
import KeptCore

enum BreakStudy: String {
    case quick, dates, tiles, guided
    static var current: Self {
        Self(rawValue: ProcessInfo.processInfo.environment["KEPT_STUDY"] ?? "") ?? .quick
    }
    var title: LocalizedStringKey {
        switch self {
        case .quick: "Pause habits"
        case .dates: "Vacation dates"
        case .tiles: "Vacation mode"
        case .guided: "Take a break"
        }
    }
    var symbol: String {
        switch self {
        case .quick: "pause.circle"
        case .dates: "calendar.badge.clock"
        case .tiles: "beach.umbrella"
        case .guided: "moon.zzz"
        }
    }
}

struct BreakStudyLabel: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Query(filter: #Predicate<HabitRecord> { $0.archivedAt == nil }) private var habits: [HabitRecord]
    private var style: BreakStudy { BreakStudy.current }
    private var detail: LocalizedStringKey {
        let dates = habits.compactMap { record in
            record.options.vacations.first { $0.contains(today, calendar: calendar) }?.endDate(calendar: calendar)
        }
        if let day = dates.first, let back = calendar.date(byAdding: .day, value: 1, to: day) {
            if Set(dates).count > 1 { return "\(dates.count) paused" }
            let date = back.formatted(.dateTime.month(.abbreviated).day())
            return "\(dates.count) paused · Back \(date)"
        }
        switch style {
        case .quick: return "Keep your streaks while away"
        case .dates: return "Choose when tracking resumes"
        case .tiles: return "Off · All habits active"
        case .guided: return "Pause habits and reminders"
        }
    }
    var body: some View {
        SettingsRow(title: style.title, symbol: style.symbol, subtitle: detail)
    }
}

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

    @Environment(\.habitTheme) private var theme
    @State private var secondStep = false
    @State private var adding = false
    @State private var custom = false
    private var style: BreakStudy { BreakStudy.current }
    private var tint: Color { Color.keptAccent }
    private var muted: Color { Color.keptForegroundSecondary }
    private var surface: Color { Color.keptBackgroundSecondary }
    private var active: [HabitRecord] { habits.filter { trip($0) == nil } }
    private var paused: [HabitRecord] { habits.filter { trip($0) != nil } }
    private var choices: [HabitRecord] { active.filter { selected.contains($0.id) } }
    private var resumeDate: Date { add(1, to: lastDay) }
    private var length: Int { 1 + (calendar.dateComponents([.day], from: start, to: lastDay).day ?? 0) }
    private var backText: String { label(resumeDate) }
    private func add(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }
    private func label(_ day: Date) -> String {
        day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }
    private func short(_ day: Date) -> String {
        day.formatted(.dateTime.month(.abbreviated).day())
    }
    private func back(_ record: HabitRecord) -> Date {
        add(1, to: trip(record)?.endDate(calendar: calendar) ?? start)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                if habits.isEmpty {
                    ContentUnavailableView("No active habits", systemImage: "calendar")
                } else if !paused.isEmpty && !adding {
                    currentBreak
                } else {
                    if adding {
                        Button("Back to paused habits") { adding = false; secondStep = false }
                    }
                    switch style {
                    case .quick: quick
                    case .dates: dates
                    case .tiles: tiles
                    case .guided: guided
                    }
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(.horizontal, 19).padding(.top, 10).padding(.bottom, 30)
        }
        .background(Color.keptBackground.ignoresSafeArea())
        .tint(tint)
        .keptSettingsAppearance()
        .navigationTitle(style.title)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Your change wasn’t saved. Try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private var quick: some View {
        Group {
            VStack(alignment: .leading, spacing: 10) {
                Text("How long?").font(.title2.bold())
                presets
                Text("Starts today · Back \(backText)").font(.subheadline).foregroundStyle(tint)
            }.padding(16).background(surface, in: RoundedRectangle(cornerRadius: 21))
            habitList
            note("Streaks stay where they are. Reminders stop until you’re back.")
            confirm
        }
    }
    private var dates: some View {
        Group {
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    Text("Last day off").font(.headline)
                    Spacer()
                    DatePicker("Last day off", selection: Binding(get: { lastDay }, set: { through = $0 }),
                               in: start..., displayedComponents: .date).labelsHidden()
                }
                ribbon(end: lastDay, editable: true)
                Label("Back \(backText)", systemImage: "arrow.uturn.forward")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(tint)
            }.padding(15).background(surface, in: RoundedRectangle(cornerRadius: 22))
            habitList
            note("The pause starts today. Streaks freeze and reminders stop for the days you pick.")
            confirm
        }
    }
    private var tiles: some View {
        Group {
            VStack(alignment: .leading, spacing: 7) {
                Text("What needs a break?").font(.custom("Fraunces-Regular", size: 29))
                Text("Choose the habits to pause starting today.").font(.subheadline).foregroundStyle(muted)
            }
            VStack(spacing: 10) {
                choiceHeader
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(active, id: \.id) { record in choice(record, tile: true) }
                }
            }
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("Resume on").font(.headline)
                    Spacer()
                    DatePicker("Resume on", selection: Binding(get: { resumeDate }, set: { through = add(-1, to: $0) }),
                               in: add(1, to: start)..., displayedComponents: .date).labelsHidden()
                }
                presets
            }.padding(14).background(surface, in: RoundedRectangle(cornerRadius: 20))
            note("Only selected habits pause. Their streaks freeze and reminders stop.")
            confirm
        }
    }
    @ViewBuilder private var guided: some View {
        HStack(spacing: 6) {
            Capsule().fill(tint)
            Capsule().fill(secondStep ? tint : surface)
        }.frame(height: 4)
        if !secondStep {
            VStack(alignment: .leading, spacing: 6) {
                Text("Step 1 of 2").font(.subheadline.weight(.medium)).foregroundStyle(tint)
                Text("Choose what to pause").font(.title2.bold())
                Text("You’ll choose your return date next.").foregroundStyle(muted).font(.subheadline)
            }
            habitList
            action("Choose dates", enabled: !choices.isEmpty, id: "break.next") { secondStep = true }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Step 2 of 2").font(.subheadline.weight(.medium)).foregroundStyle(tint)
                Text("When are you back?").font(.title2.bold())
                presets
            }
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Pause today").foregroundStyle(muted)
                    Spacer()
                    Text(label(start))
                }
                HStack {
                    Text("Resume automatically").foregroundStyle(muted)
                    Spacer()
                    Text(backText).foregroundStyle(tint)
                }
                Divider()
                HStack {
                    Text("Selected habits").font(.headline)
                    Spacer()
                    Button("Edit") { secondStep = false }.buttonStyle(.plain).foregroundStyle(tint)
                }
                ForEach(choices, id: \.id) { record in
                    HStack(spacing: 12) {
                        symbol(record)
                        Text(record.name)
                    }
                }
            }.padding(17).background(surface, in: RoundedRectangle(cornerRadius: 21))
            assurances
            confirm
        }
    }

    private var presets: some View {
        VStack(spacing: 9) {
            HStack(spacing: 6) {
                ForEach([1, 3, 7, 0], id: \.self) { days in
                    let on = days == 0 ? custom || ![1,3,7].contains(length) : (!custom && length == days)
                    Button {
                        custom = days == 0
                        if !custom { through = add(days - 1, to: start) }
                    } label: {
                        Text(days == 1 ? "Today" : (days == 0 ? "Custom" : "\(days) days"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(on ? Color.keptBackground : Color.keptForeground)
                            .background(on ? tint : Color.keptForeground.opacity(0.07), in: Capsule())
                    }.buttonStyle(.plain).accessibilityIdentifier("break.days.\(days)")
                }
            }
            if custom && style != .tiles {
                DatePicker("Resume on", selection: Binding(get: { resumeDate }, set: { through = add(-1, to: $0) }),
                           in: add(1, to: start)..., displayedComponents: .date)
            }
        }
    }

    private func ribbon(end: Date, editable: Bool) -> some View {
        HStack(spacing: 5) {
            ForEach(0..<7, id: \.self) { index in
                let day = add(index, to: start)
                let off = day <= end
                Button { through = day } label: {
                    VStack(spacing: 6) {
                        Text(day, format: .dateTime.weekday(.abbreviated)).font(.caption.weight(.semibold))
                        Text(day, format: .dateTime.day()).font(.headline)
                        Image(systemName: off ? "pause.fill" : (day == add(1, to: end) ? "play.fill" : "minus")).font(.caption2)
                    }.frame(maxWidth: .infinity).padding(.vertical, 9)
                        .foregroundStyle(off ? Color.keptBackground : tint)
                        .background(off ? tint : tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                }.buttonStyle(.plain).allowsHitTesting(editable)
                    .accessibilityIdentifier("break.days.\(index + 1)")
            }
        }
    }
    private var choiceHeader: some View {
        HStack {
            Text("\(choices.count) of \(active.count) selected").font(.headline)
            Spacer()
            Button(choices.count == active.count ? "Clear" : "Select all") {
                selected = choices.count == active.count ? [] : Set(active.map(\.id))
            }.font(.subheadline.weight(.medium)).foregroundStyle(tint)
        }
    }
    private var habitList: some View {
        VStack(spacing: 8) {
            choiceHeader
            VStack(spacing: 0) {
                ForEach(active, id: \.id) { record in choice(record, tile: false) }
            }.padding(.horizontal, 14).padding(.vertical, 4).background(surface, in: RoundedRectangle(cornerRadius: 21))
        }
    }
    private func symbol(_ record: HabitRecord) -> some View {
        let color = record.color.color(in: theme)
        return Image(systemName: record.icon).foregroundStyle(color)
            .frame(width: 30, height: 30).background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
    }
    private func choice(_ record: HabitRecord, tile: Bool) -> some View {
        let on = selected.contains(record.id)
        let color = record.color.color(in: theme)
        return Button {
            if on { selected.remove(record.id) } else { selected.insert(record.id) }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 11) {
                    symbol(record)
                    if !tile { Text(record.name).font(.body.weight(.medium)) }
                    Spacer()
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.title3).foregroundStyle(on ? (tile ? color : tint) : muted.opacity(0.65))
                }
                if tile { Text(record.name).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8) }
            }.padding(tile ? 12 : 0).frame(minHeight: 44).foregroundStyle(Color.keptForeground)
                .background(tile ? (on ? color.opacity(0.17) : surface) : Color.clear, in: RoundedRectangle(cornerRadius: 17))
                .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(tile && on ? color : Color.clear, lineWidth: 1.3))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
            .accessibilityIdentifier("break.habit.\(record.sortOrder)")
    }
    private func note(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "shield.lefthalf.filled").foregroundStyle(tint)
            Text(message).font(.subheadline).foregroundStyle(muted).fixedSize(horizontal: false, vertical: true)
        }.padding(.horizontal, 4)
    }
    private var assurances: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Streaks stay the same.", systemImage: "flame")
            Label("Reminders pause.", systemImage: "bell.slash")
            Label("Past entries stay in history.", systemImage: "clock.arrow.circlepath")
        }.font(.subheadline).foregroundStyle(muted).padding(.horizontal, 6)
    }
    private var confirm: some View {
        let count = choices.count
        let amount = count == 1 ? "1 habit" : "\(count) habits"
        let time = length == 1 ? "today" : "for \(length) days"
        return action(count > 0 ? "Pause \(amount) \(time)" : "Choose habits to pause", enabled: count > 0, id: "break.pause") {
            let vacation = HabitVacation(start: start, end: lastDay, calendar: calendar)
            if change(choices, update: { $0.vacations.append(vacation) }) {
                selected.removeAll()
                adding = false
                secondStep = false
            }
        }
    }
    private func action(_ text: String, enabled: Bool, id: String, task: @escaping () -> Void) -> some View {
        Button(action: task) {
            Text(text).font(.headline).frame(maxWidth: .infinity, minHeight: 51)
                .foregroundStyle(Color.keptBackground).background(tint, in: Capsule())
        }.buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.5).accessibilityIdentifier(id)
    }

    private var currentBreak: some View {
        let dates = Set(paused.map { back($0) })
        let date = dates.min() ?? resumeDate
        let commonDate = dates.count == 1
        let headline = paused.count == 1 ? "1 habit paused" : "\(paused.count) habits paused"
        let dateText = commonDate ? "Back \(label(date))" : "Different return dates"
        return VStack(alignment: .leading, spacing: 19) {
            if style == .guided {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(tint).font(.system(size: 52))
                    Text("Your break has started").font(.title2.bold())
                    Text(dateText).font(.headline).foregroundStyle(tint)
                }.frame(maxWidth: .infinity).padding(.vertical, 15)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Label(headline, systemImage: style == .tiles ? "beach.umbrella" : "pause.circle.fill")
                        .font(.headline).foregroundStyle(tint)
                    Text(dateText).font(.custom("Fraunces-Regular", size: 28))
                    if style == .dates && commonDate {
                        ribbon(end: add(-1, to: date), editable: false)
                    }
                    Text("Tracking and reminders resume automatically.").font(.subheadline).foregroundStyle(muted)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(17)
                    .background(style == .tiles ? tint.opacity(0.12) : surface, in: RoundedRectangle(cornerRadius: 21))
            }
            VStack(alignment: .leading, spacing: 9) {
                Text(style == .guided ? headline : "Paused").font(.headline)
                VStack(spacing: 0) {
                    ForEach(paused, id: \.id) { record in
                        HStack(spacing: 11) {
                            symbol(record)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(record.name)
                                if !commonDate { Text(label(back(record))).font(.caption).foregroundStyle(muted) }
                            }
                            Spacer()
                            Button("Resume") { resume([record]) }.font(.subheadline.weight(.medium)).foregroundStyle(tint)
                        }.frame(minHeight: 50)
                    }
                }.padding(.horizontal, 14).padding(.vertical, 4).background(surface, in: RoundedRectangle(cornerRadius: 20))
            }
            if style == .guided { assurances }
            else { note("Your streaks are protected. Past entries and Time Since timers are unchanged.") }
            if !active.isEmpty {
                HStack {
                    Text("\(active.count) still active").font(.headline)
                    Spacer()
                    Button("Pause more") { adding = true }.font(.subheadline.weight(.semibold)).foregroundStyle(tint)
                }
                if style != .guided {
                    HStack(spacing: 10) {
                        ForEach(active, id: \.id) { record in symbol(record).accessibilityLabel(record.name) }
                    }
                }
            }
            action("Resume all now", enabled: true, id: "break.resume") { resume(paused) }
        }
    }
    private func resume(_ records: [HabitRecord]) {
        change(records) { $0.resume(on: today, calendar: calendar) }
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
