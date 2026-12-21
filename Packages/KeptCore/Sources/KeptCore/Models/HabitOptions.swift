import Foundation

/// Inclusive civil dates. A trip stays on the dates picked even across time zones and DST.
public struct HabitVacation: Hashable, Codable, Sendable {
    private let startDay: Int
    private let endDay: Int

    public init(start: Date, end: Date, calendar: Calendar) {
        startDay = Self.key(start, calendar)
        endDay = max(startDay, Self.key(end, calendar))
    }

    private static func key(_ date: Date, _ calendar: Calendar) -> Int {
        var civil = Calendar(identifier: .gregorian)
        civil.timeZone = calendar.timeZone
        let parts = civil.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    private static func date(_ day: Int, _ calendar: Calendar) -> Date? {
        guard (10101...99991231).contains(day) else { return nil }
        var civil = Calendar(identifier: .gregorian)
        civil.timeZone = calendar.timeZone
        return civil.date(from: DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100))
    }

    public func startDate(calendar: Calendar) -> Date? { Self.date(startDay, calendar) }

    public func endDate(calendar: Calendar) -> Date? { Self.date(endDay, calendar) }

    public func contains(_ day: Date, calendar: Calendar) -> Bool {
        (startDay...endDay).contains(Self.key(day, calendar))
    }

    fileprivate func endingBefore(_ day: Date, calendar: Calendar) -> Self? {
        guard let start = Self.date(startDay, calendar),
              let end = calendar.date(byAdding: .day, value: -1, to: day),
              Self.key(end, calendar) >= startDay else { return nil }
        return Self(start: start, end: end, calendar: calendar)
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        startDay = try values.decode(Int.self, forKey: .startDay)
        endDay = try values.decode(Int.self, forKey: .endDay)
        let calendar = Calendar(identifier: .gregorian)
        guard startDay <= endDay,
              let start = Self.date(startDay, calendar), Self.key(start, calendar) == startDay,
              let end = Self.date(endDay, calendar), Self.key(end, calendar) == endDay else {
            throw DecodingError.dataCorruptedError(forKey: .endDay, in: values, debugDescription: "Invalid vacation dates")
        }
    }
}

public struct HabitOptions: Hashable, Codable, Sendable {
    public static let unitLimit = 24
    public private(set) var unit: String?
    public var vacations: [HabitVacation]

    public init(unit: String? = nil, vacations: [HabitVacation] = []) {
        self.vacations = vacations
        setUnit(unit)
    }

    public mutating func setUnit(_ value: String?) {
        let line = (value ?? "").components(separatedBy: .controlCharacters).joined(separator: " ")
        let text = line.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        unit = text.isEmpty ? nil : String(text.prefix(Self.unitLimit))
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(unit: try values.decodeIfPresent(String.self, forKey: .unit),
                  vacations: try values.decodeIfPresent([HabitVacation].self, forKey: .vacations) ?? [])
    }

    public mutating func resume(on day: Date, calendar: Calendar) {
        vacations = vacations.compactMap { trip in
            trip.contains(day, calendar: calendar) ? trip.endingBefore(day, calendar: calendar) : trip
        }
    }
}

public extension Habit {
    var counterUnit: String? {
        guard case .counter = type else { return nil }
        return options.unit
    }

    func isOnVacation(on day: Date, calendar: Calendar) -> Bool {
        options.vacations.contains { $0.contains(day, calendar: calendar) }
    }
}
