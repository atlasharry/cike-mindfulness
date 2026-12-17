import Foundation

/// A manual Home Screen widget selection lasts only for the local period
/// in which it was made. No history, mood, or pinned activity is consulted.
struct WidgetInvitation: Codable, Equatable, Sendable {
    let practiceID: String
    let chosenAt: Date
    let timeZone: String

    func resolve(in catalog: PracticeCatalog, at date: Date, calendar: Calendar = .current) -> Practice? {
        guard date >= chosenAt, timeZone == calendar.timeZone.identifier,
              calendar.isDate(date, inSameDayAs: chosenAt),
              calendar.component(.hour, from: date) / 6 == calendar.component(.hour, from: chosenAt) / 6 else { return nil }
        return catalog.practice(id: practiceID)
    }

    static func next(after choice: WidgetInvitation?, in catalog: PracticeCatalog,
                     at date: Date, calendar: Calendar = .current) -> WidgetInvitation? {
        let options = catalog.readingOrder
        guard options.count > 1 else { return nil }
        let current = choice?.resolve(in: catalog, at: date, calendar: calendar) ?? catalog.suggested(at: date, calendar: calendar)
        guard let index = options.firstIndex(where: { $0.id == current.id }) else { return nil }
        return WidgetInvitation(practiceID: options[(index + 1) % options.count].id, chosenAt: date,
                                timeZone: calendar.timeZone.identifier)
    }
}
