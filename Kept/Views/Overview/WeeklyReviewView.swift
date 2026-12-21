import SwiftData
import SwiftUI
import KeptCore

extension WeeklyReview {
    func dates(_ calendar: Calendar) -> [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: firstDay) }
    }
    var activeDays: Int {
        Set(habits.filter { $0.habit.type != .negative }.flatMap { $0.current.entries }.filter { entry in
            entry.completions.contains { $0.value > 0 }
        }.map(\.day)).count
    }
}

private extension WeeklyReview.HabitWeek {
    var met: Int { entries.filter { $0.status == .met }.count }
    var activity: Int { entries.filter { $0.status == .met || $0.status == .partial }.count }
    var score: (done: Int, total: Int) {
        switch progress {
        case let .scheduled(met, partial, missed):
            return (met, met + partial + missed + entries.filter { $0.isDue && $0.status == .open }.count)
        case let .quota(logged, target): return (logged, target)
        }
    }
    var fraction: Double { min(1, Double(score.done) / Double(max(1, score.total))) }
}

private struct StudyRing: View {
    let color: Color
    let amount: Double
    var width: CGFloat = 4
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.16), lineWidth: width)
            Circle().trim(from: 0, to: amount)
                .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round)).rotationEffect(.degrees(-90))
        }.aspectRatio(1, contentMode: .fit)
    }
}

