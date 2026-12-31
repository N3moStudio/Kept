import SwiftData
import SwiftUI
import KeptCore

extension WeeklyReview {
    func dates(_ calendar: Calendar) -> [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: firstDay) }
    }
}

private extension WeeklyReview.HabitWeek {
    var met: Int { entries.filter { $0.status == .met }.count }
}

struct WeekEntryCard: View {
    let review: WeeklyReview
    @Environment(\.calendar) private var calendar
    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("This Week").font(.headline).foregroundStyle(Color.keptForeground)
                Text(review.firstDay, format: .dateTime.month(.abbreviated).day())
                    + Text(" – ") + Text(review.lastDay, format: .dateTime.month(.abbreviated).day())
            }
            .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
            Spacer(minLength: 1)
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(review.dates(calendar), id: \.self) { day in
                    let count = review.habits.filter { row in row.current.entries.contains { $0.day == day && $0.status == .met } }.count
                    Capsule().fill(Color.keptAccent.opacity(day == review.today ? 1 : 0.55))
                        .frame(width: 7, height: 4 + 30 * CGFloat(count) / CGFloat(max(6, review.habits.count)))
                }
            }
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Color.keptForegroundSecondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(Color.keptBackgroundSecondary, in: RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
    }
}

struct WeeklyReviewView: View {
    @Environment(\.studioSize) private var scale
    @Environment(\.dynamicTypeSize) private var typeSize
    private var gap: CGFloat { scale.metric(regular: 18, compact: 16, accessibility: typeSize.isAccessibilitySize) }
    private var stacked: Bool { typeSize >= .xxLarge }
    private var line: AnyLayout {
        stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.calendar) private var calendar
    @Environment(\.dayBoundary) private var dayBoundary
    @Environment(\.today) private var today
    @Environment(\.frequencyEvaluator) private var frequencyEvaluator
    @Environment(\.habitTheme) private var habitTheme
    @Environment(\.locale) private var locale
    @Query(sort: \HabitRecord.sortOrder) private var habitRecords: [HabitRecord]
    @Query(filter: #Predicate<TimeSinceRecord> { $0.archivedAt == nil }, sort: \TimeSinceRecord.startedAt) private var trackerRecords: [TimeSinceRecord]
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
                    VStack(alignment: .leading, spacing: gap) {
                        heading(review)
                        if review.habits.isEmpty {
                            Text("No habits in this review yet.").foregroundStyle(secondary)
                        } else {
                            comparison(review)
                        }
                        if !trackerRecords.isEmpty { trackers(review) }
                    }
                    .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 32)
                    .frame(maxWidth: 650)
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity)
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
        formatter.dateTemplate = "MMMMd"
        return formatter.string(from: review.firstDay, to: review.lastDay)
    }

    @ViewBuilder private func heading(_ review: WeeklyReview) -> some View {
        if review.firstDay == review.today {
            VStack(alignment: .leading, spacing: 8) {
                Text("A new week").font(.title2.weight(.semibold))
                Text("Your first comparison will be ready tomorrow.").font(.subheadline).foregroundStyle(secondary)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(gap)
                .background(surface, in: RoundedRectangle(cornerRadius: 20))
        } else {
            let current = review.habits.reduce(0) { $0 + $1.currentClosed.met }
            let previous = review.habits.reduce(0) { $0 + $1.previous.met }
            let yesterday = calendar.date(byAdding: .day, value: -1, to: review.today) ?? review.today
            VStack(alignment: .leading, spacing: 9) {
                Text(range(review)).font(.title.bold()).accessibilityAddTraits(.isHeader)
                Text("Goals met through \(yesterday, format: .dateTime.weekday(.wide))")
                    .font(.subheadline).foregroundStyle(secondary)
                line {
                    Text("\(current)").font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Text("vs. \(previous) last week").font(.subheadline).foregroundStyle(secondary)
                    if !stacked { Spacer(minLength: 0) }
                    let change = WeeklyReview.change(current: current, previous: previous)
                    Text(change).font(.headline).foregroundStyle(Color.keptAccent)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.keptAccent.opacity(0.12), in: Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
    }

    private func comparison(_ review: WeeklyReview) -> some View {
        let maxDays = max(1, review.dates(calendar).filter { $0 < today }.count)
        return VStack(alignment: .leading, spacing: gap - 4) {
            line {
                Text("Habit").font(.subheadline.weight(.medium)).foregroundStyle(secondary)
                if !stacked { Spacer() }
                if !stacked {
                    if review.firstDay == review.today {
                        Text("Today").foregroundStyle(Color.keptAccent)
                    } else {
                        Text("This week").frame(width: 63)
                        Text("Last week").foregroundStyle(secondary).frame(width: 63)
                    }
                }
            }.font(.caption.weight(.medium))
            ForEach(review.habits) { row in
                let pair = review.firstDay == review.today ? [row.current.met] : [row.currentClosed.met, row.previous.met]
                habitLink(row) {
                    if stacked {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 12) {
                                StudioIcon(symbol: row.habit.icon, color: row.habit.color.color(in: habitTheme))
                                Text(row.habit.name).font(.headline)
                            }
                            ForEach(pair.indices, id: \.self) { i in
                                let title = i == 0 ? (pair.count == 1 ? "Today" : "This week") : "Last week"
                                let color = i == 0 ? row.habit.color.color(in: habitTheme) : secondary.opacity(0.34)
                                Text("\(title) · \(pair[i])").font(.subheadline)
                                GeometryReader { proxy in
                                    Capsule().fill(color)
                                        .frame(width: proxy.size.width * CGFloat(pair[i]) / CGFloat(maxDays))
                                }.frame(height: 6)
                            }
                        }.padding(.vertical, 6)
                    } else {
                        HStack(spacing: 8) {
                            StudioIcon(symbol: row.habit.icon, color: row.habit.color.color(in: habitTheme))
                                .frame(width: 32, height: 32)
                                .background(row.habit.color.color(in: habitTheme).opacity(0.14), in: Circle())
                            VStack(alignment: .leading, spacing: 6) {
                                Text(row.habit.name).font(.subheadline.weight(.medium))
                                ForEach(pair.indices, id: \.self) { i in
                                    GeometryReader { proxy in
                                        Capsule().fill(i == 0 ? row.habit.color.color(in: habitTheme) : secondary.opacity(0.34))
                                            .frame(width: proxy.size.width * CGFloat(pair[i]) / CGFloat(maxDays))
                                    }.frame(height: 5)
                                }
                            }
                            Text("\(pair[0])").font(.headline).frame(width: 63)
                            if let prior = pair.dropFirst().first {
                                Text("\(prior)").font(.headline).foregroundStyle(secondary).frame(width: 63)
                            }
                        }
                    }
                }
            }
        }.padding(16).background(surface,in: RoundedRectangle(cornerRadius: 20))
    }

    private func habitLink<Content: View>(_ row: WeeklyReview.HabitReview, @ViewBuilder content: () -> Content) -> some View {
        NavigationLink { WeeklyHabitReviewDetail(review: row, today: today) } label: {
            content().frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(StudioPress()).accessibilityIdentifier("weeklyReview.habit.\(row.id)")
    }

    private func trackers(_ review: WeeklyReview) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Since last reset").font(.title3.bold())
            VStack(spacing: 0) {
                ForEach(ItemOrdering.trackers(trackerRecords.map(\.snapshot))) { tracker in
                    let color = tracker.color.color(in: habitTheme)
                    NavigationLink {
                        WeeklyTrackerReviewContent(tracker: tracker, week: review.week, dayBoundary: dayBoundary) {
                            WeeklyTrackerReviewDetail(review: $0)
                        }
                    } label: {
                        line {
                            StudioIcon(symbol: tracker.displayIcon, color: color)
                                .frame(width: 32,height: 32).background(color.opacity(0.12),in: RoundedRectangle(cornerRadius: 10))
                            Text(tracker.name).font(.subheadline.weight(.medium))
                            if !stacked { Spacer() }
                            TimelineView(.everyMinute) { tick in
                                let status = TimeSinceStatus(start: tracker.currentStart, now: tick.date)
                                VStack(alignment: stacked ? .leading : .trailing, spacing: 2) {
                                    if status.isScheduled {
                                        Text("Scheduled")
                                    } else {
                                        Text(weeklyDuration(status.duration, locale: locale))
                                        if tracker.resets.isEmpty {
                                            Text("Since start").font(.caption).foregroundStyle(secondary)
                                        }
                                    }
                                }.font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(color)
                            }
                            if !stacked { Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(secondary) }
                        }.frame(maxWidth: .infinity, minHeight: 57, alignment: .leading)
                            .contentShape(Rectangle())
                    }.buttonStyle(StudioPress()).accessibilityIdentifier("weeklyReview.tracker.\(tracker.id)")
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
    formatter.maximumUnitCount = 2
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
                    LabeledContent(review.tracker.resets.isEmpty ? "Since start" : "Since last reset", value: weeklyDuration(review.status.duration, locale: locale))
                }
                if review.tracker.resets.count < 2, let best = review.previousBest, let end = review.previousBestEnd {
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent("Start to first reset", value: weeklyDuration(best, locale: locale))
                        Text("Ended \(end.formatted(date: .abbreviated, time: .shortened))")
                            .font(.footnote)
                            .foregroundStyle(Color.keptForegroundSecondary)
                    }
                }
            }
            .listRowBackground(Color.keptBackgroundSecondary)

            if !review.status.isScheduled {
                Section { ResetComparison(tracker: review.tracker, now: review.asOf) }
                    .listRowBackground(Color.keptBackgroundSecondary)
            }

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
    formatter.maximumUnitCount = 2
    return formatter.string(from: TimeInterval(elapsed.totalSeconds)) ?? String(elapsed.totalSeconds)
}
