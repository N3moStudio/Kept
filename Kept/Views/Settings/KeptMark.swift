import SwiftUI

enum CalendarReference {
    static func date(_ now: Date) -> Date {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment["KEPT_STUDY"] != nil {
            let day = Int(environment["KEPT_DAY"] ?? "") ?? 19
            return Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9, minute: 41)) ?? now
        }
        #endif
        return now
    }
}

struct KeptMark: View {
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            let ink = Color(red: 0.055, green: 0.067, blue: 0.095)
            let mint = Color(red: 0.39, green: 0.91, blue: 0.72)
            let purple = Color(red: 0.74, green: 0.57, blue: 1)
            let blue = Color(red: 0.38, green: 0.69, blue: 1)
            func tile(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: Color) {
                context.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(color))
            }
            tile(0, 0, 100, 100, 0, ink)
            let colors = [purple, purple.opacity(0.38), purple, mint, mint, mint.opacity(0.3), blue.opacity(0.3), blue, blue]
            for i in colors.indices {
                tile(17 + CGFloat(i % 3) * 23, 17 + CGFloat(i / 3) * 23, 20, 20, 6, colors[i])
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.1), lineWidth: 0.8))
        .accessibilityHidden(true)
    }
}
