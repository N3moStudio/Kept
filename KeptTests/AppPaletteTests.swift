import SwiftUI
import UIKit
import Testing
import KeptCore

@MainActor
struct AppPaletteTests {
    @Test func darkCardsMatchTheOriginalTodayCapture() {
        // Sampled from solid areas in the original 1206 × 2622 simulator PNG.
        let swatches: [(Color, [Int])] = [
            (.keptBackground, [20, 19, 15]),
            (.keptBackgroundSecondary, [28, 26, 22]),
            (HabitColor.purple.color(in: .kept), [179, 134, 228]),
            (HabitColor.mint.color(in: .kept), [81, 180, 141]),
            (HabitColor.blue.color(in: .kept), [97, 163, 230])
        ]
        for (color, expected) in swatches {
            let channels = rgba(color, .kept, true)
            let bytes = channels.prefix(3).map { Int(($0 * 255).rounded()) }
            #expect(bytes == expected)
            #expect(channels[3] == 1)
        }
        let choices = Set(HabitColor.allCases.map { rgba($0.color(in: .kept), .kept, true) })
        #expect(choices.count == 8)
    }

    @Test func distinctPalettesResolveInBothAppearances() {
        #expect(HabitTheme.selectable == [.kept, .tide, .iris, .ember,
        .porcelain, .sand, .glacier, .afterhours, .ion, .copper, .bloom, .blueprint, .titanium])
        for dark in [false, true] {
            let backgrounds = HabitTheme.selectable.map { rgba(.keptBackground, $0, dark) }
            let accents = HabitTheme.selectable.map { rgba(.keptAccent, $0, dark) }
            #expect(Set(backgrounds).count == HabitTheme.selectable.count)
            #expect(Set(accents).count == HabitTheme.selectable.count)
            for theme in HabitTheme.selectable {
                for surface in [Color.keptBackground, .keptBackgroundSecondary] {
                    for text in [Color.keptForeground, .keptForegroundSecondary, .keptAccent] {
                        let a = luminance(rgba(text, theme, dark))
                        let b = luminance(rgba(surface, theme, dark))
                        #expect((max(a, b) + 0.05) / (min(a, b) + 0.05) >= 4.5,
                                "Readable text in \(theme), dark: \(dark)")
                    }
                }
            }
        }
    }

    @Test func additionalThemesKeepEveryHabitSlotAndReadableButtonText() {
        for dark in [false, true] {
            for theme in HabitTheme.selectable {
                let label = luminance(rgba(.studioOnAccent, theme, dark))
                let fill = luminance(rgba(.keptAccent, theme, dark))
                #expect((max(label, fill) + 0.05) / (min(label, fill) + 0.05) >= 4.5)
            }
            for theme in HabitTheme.selectable.dropFirst(4) {
                for slot in HabitColor.allCases {
                    #expect(rgba(slot.color(in: theme), theme, dark) == rgba(slot.color(in: .kept), .kept, dark))
                }
            }
        }
    }

    @Test func retiredChoicesRemainDecodableWithoutRewritingStorage() throws {
        let name = "palette-compatibility.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        for legacy in ["classic", "vivid", "muted", "autumn", "monochromeSage"] {
            defaults.set(legacy, forKey: HabitThemeDefaults.key)
            #expect(HabitThemeDefaults.renderedTheme(in: defaults) == .kept)
            #expect(defaults.string(forKey: HabitThemeDefaults.key) == legacy)
            #expect(HabitTheme(rawValue: legacy) != nil)
        }
    }

    @Test func unscheduledCalendarCellsStayQuieterThanScoredCells() {
        for theme in HabitTheme.selectable {
            for dark in [false, true] {
                let empty = lightness(rgba(.keptCalendarEmpty, theme, dark))
                for color in HabitColor.allCases {
                    let scored = lightness(rgba(color.tint(.tileLight, in: theme), theme, dark))
                    #expect(dark ? empty < scored : empty > scored,
                            "Unscheduled day should be quiet: \(theme), \(color), dark: \(dark)")
                }
            }
        }
    }

    private func lightness(_ rgba: [Double]) -> Double {
        Oklab(srgbRed: rgba[0], green: rgba[1], blue: rgba[2]).l
    }

    private func rgba(_ color: Color, _ theme: HabitTheme, _ dark: Bool) -> [Double] {
        let traits = UITraitCollection { traits in
            traits.userInterfaceStyle = dark ? .dark : .light
            traits[HabitThemeTrait.self] = theme
        }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [Double(r), Double(g), Double(b), Double(a)]
    }

    private func luminance(_ rgba: [Double]) -> Double {
        let linear = rgba.prefix(3).map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return linear[0] * 0.2126 + linear[1] * 0.7152 + linear[2] * 0.0722
    }
}