struct WeekEntryStudy: View {
    let review: WeeklyReview
    @Environment(\.habitTheme) private var theme
    @Environment(\.calendar) private var calendar
    private var style: DesignStudy { DesignStudy.current }
    var body: some View {
        HStack(spacing: 14) {
            if style == .days {
                Image(systemName: "calendar").font(.title3).foregroundStyle(Color.keptAccent)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("This Week").font(.headline).foregroundStyle(Color.keptForeground)
                if style != .days {
                    Text(review.firstDay, format: .dateTime.month(.abbreviated).day())
                        + Text(" – ") + Text(review.lastDay, format: .dateTime.month(.abbreviated).day())
                }
            }
            .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
            Spacer(minLength: 1)
            switch style {
            case .grid:
                VStack(spacing: 3) {
                    ForEach(review.habits.prefix(3)) { row in
                        HStack(spacing: 3) {
                            ForEach(review.dates(calendar), id: \.self) { date in
                                let value = row.current.entries.first(where: { $0.day == date })
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(row.habit.color.color(in: theme).opacity(dayTint(value)))
                                    .frame(width: 9, height: 9)
                            }
                        }
                    }
                }
            case .rings:
                HStack(spacing: 9) {
                    ForEach(review.habits.prefix(3)) { row in
                        StudyRing(color: row.habit.color.color(in: theme), amount: row.current.fraction)
                            .frame(width: 24,height: 24)
                    }
                }
            case .days:
                Text("\(review.activeDays) active days").font(.subheadline).foregroundStyle(Color.keptAccent)
            case .comparison:
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(review.dates(calendar), id: \.self) { day in
                        let count = review.habits.filter { row in row.current.entries.contains { $0.day == day && $0.status == .met } }.count
                        Capsule().fill(Color.keptAccent.opacity(day == review.today ? 1 : 0.55))
                            .frame(width: 7, height: 4 + CGFloat(count) * 5)
                    }
                }
            }
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Color.keptForegroundSecondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(Color.keptBackgroundSecondary, in: RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
    }
}

private func dayTint(_ entry: WeeklyReview.DayEntry?) -> Double {
    guard let entry else { return 0.08 }
    switch entry.status {
    case .met: return 1
    case .partial: return 0.53
    case .open: return entry.completions.contains { $0.value > 0 } ? 0.53 : 0.14
    case .offSchedule: return 0.32
    default: return 0.09
    }
}

struct WeeklyReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.calendar) private var calendar
    @Environment(\.dayBoundary) private var dayBoundary
    @Environment(\.today) private var today
    @Environment(\.frequencyEvaluator) private var frequencyEvaluator
    @Environment(\.habitTheme) private var habitTheme
    @Environment(\.locale) private var locale
    @Query(sort: \HabitRecord.sortOrder) private var habitRecords: [HabitRecord]
    @Query(sort: \TimeSinceRecord.startedAt) private var trackerRecords: [TimeSinceRecord]
    @State private var focusedDay: Date?
    private var style: DesignStudy { DesignStudy.current }
    private var surface: Color { Color.keptBackgroundSecondary }
    private var secondary: Color { Color.keptForegroundSecondary }

    var body: some View {
        let review = WeeklyReview(
            habits: habitRecords.map(\.snapshot),
            completions: habitRecords.flatMap { ($0.completions ?? []).compactMap(\.snapshot) },
            logicalToday: today, calendar: calendar, frequencyEvaluator: frequencyEvaluator)
        NavigationStack {
            ScrollView {
                if let review {
                    VStack(alignment: .leading, spacing: 18) {
                        heading(review)
                        if review.habits.isEmpty {
                            Text("No habits in this review yet.").foregroundStyle(secondary)
                        } else {
                            switch style {
                            case .grid: grid(review)
                            case .rings: rings(review)
                            case .days: dayView(review)
                            case .comparison: comparison(review)
                            }
                        }
                        if !trackerRecords.isEmpty { trackers(review) }
                    }
                    .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 32)
                    .frame(maxWidth: 650)
                }
            }
            .background(Color.keptBackground.ignoresSafeArea())
            .navigationTitle("This Week").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    NavigationLink { ReportExportView() } label: {
                        Label("Share report", systemImage: "square.and.arrow.up")
                    }.accessibilityIdentifier("weeklyReview.shareReport")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("weeklyReview.done")
                }
            }
            .accessibilityIdentifier("weeklyReview.list")
        }
    }

    private func range(_ review: WeeklyReview) -> String {
        let formatter = DateIntervalFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateTemplate = "MMMd"
        return formatter.string(from: review.firstDay, to: review.lastDay)
    }

    @ViewBuilder private func heading(_ review: WeeklyReview) -> some View {
        switch style {
        case .grid:
            HStack(alignment: .firstTextBaseline) {
                Text(range(review)).font(.custom("Fraunces-Regular", size: 30))
                Spacer()
                Text("\(review.activeDays) active days").font(.subheadline).foregroundStyle(secondary)
            }
        case .rings:
            HStack(spacing: 18) {
                ZStack {
                    ForEach(Array(review.habits.prefix(3).enumerated()), id: \.element.id) { index, row in
                        StudyRing(color: row.habit.color.color(in: habitTheme), amount: row.current.fraction, width: 9)
                            .padding(CGFloat(index * 13 + 5))
                    }
                }.frame(width: 104, height: 104)
                VStack(alignment: .leading, spacing: 7) {
                    Text(range(review)).font(.subheadline.weight(.medium)).foregroundStyle(secondary)
                    Text("\(review.activeDays) active days").font(.title2.bold())
                    HStack(spacing: 8) {
                        ForEach(review.habits.prefix(3)) { row in
                            Image(systemName: row.habit.icon).font(.body.weight(.semibold)).foregroundStyle(row.habit.color.color(in: habitTheme))
                        }
                    }
                }
                Spacer(minLength: 0)
            }.padding(17).background(surface, in: RoundedRectangle(cornerRadius: 23))
        case .days:
            Text(focusedDay ?? review.today, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                .font(.title.weight(.bold))
        case .comparison:
            let current = review.habits.reduce(0) { $0 + $1.currentClosed.met }
            let previous = review.habits.reduce(0) { $0 + $1.previous.met }
            VStack(alignment: .leading, spacing: 8) {
                Text("Goals met through yesterday").font(.subheadline.weight(.medium)).foregroundStyle(secondary)
                HStack(alignment: .firstTextBaseline) {
                    Text("\(current)").font(.custom("Fraunces-Regular",size: 48))
                    Text("vs \(previous) last week").font(.subheadline).foregroundStyle(secondary)
                    Spacer()
                    Text(current == previous ? "Even" : String(format: "%+d", current - previous))
                        .font(.headline).foregroundStyle(Color.keptAccent).padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.keptAccent.opacity(0.12), in: Capsule())
                }
            }.padding(18).background(surface, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func grid(_ review: WeeklyReview) -> some View {
        let dates = review.dates(calendar)
        return VStack(spacing: 0) {
            HStack(spacing: 4) {
                Spacer(minLength: 0)
                ForEach(dates, id: \.self) { date in
                    Text(date, format: .dateTime.weekday(.narrow)).font(.caption.weight(.semibold))
                        .foregroundStyle(date == today ? Color.keptAccent : secondary).frame(width: 23)
                }
            }.padding(.vertical, 10)
            ForEach(review.habits) { row in
                habitLink(row) {
                    HStack(spacing: 4) {
                        Image(systemName: row.habit.icon).foregroundStyle(row.habit.color.color(in: habitTheme)).frame(width: 21)
                        Text(row.habit.name).font(.subheadline.weight(.medium)).multilineTextAlignment(.leading)
                            .lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(dates, id: \.self) { date in
                            let entry = row.current.entries.first { $0.day == date }
                            RoundedRectangle(cornerRadius: 6)
                                .fill(row.habit.color.color(in: habitTheme).opacity(dayTint(entry)))
                                .frame(width: 23,height: 23)
                                .overlay {
                                    if date == today {
                                        RoundedRectangle(cornerRadius: 6).strokeBorder(row.habit.color.color(in: habitTheme),lineWidth: 1.5)
                                    }
                                }
                        }
                    }.frame(minHeight: 52)
                }
            }
            HStack(spacing: 14) {
                key("Met", opacity: 1)
                key("Partial", opacity: 0.52)
                key("Empty", opacity: 0.13)
            }.padding(.vertical, 14)
        }.padding(.horizontal, 13).padding(.top, 6).background(surface, in: RoundedRectangle(cornerRadius: 22))
    }

    private func key(_ name: String, opacity: Double) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3).fill(Color.keptForeground.opacity(opacity)).frame(width: 10,height: 10)
            Text(name).font(.caption).foregroundStyle(secondary)
        }
    }

    private func rings(_ review: WeeklyReview) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(),spacing: 10),GridItem(.flexible())],spacing: 10) {
            ForEach(review.habits) { row in
                let color = row.habit.color.color(in: habitTheme)
                habitLink(row) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            StudyRing(color: color, amount: row.current.fraction, width: 4)
                                .frame(width: 32, height: 32)
                                .overlay { Image(systemName: row.habit.icon).font(.subheadline).foregroundStyle(color) }
                            Spacer()
                            Text("\(row.current.score.done)/\(row.current.score.total)").font(.title3.weight(.semibold)).monospacedDigit()
                        }
                        Text(row.habit.name).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                    }.padding(14).background(surface, in: RoundedRectangle(cornerRadius: 17))
                }
            }
        }
    }

    private func dayView(_ review: WeeklyReview) -> some View {
        let selected = focusedDay ?? review.today
        return VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(review.dates(calendar), id: \.self) { date in
                    let active = date == selected
                    Button { focusedDay = date } label: {
                        VStack(spacing: 8) {
                            Text(date, format: .dateTime.weekday(.narrow)).font(.caption.weight(.medium))
                            Text(date, format: .dateTime.day()).font(.headline)
                        }.frame(maxWidth: .infinity).padding(.vertical, 12)
                            .foregroundStyle(active ? Color.keptBackground : Color.keptForeground)
                            .background(active ? Color.keptAccent : surface, in: Capsule())
                    }.disabled(date > today).opacity(date > today ? 0.35 : 1)
                }
            }
            VStack(spacing: 0) {
                ForEach(review.habits) { row in
                    let entry = row.current.entries.first { $0.day == selected }
                    let color = row.habit.color.color(in: habitTheme)
                    habitLink(row) {
                        HStack(spacing: 12) {
                            Image(systemName: row.habit.icon).foregroundStyle(color)
                                .frame(width: 34, height: 34).background(color.opacity(0.14),in: Circle())
                            Text(row.habit.name).font(.subheadline.weight(.medium)).multilineTextAlignment(.leading)
                            Spacer()
                            Text(status(entry, row: row)).font(.subheadline).monospacedDigit()
                                .foregroundStyle(entry?.status == .met ? color : secondary)
                        }.frame(minHeight: 57)
                    }
                }
            }.padding(.horizontal, 14).padding(.vertical, 6).background(surface,in: RoundedRectangle(cornerRadius: 22))
        }
    }

    private func status(_ entry: WeeklyReview.DayEntry?, row: WeeklyReview.HabitReview) -> String {
        guard let entry else { return "Rest day" }
        let total = entry.completions.reduce(0.0) { $0 + $1.value }
        switch row.habit.type {
        case .timer(let target): return "\(Int(total / 60))/\(Int(target / 60)) min"
        case .counter(let target): return "\(Int(total))/\(Int(target))"
        case .negative: return total > 0 ? "Slip" : (entry.status == .open ? "In progress" : "No slip")
        case .binary: return entry.status == .met ? "Done" : (entry.status == .open ? "To do" : "No entry")
        }
    }

    private func comparison(_ review: WeeklyReview) -> some View {
        let maxDays = max(1, review.dates(calendar).filter { $0 < today }.count)
        return VStack(spacing: 13) {
            HStack {
                Text(range(review)).font(.headline)
                Spacer()
                Text("This week").foregroundStyle(Color.keptAccent)
                Text("Last week").foregroundStyle(secondary)
            }.font(.caption.weight(.medium))
            ForEach(review.habits) { row in
                let pair = [row.currentClosed.met, row.previous.met]
                habitLink(row) {
                    HStack(spacing: 13) {
                        Image(systemName: row.habit.icon).foregroundStyle(row.habit.color.color(in: habitTheme)).frame(width: 24)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(row.habit.name).font(.subheadline.weight(.medium))
                            ForEach(0..<2, id: \.self) { i in
                                GeometryReader { proxy in
                                    Capsule().fill(i == 0 ? row.habit.color.color(in: habitTheme) : secondary.opacity(0.34))
                                        .frame(width: proxy.size.width * CGFloat(pair[i]) / CGFloat(maxDays))
                                }.frame(height: 5)
                            }
                        }
                        Text("\(pair[0])").font(.headline).frame(width: 26)
                        Text("\(pair[1])").font(.headline).foregroundStyle(secondary).frame(width: 26)
                    }
                }
            }
        }.padding(16).background(surface,in: RoundedRectangle(cornerRadius: 20))
    }

    private func habitLink<Content: View>(_ row: WeeklyReview.HabitReview, @ViewBuilder content: () -> Content) -> some View {
        NavigationLink { WeeklyHabitReviewDetail(review: row, today: today) } label: {
            content().frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityIdentifier("weeklyReview.habit.\(row.id)")
    }

    private func trackers(_ review: WeeklyReview) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Time since").font(.headline)
            VStack(spacing: 0) {
                ForEach(ItemOrdering.trackers(trackerRecords.map(\.snapshot))) { tracker in
                    let duration = ElapsedDuration(from: tracker.currentStart, to: .now)
                    let color = tracker.color.color(in: habitTheme)
                    NavigationLink {
                        WeeklyTrackerReviewContent(tracker: tracker, week: review.week, dayBoundary: dayBoundary) {
                            WeeklyTrackerReviewDetail(review: $0)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: DesignStudy.trackerIcon(tracker.name)).foregroundStyle(color)
                                .frame(width: 32,height: 32).background(color.opacity(0.12),in: RoundedRectangle(cornerRadius: 10))
                            Text(tracker.name).font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(duration.days)d \(duration.hours)h").font(.subheadline.weight(.medium)).monospacedDigit().foregroundStyle(color)
                            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(secondary)
                        }.frame(minHeight: 57)
                    }.buttonStyle(.plain).accessibilityIdentifier("weeklyReview.tracker.\(tracker.id)")
                }
            }.padding(.horizontal, 13).padding(.vertical, 5).background(surface, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

private struct WeeklyHabitProgress: View {
    let week: WeeklyReview.HabitWeek
    let type: HabitType

    var body: some View {
        if !week.intersectsTracking {
            Text("No tracking days in this period")
        } else {
            switch week.progress {
            case .scheduled(let met, let partial, let missed):
                let due = met + partial + missed
                if due == 0 {
                    Text("No scheduled days to review yet")
                } else {
                    Text("\(met) of \(due) scheduled days met")
                }
            case .quota(let logged, let target):
                if type == .negative {
                    Text("\(logged) of \(target) slip-free days")
                } else {
                    Text("\(logged) of \(target) weekly days logged")
                }
            }
        }
    }
}

private struct WeeklyHabitReviewDetail: View {
    @Environment(\.calendar) private var calendar
    let review: WeeklyReview.HabitReview
    let today: Date

    var body: some View {
        List {
            Section("This week") {
                WeeklyHabitProgress(week: review.current, type: review.habit.type)
                if review.current.entries.isEmpty {
                    Text("No entries to review yet.")
                        .foregroundStyle(Color.keptForegroundSecondary)
                }
                ForEach(review.current.entries) { entry in
                    entryRow(entry, isToday: entry.day == today)
                }
            }
            .listRowBackground(Color.keptBackgroundSecondary)

            if review.previous.intersectsTracking || !review.previous.entries.isEmpty {
                Section("Comparison through yesterday") {
                    if review.currentClosed.intersectsTracking {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("This week").font(.headline)
                            WeeklyHabitProgress(week: review.currentClosed, type: review.habit.type)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Last week").font(.headline)
                        WeeklyHabitProgress(week: review.previous, type: review.habit.type)
                    }
                    ForEach(review.previous.entries) { entry in
                        entryRow(entry, isToday: false)
                    }
                }
                .listRowBackground(Color.keptBackgroundSecondary)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.keptBackground.ignoresSafeArea())
        .navigationTitle(review.habit.name)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("weeklyReview.habitDetail")
    }

    private func entryRow(_ entry: WeeklyReview.DayEntry, isToday: Bool) -> some View {
        let records = entry.completions.sorted { $0.date < $1.date }
        let amount = records.reduce(0.0) { $0 + max(0, $1.value) }
        return VStack(alignment: .leading, spacing: 4) {
            if isToday {
                Text("Today").font(.headline)
            } else {
                Text(entry.day, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.headline)
            }
            Text(status(for: entry, amount: amount))
                .font(.subheadline)
                .foregroundStyle(Color.keptForegroundSecondary)
            if amount > 0 {
                switch review.habit.type {
                case .counter(let target):
                    Text(String(localized: "\(amount.formatted()) of \(target.formatted())")
                         + (review.habit.counterUnit.map { " \($0)" } ?? ""))
                        .font(.subheadline)
                case .timer(let targetSeconds):
                    Text("\(timerDuration(amount)) of \(timerDuration(targetSeconds))")
                        .font(.subheadline)
                case .binary, .negative:
                    EmptyView()
                }
            }
            ForEach(records) { completion in
                if let note = completion.note, !note.isEmpty {
                    Text(note).font(.subheadline)
                }
            }
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
    }

    private func status(for entry: WeeklyReview.DayEntry, amount: Double) -> LocalizedStringKey {
        let isNegative = review.habit.type == .negative
        switch entry.status {
        case .met: return isNegative ? "No slip recorded" : "Target met"
        case .partial: return "Partially met"
        case .missed: return isNegative ? "Slip recorded" : "Missed"
        case .open: return "In progress"
        case .notLogged: return entry.completions.contains { $0.note?.isEmpty == false } ? "Note only" : "No entry"
        case .offSchedule:
            if amount == 0 { return "Off-schedule note" }
            return isNegative ? "Off-schedule slip" : "Off-schedule activity"
        case .outsideTracking:
            return review.habit.isOnVacation(on: entry.day, calendar: calendar) ? "On vacation" : "Outside tracking dates"
        }
    }

    private func timerDuration(_ seconds: Double) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: seconds) ?? seconds.formatted()
    }
}

private struct WeeklyTrackerReviewContent<Content: View>: View {
    let tracker: TimeSinceTracker
    let week: DateInterval
    let dayBoundary: DayBoundary
    @ViewBuilder let content: (WeeklyReview.TrackerReview) -> Content
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        if scenePhase == .active {
            TimelineView(.everyMinute) { _ in
                content(summary)
            }
        } else {
            content(summary)
        }
    }

    private var summary: WeeklyReview.TrackerReview {
        WeeklyReview.TrackerReview(tracker: tracker, week: week, now: .now, dayBoundary: dayBoundary)
    }
}

