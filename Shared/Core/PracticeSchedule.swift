import Foundation

public struct PracticeMoment: Sendable {
    public let date: Date
    public let practiceID: String
    public init(date: Date, practiceID: String) {
        self.date = date
        self.practiceID = practiceID
    }
}

public enum PracticeSchedule {
    /// The first civil period boundary strictly after `date`, without resolving practices.
    public static func nextBoundary(after date: Date, calendar: Calendar = .current) -> Date? {
        var next: Date?
        enumerateDates(from: date, days: 2, calendar: calendar) { candidate in
            guard candidate > date else { return true }
            next = candidate
            return false
        }
        return next
    }

    /// Includes the current civil day plus `days - 1` civil days. The initial entry covers now.
    public static func moments(from date: Date, days: Int = 3, catalog: PracticeCatalog, calendar: Calendar = .current) -> [PracticeMoment] {
        var moments = [PracticeMoment]()
        enumerateDates(from: date, days: days, calendar: calendar) { candidate in
            moments.append(PracticeMoment(date: candidate, practiceID: catalog.suggested(at: candidate, calendar: calendar).id))
            return true
        }
        return moments
    }

    /// Visits now followed by civil boundaries; returning false stops enumeration.
    private static func enumerateDates(from date: Date, days: Int, calendar: Calendar, _ visit: (Date) -> Bool) {
        guard days > 0, date.timeIntervalSinceReferenceDate.isFinite else { return }
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: days, to: start), end > date,
              visit(date) else { return }
        var previous = date
        var day = start
        while day < end {
            for hour in [0, 6, 12, 18] {
                guard let boundary = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day, matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward),
                      boundary > previous, boundary < end else { continue }
                guard visit(boundary) else { return }
                previous = boundary
            }
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day), nextDay > day else { break }
            day = nextDay
        }
    }
}
