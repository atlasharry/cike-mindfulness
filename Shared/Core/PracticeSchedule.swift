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
    /// Includes the current civil day plus `days - 1` civil days. The initial entry covers now.
    public static func moments(from date: Date, days: Int = 3, catalog: PracticeCatalog, calendar: Calendar = .current) -> [PracticeMoment] {
        guard days > 0, date.timeIntervalSinceReferenceDate.isFinite else { return [] }
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: days, to: start), end > date else { return [] }
        var moments = [PracticeMoment(date: date, practiceID: catalog.suggested(at: date, calendar: calendar).id)]
        var day = start
        while day < end {
            for hour in [0, 6, 12, 18] {
                guard let boundary = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day, matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward),
                      (boundary > date), (boundary < end),
                      (boundary > (moments.last?.date ?? date)) else { continue }
                moments.append(PracticeMoment(date: boundary, practiceID: catalog.suggested(at: boundary, calendar: calendar).id))
            }
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day), nextDay > day else { break }
            day = nextDay
        }
        return moments
    }
}
