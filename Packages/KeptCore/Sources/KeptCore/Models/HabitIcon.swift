import Foundation

/// A curated shortlist of SF Symbol names usable as habit glyphs. The
/// list is intentionally short (~30) to keep the picker scannable;
/// full SF Symbol search is deferred.
public enum HabitIcon {
    /// Fallback symbol for habits that haven't picked an icon (e.g. V1
    /// habits migrated to V2 without user interaction).
    public static let `default`: String = "circle"

    public static let curated: [String] = [
        // Movement
        "figure.walk",
        "figure.run",
        "dumbbell.fill",
        "figure.yoga",
        "bicycle",
        "figure.pool.swim",

        // Mind + body
        "figure.mind.and.body",
        "leaf.fill",
        "moon.stars.fill",
        "bed.double.fill",

        // Nutrition + hydration
        "drop.fill",
        "cup.and.saucer.fill",
        "fork.knife",
        "carrot.fill",

        // Learning + creative
        "book.fill",
        "pencil",
        "music.note",
        "paintbrush.fill",
        "camera.fill",

        // Health + wellbeing
        "heart.fill",
        "pills.fill",

        // Daily rhythms
        "sun.max.fill",
        "flame.fill",
        "sparkles",
        "star.fill",
        "checkmark.circle.fill",
        "target",

        // Work + home
        "laptopcomputer",
        "phone.fill",
        "house.fill",
    ]
}

public extension TimeSinceTracker {
    static let symbols = ["hand.raised.fill", "hourglass", "gamecontroller.fill", "wineglass.fill",
                          "smoke.fill", "cart.fill", "lock.fill", "eye.fill", "bolt.fill", "cloud.fill"] + HabitIcon.curated

    /// Old backups contain no symbol. Derive one without changing the stored history.
    var displayIcon: String {
        if let icon, Self.symbols.contains(icon) || Self.numbered.contains(icon) { return icon }
        if name.localizedCaseInsensitiveContains("scroll") { return "moon.stars.fill" }
        if name.localizedCaseInsensitiveContains("nail") { return "hand.raised.fill" }
        let index = Int(id.uuid.0) % Self.symbols.count
        return Self.symbols[index]
    }

    private static let numbered = (1...50).map { "\($0).circle.fill" }

    static func suggestedIcon(excluding used: Set<String>) -> String {
        if let next = symbols.filter({ !used.contains($0) }).randomElement() { return next }
        return numbered.first { !used.contains($0) } ?? symbols.randomElement() ?? "hourglass"
    }
}
