import Foundation

/// SF Symbols available to both editors. Keep the original order for legacy records.
public enum HabitIcon {
    /// Fallback symbol for habits that haven't picked an icon (e.g. V1
    /// habits migrated to V2 without user interaction).
    public static let `default`: String = "circle"

    private static let original: [String] = [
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

    private static let trackerIcons = ["hand.raised.fill", "hourglass", "gamecontroller.fill", "wineglass.fill",
                                       "smoke.fill", "cart.fill", "lock.fill", "eye.fill", "bolt.fill", "cloud.fill"]
    fileprivate static let legacy = trackerIcons + original
    static let additional = [
        "figure.hiking", "figure.cooldown", "figure.pilates", "figure.strengthtraining.traditional",
        "soccerball", "basketball.fill", "tennisball.fill", "figure.dance", "shoeprints.fill",
        "waterbottle.fill", "mug.fill", "birthday.cake.fill", "takeoutbag.and.cup.and.straw.fill",
        "fish.fill", "flame", "allergens", "cross.case.fill", "brain.head.profile", "lungs.fill",
        "ear.fill", "mouth.fill", "bandage.fill", "shower.fill", "hands.sparkles.fill",
        "sunrise.fill", "alarm.fill", "zzz", "tree.fill", "mountain.2.fill", "dog.fill", "cat.fill",
        "pawprint.fill", "book.closed.fill", "graduationcap.fill", "text.book.closed.fill",
        "pencil.and.outline", "note.text", "pianokeys", "guitars.fill", "headphones", "film.fill",
        "tv.fill", "iphone.slash", "bubble.left.and.bubble.right.fill", "envelope.fill", "hammer.fill",
        "suitcase.fill", "banknote.fill", "creditcard.fill", "dollarsign.circle.fill", "bag.fill",
        "person.2.fill", "hand.thumbsup.fill", "washer.fill", "trash.fill", "car.fill", "train.side.front.car",
        "airplane", "clock.fill", "timer", "bell.slash.fill", "calendar", "checklist", "curlybraces"
    ]
    public static let curated = original + trackerIcons + additional

    // The first matching phrase wins. Match whole words so “read” cannot
    // suggest a book for “bread”. Names never leave the device.
    private static let rules: [(String, [String])] = [
        ("late night scrolling|night scrolling|doomscrolling|doom scrolling", ["moon.stars.fill", "iphone.slash", "bed.double.fill"]),
        ("nail biting|bite nails|biting nails|nails|skin picking", ["hand.raised.fill", "hands.sparkles.fill"]),
        ("walk the dog|walk dog|dog walk|dog|puppy", ["dog.fill", "pawprint.fill", "figure.walk"]),
        ("social media|screen time|scroll|scrolling|instagram|tiktok|reddit|phone|youtube", ["iphone.slash","bell.slash.fill","phone.fill"]),
        ("drink water|water|hydrate|hydration|glasses|bottles", ["drop.fill","waterbottle.fill"]),
        ("read|reading|books|book|pages|kindle|audiobook", ["book.fill","book.closed.fill","text.book.closed.fill"]),
        ("study|studying|learn|learning|class|school|homework|spanish|french", ["graduationcap.fill","text.book.closed.fill"]),
        ("meditate|meditation|mindfulness|breathe|breathing", ["figure.mind.and.body","leaf.fill","lungs.fill"]),
        ("yoga|stretch|stretching|pilates", ["figure.yoga","figure.pilates","figure.cooldown"]),
        ("gym|gymnastics|weights|lifting|lift|exercise|workout|work out|push ups|pushups", ["dumbbell.fill","figure.strengthtraining.traditional"]),
        ("run|running|jog|jogging|5k|marathon", ["figure.run","shoeprints.fill"]),
        ("walk|walking|steps|stroll", ["figure.walk","shoeprints.fill"]),
        ("hike|hiking", ["figure.hiking","mountain.2.fill"]),
        ("bike|biking|cycle|cycling|ride", ["bicycle"]),
        ("swim|swimming|pool", ["figure.pool.swim"]),
        ("soccer|football", ["soccerball"]), ("basketball",["basketball.fill"]), ("tennis",["tennisball.fill"]),
        ("coffee|caffeine|tea|espresso", ["cup.and.saucer.fill","mug.fill"]),
        ("smoke|smoking|vape|vaping|nicotine|cigarettes|cigarette|weed|vapes", ["smoke.fill","lungs.fill"]),
        ("alcohol|beer|wine|drinking|sober|sobriety", ["wineglass.fill","mug.fill"]),
        ("sugar|sweets|candy|cake|dessert|chocolate", ["birthday.cake.fill","takeoutbag.and.cup.and.straw.fill"]),
        ("takeout|soda|junk food|fast food", ["takeoutbag.and.cup.and.straw.fill"]),
        ("eat|eating|food|diet|meals|meal|breakfast|lunch|dinner|cook|cooking|snacking", ["fork.knife","carrot.fill"]),
        ("brush|teeth|floss|flossing", ["mouth.fill","sparkles"]),
        ("shower|skincare|skin care", ["shower.fill","hands.sparkles.fill"]),
        ("meds|medicine|medication|pills|vitamins|supplements", ["pills.fill","cross.case.fill"]),
        ("sleep|bed|bedtime|nap", ["bed.double.fill","moon.stars.fill","zzz"]),
        ("wake up|waking|sunrise|early", ["sunrise.fill","alarm.fill"]),
        ("write|writing|journal|journaling|diary|notes", ["pencil","note.text"]),
        ("draw|drawing|sketch|paint|painting|art", ["paintbrush.fill","pencil.and.outline"]),
        ("photos|photography|photo", ["camera.fill"]),
        ("piano",["pianokeys"]), ("guitar",["guitars.fill"]), ("music|sing|singing",["music.note","headphones"]),
        ("game|games|gaming|playstation|xbox",["gamecontroller.fill"]),
        ("tv|netflix|movie|movies",["tv.fill","film.fill"]),
        ("podcast|podcasts|listening",["headphones"]),
        ("spend|spending|shopping|shop|buying", ["cart.fill","bag.fill","creditcard.fill"]),
        ("save|saving|money|budget|gambling", ["banknote.fill","dollarsign.circle.fill"]),
        ("call|calls|facetime",["phone.fill","person.2.fill"]),
        ("code|coding|programming|development", ["curlybraces","laptopcomputer"]),
        ("work|focus|productivity",["laptopcomputer","timer","suitcase.fill"]),
        ("clean|cleaning|chores|tidy",["sparkles","house.fill"]), ("laundry",["washer.fill"]),
        ("garden|gardening|plants|outdoors",["tree.fill","leaf.fill"]), ("cat|kitten",["cat.fill","pawprint.fill"]),
        ("gratitude|grateful|kindness|family",["heart.fill","person.2.fill"])
    ]

    public static func displayName(_ symbol: String) -> String {
        symbol.replacingOccurrences(of: ".fill", with: "").replacingOccurrences(of: ".", with: " ").capitalized
    }

    public static func search(_ query: String, in symbols: [String]) -> [String] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return symbols }
        let related = Set(rules.filter { $0.0.localizedCaseInsensitiveContains(term) }.flatMap { $0.1 })
        return symbols.filter { related.contains($0) || displayName($0).localizedCaseInsensitiveContains(term) }
    }

    public static func suggestion(for name: String, excluding used: Set<String> = []) -> String? {
        let words = name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
        guard !words.isEmpty else { return nil }
        let phrase = " " + words + " "
        for (keys, options) in rules where keys.split(separator: "|").contains(where: { phrase.contains(" " + $0 + " ") }) {
            return options.first { !used.contains($0) }
        }
        return nil
    }
}

public extension TimeSinceTracker {
    static let symbols = HabitIcon.legacy + HabitIcon.additional

    /// Old backups contain no symbol. Derive one without changing the stored history.
    var displayIcon: String {
        if let icon, Self.symbols.contains(icon) || Self.numbered.contains(icon) { return icon }
        if name.localizedCaseInsensitiveContains("scroll") { return "moon.stars.fill" }
        if name.localizedCaseInsensitiveContains("nail") { return "hand.raised.fill" }
        let index = Int(id.uuid.0) % HabitIcon.legacy.count
        return HabitIcon.legacy[index]
    }

    private static let numbered = (1...50).map { "\($0).circle.fill" }

    static func suggestedIcon(excluding used: Set<String>) -> String {
        if let next = symbols.filter({ !used.contains($0) }).randomElement() { return next }
        return numbered.first { !used.contains($0) } ?? symbols.randomElement() ?? "hourglass"
    }
}