private struct WeeklyTrackerReviewDetail: View {
    let review: WeeklyReview.TrackerReview
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section("Elapsed time") {
                if review.status.isScheduled {
                    LabeledContent("Scheduled start") {
                        Text(review.tracker.startedAt, format: .dateTime.month().day().hour().minute())
                    }
                } else {
                    LabeledContent("Current", value: weeklyDuration(review.status.duration, locale: locale))
                }
                if let best = review.previousBest, let end = review.previousBestEnd {
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent("Previous best", value: weeklyDuration(best, locale: locale))
                        Text("Ended \(end.formatted(date: .abbreviated, time: .shortened))")
                            .font(.footnote)
                            .foregroundStyle(Color.keptForegroundSecondary)
                    }
                } else {
                    Text("No previous best yet")
                        .foregroundStyle(Color.keptForegroundSecondary)
                }
            }
            .listRowBackground(Color.keptBackgroundSecondary)

            Section("Resets this week") {
                if review.resetsThisWeek.isEmpty {
                    Text("No resets recorded this week.")
                        .foregroundStyle(Color.keptForegroundSecondary)
                }
                ForEach(review.resetsThisWeek.reversed()) { reset in
                    Text(reset.date, format: .dateTime.weekday(.wide).month(.abbreviated).day().hour().minute())
                }
            }
            .listRowBackground(Color.keptBackgroundSecondary)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.keptBackground.ignoresSafeArea())
        .navigationTitle(review.tracker.name)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("weeklyReview.trackerDetail")
    }
}

private func weeklyDuration(_ elapsed: ElapsedDuration, locale: Locale) -> String {
    guard elapsed.totalSeconds >= 60 else { return String(localized: "Less than a minute") }
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = locale
    calendar.timeZone = .gmt
    let formatter = DateComponentsFormatter()
    formatter.calendar = calendar
    formatter.allowedUnits = [.day, .hour, .minute]
    formatter.unitsStyle = .abbreviated
    return formatter.string(from: TimeInterval(elapsed.totalSeconds)) ?? String(elapsed.totalSeconds)
}
