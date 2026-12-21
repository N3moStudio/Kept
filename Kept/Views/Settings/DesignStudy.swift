import SwiftUI
import KeptCore

// Separate presentation study on this simulator-only branch. The selected
// theme can change independently of the navigation and week layout.
enum DesignStudy: String {
    case grid, rings, days, comparison
    static var current: Self {
        Self(rawValue: ProcessInfo.processInfo.environment["KEPT_STUDY"] ?? "") ?? .grid
    }

    // Preserve earlier comparison screens when their original studies are requested.
    static var splitDates: Bool {
        let study = ProcessInfo.processInfo.environment["KEPT_STUDY"] ?? "split"
        return study.hasPrefix("split")
    }
    static var week: Self { splitDates ? .comparison : current }

    static var sampleDate: Date {
        guard ProcessInfo.processInfo.environment["KEPT_STUDY"] != nil else { return .now }
        return Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: Int(ProcessInfo.processInfo.environment["KEPT_DAY"] ?? "") ?? 19, hour: 9, minute: 41)) ?? .now
    }
    static func trackerIcon(_ name: String) -> String {
        name.localizedCaseInsensitiveContains("scroll") ? "moon.stars.fill" : "hand.raised.fill"
    }
}

struct StudyIcon: View {
    let style: DesignStudy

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
            func stroke(_ points: [CGPoint], width: CGFloat, color: Color) {
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            tile(0, 0, 100, 100, 0, ink)
            switch style {
            case .grid:
                for i in 0..<9 {
                    let color: Color = [purple, purple.opacity(0.38), purple, mint, mint, mint.opacity(0.3), blue.opacity(0.3), blue, blue][i]
                    tile(17 + CGFloat(i % 3) * 23, 17 + CGFloat(i / 3) * 23, 20, 20, 6, color)
                }
            case .rings:
                for i in 0..<3 {
                    var ring = Path()
                    ring.addArc(center: CGPoint(x: 50, y: 50), radius: CGFloat(34 - i * 12),
                                startAngle: .degrees(-90), endAngle: .degrees(Double(225 - i * 50)), clockwise: false)
                    context.stroke(ring, with: .color([blue, mint, purple][i]), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                }
            case .days:
                tile(0, 0, 100, 100, 0, Color(red: 0.25, green: 0.17, blue: 0.47))
                for i in 0..<3 {
                    let x = CGFloat(17 + 23 * i)
                    let y = CGFloat(43 - 12 * i)
                    tile(x, y, 18, 81 - y, 9, [purple, Color(red: 0.87, green: 0.77, blue: 1), .white][i])
                }
            case .comparison:
                let peach = Color(red: 1, green: 0.58, blue: 0.45)
                tile(0, 0, 100, 100, 0, Color(red: 0.24, green: 0.10, blue: 0.11))
                stroke([CGPoint(x: 26, y: 50), CGPoint(x: 43, y: 68), CGPoint(x: 75, y: 31)], width: 16, color: peach)
                stroke([CGPoint(x: 26, y: 50), CGPoint(x: 43, y: 68)], width: 16, color: Color(red: 1, green: 0.87, blue: 0.70))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.1), lineWidth: 0.8))
        .accessibilityHidden(true)
    }
}
