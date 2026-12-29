import SwiftUI
import KeptCore

/// The two entry points share the same all-time history. Only the current
/// marker and comparison need to advance while the view is open.
struct ResetComparison: View {
    let tracker: TimeSinceTracker
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.habitTheme) private var theme
    @Environment(\.locale) private var locale

    var body: some View {
        let now = Date.now
        let history = ResetIntervals(tracker, asOf: now)
        VStack(alignment: .leading, spacing: 12) {
            Text("Between resets").font(.headline)
            if let start = history.latest, let average = history.average,
               let shortest = history.shortest, let longest = history.longest {
                TimelineView(.everyMinute) { tick in
                    let current = max(0, tick.date.timeIntervalSince(start))
                    let ceiling = max(current, longest)
                    let color = tracker.color.color(in: theme)
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(headline(current, average: average, longest: longest, count: history.gaps.count))
                                .font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                            if history.gaps.count > 1 {
                                let count = history.shorterCount(than: current)
                                Text("Longer than \(count) of \(history.gaps.count) past gaps")
                                    .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
                            }
                        }.accessibilityElement(children: .combine)
                        metric("So far", value: current, ceiling: ceiling, tint: color)
                        if history.gaps.count == 1 {
                            metric("Last gap", value: average, ceiling: ceiling, tint: .keptAccent)
                            Text("One complete gap so far. Your range appears after the next reset.")
                                .font(.footnote).foregroundStyle(Color.keptForegroundSecondary)
                        } else {
                            metric("Average", value: average, ceiling: ceiling, tint: .keptAccent)
                            Divider()
                            let layout = typeSize >= .xxLarge
                                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                                : AnyLayout(HStackLayout(spacing: 12))
                            layout {
                                limit("Shortest", value: shortest)
                                limit("Longest", value: longest)
                            }
                        }
                    }
                }
            } else {
                Text(history.latest == nil
                    ? "After two resets, you’ll see how much time passed between them."
                    : "Your next reset completes the first gap.")
                    .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(Color.keptForeground)
        .padding(.vertical, 6)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tracker.comparison")
    }

    private func headline(_ current: TimeInterval, average: TimeInterval, longest: TimeInterval, count: Int) -> String {
        let difference = current - average
        if count > 1 && current > longest { return String(localized: "Your longest gap yet") }
        if abs(difference) < 60 {
            return count > 1 ? String(localized: "Close to your average") : String(localized: "Close to your last gap")
        }
        let amount = duration(abs(difference))
        if count == 1 {
            return difference > 0 ? String(localized: "\(amount) longer than last time") : String(localized: "\(amount) to match last time")
        }
        return difference > 0 ? String(localized: "\(amount) above average") : String(localized: "\(amount) to reach your average")
    }

    private func duration(_ value: TimeInterval) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = locale
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = value >= 60 ? [.day, .hour, .minute] : [.second]
        formatter.maximumUnitCount = 2
        return formatter.string(from: value.rounded(.down)) ?? "—"
    }

    private func metric(_ title: LocalizedStringKey, value: TimeInterval, ceiling: TimeInterval, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent { Text(duration(value)).fontWeight(.semibold).monospacedDigit() }
                label: { Text(title) }
            ProgressView(value: min(1, value / ceiling)).tint(tint).accessibilityHidden(true)
        }.font(.subheadline).accessibilityElement(children: .combine)
    }

    private func limit(_ label: LocalizedStringKey, value: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
            Text(duration(value)).font(.headline).monospacedDigit()
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
}
