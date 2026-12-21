import SwiftUI
import UIKit

public extension Color {
    internal init(role: AppPalette.Role, light: UIColor, dark: UIColor) {
        self = Color(UIColor { trait in
            let isDark = trait.userInterfaceStyle == .dark
            return AppPalette.color(role, theme: trait[HabitThemeTrait.self], dark: isDark)
                ?? (isDark ? dark : light)
        })
    }


    /// Explicit palette for previews and controls that resolve outside the
    /// window's trait hierarchy. Display mode remains dynamic.
    func inPalette(_ theme: HabitTheme) -> Color {
        Color(UIColor { traits in
            UIColor(self).resolvedColor(with: traits.modifyingTraits {
                $0[HabitThemeTrait.self] = theme.current
            })
        })
    }

    // MARK: - Paper (surfaces)
    static let keptPaper50  = Color(role: .paper50, light: rgb(0.984, 0.973, 0.949), dark: rgb(0.078, 0.075, 0.059))
    static let keptPaper100 = Color(role: .paper100, light: rgb(0.957, 0.937, 0.902), dark: rgb(0.110, 0.102, 0.086))
    static let keptPaper200 = Color(role: .paper200, light: rgb(0.914, 0.882, 0.824), dark: rgb(0.153, 0.141, 0.125))
    static let keptPaper300 = Color(role: .paper300, light: rgb(0.851, 0.808, 0.722), dark: rgb(0.227, 0.204, 0.173))

    // MARK: - Ink (text)
    static let keptInk900 = Color(role: .ink900, light: rgb(0.106, 0.102, 0.090), dark: rgb(0.957, 0.937, 0.902))
    static let keptInk700 = Color(role: .ink700, light: rgb(0.216, 0.204, 0.180), dark: rgb(0.867, 0.835, 0.773))
    static let keptInk500 = Color(role: .ink500, light: rgb(0.376, 0.357, 0.318), dark: rgb(0.663, 0.627, 0.576))
    static let keptInk300 = Color(role: .ink300, light: rgb(0.576, 0.537, 0.482), dark: rgb(0.467, 0.431, 0.376))
    static let keptInk100 = Color(role: .ink100, light: rgb(0.749, 0.710, 0.643), dark: rgb(0.306, 0.275, 0.224))

    // MARK: - Sage (brand accent)
    static let keptSage100 = Color(role: .sage100, light: rgb(0.878, 0.914, 0.886), dark: rgb(0.122, 0.165, 0.137))
    static let keptSage300 = Color(role: .sage300, light: rgb(0.647, 0.741, 0.682), dark: rgb(0.208, 0.349, 0.267))
    static let keptSage500 = Color(role: .sage500, light: rgb(0.341, 0.478, 0.400), dark: rgb(0.431, 0.584, 0.506))
    /// Primary brand accent. Replaces the system blue tint.
    static let keptSage    = Color(role: .sage, light: rgb(0.208, 0.349, 0.267), dark: rgb(0.620, 0.745, 0.663))
    static let keptSage900 = Color(role: .sage900, light: rgb(0.122, 0.227, 0.173), dark: rgb(0.769, 0.851, 0.796))

    // MARK: - Semantic aliases
    static let keptBackground          = keptPaper50
    static let keptBackgroundSecondary = keptPaper100
    static let keptHairline            = keptPaper200
    static let keptDivider             = keptPaper300
    static let keptForeground          = keptInk900
    static let keptForegroundSecondary = keptInk500
    static let keptForegroundTertiary  = keptInk300
    static let keptAccent              = keptSage
    static let keptAccentTint          = keptSage100

    /// Foreground paired with Elsepin's filled action. Original Kept palettes
    /// retain their own knockout color and continue to resolve through UIKit.
    static let studioOnAccent = Color(UIColor { trait in
        let dark = trait.userInterfaceStyle == .dark
        let hex: UInt32
        switch trait[HabitThemeTrait.self].current {
        case .glacier: hex = dark ? 0x10243D : 0xFFFFFF
        case .afterhours: hex = dark ? 0x271440 : 0xFFFFFF
        case .porcelain: hex = dark ? 0x20272A : 0xFFFFFF
        case .ion: hex = dark ? 0x182000 : 0xFFFFFF
        case .copper: hex = dark ? 0x321B0E : 0xFFFFFF
        case .bloom: hex = dark ? 0x35152A : 0xFFF9FB
        case .blueprint: hex = dark ? 0x10275C : 0xFFFFFF
        case .titanium: hex = dark ? 0x202731 : 0xFFFFFF
        case .sand: hex = dark ? 0x382110 : 0xFFFFFF
        default: return UIColor(Color.keptBackground).resolvedColor(with: trait)
        }
        return UIColor(red: CGFloat(hex >> 16) / 255,
                       green: CGFloat((hex >> 8) & 255) / 255,
                       blue: CGFloat(hex & 255) / 255, alpha: 1)
    })

    /// Tinted cards can be stronger than a heatmap's faintest scored cell.
    /// Keep unscheduled days quiet, with Kept's original treatment intact.
    static let keptCalendarEmpty = Color(UIColor { trait in
        let base: Color = trait[HabitThemeTrait.self].current == .kept
            ? .keptBackgroundSecondary : .keptBackground
        return UIColor(base).resolvedColor(with: trait)
    })
}

/// Corner radii. `card` is the default for habit rows and cells.
public enum KeptRadius {
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 8
    public static let card: CGFloat = 10
    public static let sheet: CGFloat = 14
    public static let hero: CGFloat = 20
}

/// 4pt baseline spacing — matches the web design system.
public enum KeptSpace {
    public static let s1: CGFloat = 4
    public static let s2: CGFloat = 8
    public static let s3: CGFloat = 12
    public static let s4: CGFloat = 16
    public static let s5: CGFloat = 20
    public static let s6: CGFloat = 24
    public static let s7: CGFloat = 32
    public static let s8: CGFloat = 40
}

/// Calm, ease-out motion. No springs, no bounces.
public enum KeptMotion {
    /// 200ms ease-out — default for toggles, progress rings, row fills.
    public static let base: Animation = .easeOut(duration: 0.20)
    /// 120ms ease-out — button presses, quick tap feedback.
    public static let fast: Animation = .easeOut(duration: 0.12)
    /// 320ms ease-out — ring fills, cross-screen transitions.
    public static let slow: Animation = .easeOut(duration: 0.32)
}

// MARK: - Private helpers

private func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
    UIColor(red: r, green: g, blue: b, alpha: 1)
}

extension Color {
    /// Dynamic color that resolves light vs. dark on every trait change.
    /// Module-internal so the habit palette can vend its derived
    /// colours the same way.
    init(light: UIColor, dark: UIColor) {
        self = Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }
}
