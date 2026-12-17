import Foundation
import Observation

/// One uninterrupted active period. Dates place it on a calendar, but its
/// duration is measured against monotonic time, never the wall clock.
struct ActiveSpan: Codable, Equatable, Sendable {
    let start: Date
    let seconds: TimeInterval
    var end: Date { start.addingTimeInterval(seconds) }

    func inside(_ window: DateInterval) -> ActiveSpan? {
        let first = max(start, window.start)
        let last = min(end, window.end)
        guard first < last else { return nil }
        return ActiveSpan(start: first, seconds: last.timeIntervalSince(first))
    }
}

struct JournalVisit: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let practiceID: String?
    let occasionID: String?
    var soundID: String?
    var spans: [ActiveSpan]
    var isSit: Bool { practiceID == nil }
    var started: Date { spans.first?.start ?? .distantPast }
    var sound: Ambience? { soundID.flatMap(Ambience.init(rawValue:)) }
    var occasion: Occasion? { occasionID.flatMap(Occasion.init(rawValue:)) }
    var duration: Double { spans.reduce(0) { $0 + $1.seconds } }

    func clipped(to interval: DateInterval) -> Self? {
        let matches = spans.compactMap { $0.inside(interval) }
        guard !matches.isEmpty else { return nil }
        return .init(id: id, practiceID: practiceID, occasionID: occasionID, soundID: soundID, spans: matches)
    }

    func title(in catalog: PracticeCatalog) -> String {
        if let practiceID { return catalog.routablePractice(id: practiceID)?.title ?? "练习暂时不可用" }
        return sound?.title ?? "安静坐一会儿"
    }

    var label: String { isSit ? "静坐" : (occasion?.title ?? "练习") }
}

struct TimeBreakdown: Equatable, Sendable {
    var practice = 0.0
    var sit = 0.0
    var seconds: Double { practice + sit }
    mutating func add(_ value: TimeInterval, isSit: Bool) {
        if isSit { sit += value } else { practice += value }
    }
}

enum JournalScale: String, CaseIterable {
    case day = "日", week = "周", month = "月"
    var component: Calendar.Component {
        switch self { case .day: .day; case .week: .weekOfYear; case .month: .month }
    }
}

/// A selection is half-open. Split overnight stays on calendar boundaries
/// rather than attributing an entire visit to its start day.
struct JournalReport {
    let calendar: Calendar
    let range: DateInterval
    let scale: JournalScale
    let visits: [JournalVisit]
    let bins: [TimeBreakdown]
    let days: [Date]
    let total: TimeBreakdown
    let hourly: [TimeBreakdown]
    let heat: [[TimeBreakdown]]
    let rawStarts: [UUID: Date]

    init(_ all: [JournalVisit], around date: Date, scale: JournalScale, calendar: Calendar = .current) {
        var cal = calendar
        cal.firstWeekday = 2
        self.calendar = cal
        self.scale = scale
        let window = cal.dateInterval(of: scale.component, for: date) ?? DateInterval(start: date, duration: 86400)
        range = window
        let active = all.compactMap { $0.clipped(to: window) }.sorted { $0.started > $1.started }
        visits = active
        rawStarts = Dictionary(all.map { ($0.id, $0.started) }, uniquingKeysWith: min)
        var dates = [Date]()
        var cursor = window.start
        while cursor < window.end, dates.count < 32 {
            dates.append(cursor)
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor), next > cursor else { break }
            cursor = next
        }
        days = dates
        var result = Array(repeating: TimeBreakdown(), count: scale == .day ? 24 : dates.count)
        var byHour = Array(repeating: TimeBreakdown(), count: 24)
        var grid = Array(repeating: Array(repeating: TimeBreakdown(), count: 6), count: 7)
        var sum = TimeBreakdown()
        for visit in active {
            for span in visit.spans {
                var start = span.start
                while start < span.end {
                    let day = cal.dateComponents([.day], from: window.start, to: cal.startOfDay(for: start)).day ?? 0
                    let hour = cal.component(.hour, from: start)
                    let weekday = (cal.component(.weekday, from: start) + 5) % 7
                    let stop = min(span.end, cal.dateInterval(of: .hour, for: start)?.end ?? span.end)
                    guard stop > start else { break }
                    let length = stop.timeIntervalSince(start)
                    let bin = scale == .day ? hour : day
                    if result.indices.contains(bin) { result[bin].add(length, isSit: visit.isSit) }
                    byHour[hour].add(length, isSit: visit.isSit)
                    grid[weekday][hour / 4].add(length, isSit: visit.isSit)
                    sum.add(length, isSit: visit.isSit)
                    start = stop
                }
            }
        }
        total = sum
        bins = result
        hourly = byHour
        heat = grid
    }

    func hourVisits(_ hour: Int) -> [JournalVisit] {
        guard scale == .day, (0..<24).contains(hour) else { return [] }
        let cal = calendar
        var windows = [DateInterval]()
        var cursor = range.start
        while cursor < range.end, let interval = cal.dateInterval(of: .hour, for: cursor), interval.end > cursor {
            if cal.component(.hour, from: cursor) == hour { windows.append(interval) }
            cursor = interval.end
        }
        return visits.compactMap { v in
            var selected = v
            selected.spans = windows.flatMap { w in v.spans.compactMap { $0.inside(w) } }
            return selected.spans.isEmpty ? nil : selected
        }
    }

    static func length(_ seconds: Double) -> String {
        let value = Int(max(0, seconds.rounded()))
        if value < 1 && seconds > 0 { return "不到 1 秒" }
        if value < 60 { return "\(value) 秒" }
        let h = value / 3600
        let m = (value % 3600) / 60
        let s = value % 60
        if h == 0 && s == 0 { return "\(m) 分钟" }
        return [h > 0 ? "\(h) 小时" : nil, m > 0 ? "\(m) 分" : nil, s > 0 ? "\(s) 秒" : nil]
            .compactMap { $0 }.joined(separator: " ")
    }
}

@MainActor @Observable
final class PracticeJournal {
    private struct Open {
        var visit: JournalVisit
        var since: Date
        var uptime: TimeInterval
        var limit: Double?
    }

    private(set) var visits: [JournalVisit] = []
    @ObservationIgnored private var open: Open?
    @ObservationIgnored private var checkpoint: Task<Void,Never>?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var shards: [Int: [JournalVisit]] = [:]
    private static let prefix = "com.local.cikemindfulness.journal.v1."

    init(defaults: UserDefaults) {
        self.defaults = defaults
        let decoder = JSONDecoder()
        for (name, data) in defaults.dictionaryRepresentation() where name.hasPrefix(Self.prefix) {
            guard let index = Int(name.dropFirst(Self.prefix.count)), let data = data as? Data,
                  let values = try? decoder.decode([JournalVisit].self, from: data) else { continue }
            shards[index] = values.filter { v in
                !v.spans.isEmpty && v.spans.allSatisfy { $0.seconds.isFinite && $0.seconds > 0 }
            }
        }
        visits = shards.values.flatMap { $0 }.sorted { $0.started > $1.started }
    }

    deinit { checkpoint?.cancel() }

    func begin(id: UUID, practiceID: String?, occasion: Occasion? = nil, sound: Ambience? = nil,
               limit: Double?, uptime: Double, date: Date = .now) {
        if open?.visit.id == id { return }
        if let previous = open { finish(previous.visit.id, uptime: uptime) }
        var visit = visits.first { $0.id == id } ?? JournalVisit(
            id: id, practiceID: practiceID, occasionID: occasion?.rawValue, soundID: sound?.rawValue, spans: [])
        if practiceID == nil { visit.soundID = sound?.rawValue }
        open = Open(visit: visit, since: date, uptime: uptime, limit: limit)
        checkpoint = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(30)) } catch { return }
                guard let self, self.open?.visit.id == id else { return }
                self.flush(at: ProcessInfo.processInfo.systemUptime)
            }
        }
    }

    func updateSound(_ sound: Ambience?, id: UUID) {
        if open?.visit.id == id { open?.visit.soundID = sound?.rawValue }
    }

    func finish(_ id: UUID? = nil, uptime: Double = ProcessInfo.processInfo.systemUptime) {
        guard let open, id == nil || id == open.visit.id else { return }
        checkpoint?.cancel()
        checkpoint = nil
        flush(at: uptime)
        self.open = nil
    }

    // Save a snapshot of the current interval; the next snapshot replaces it
    // without adding time twice. Small shards avoid rewriting years of data.
    private func flush(at uptime: Double) {
        guard let active = open else { return }
        let seconds = min(max(0, uptime - active.uptime), active.limit ?? .infinity)
        guard seconds > 0, seconds.isFinite else { return }
        var value = active.visit
        value.spans.append(ActiveSpan(start: active.since, seconds: seconds))
        if let index = visits.firstIndex(where: { $0.id == value.id }) {
            visits[index] = value
        } else {
            visits.insert(value, at: 0)
        }
        let k = shard(for: value)
        var bucket = shards[k] ?? []
        if let index = bucket.firstIndex(where: { $0.id == value.id }) {
            bucket[index] = value
        } else {
            bucket.append(value)
        }
        save(bucket, in: k)
    }

    private func shard(for visit: JournalVisit) -> Int {
        Int(floor(visit.started.timeIntervalSince1970 / (86400 * 7)))
    }

    private func save(_ bucket: [JournalVisit], in index: Int) {
        let key = Self.prefix + String(index)
        if bucket.isEmpty {
            defaults.removeObject(forKey: key)
            shards.removeValue(forKey: index)
        } else if let data = try? JSONEncoder().encode(bucket) {
            defaults.set(data, forKey: key)
            shards[index] = bucket
        }
    }

    func remove(_ id: UUID) {
        guard let visit = visits.first(where: { $0.id == id }) else { return }
        visits.removeAll { $0.id == id }
        let key = shard(for: visit)
        save(shards[key]?.filter { $0.id != id } ?? [], in: key)
    }

    func clear() {
        checkpoint?.cancel()
        checkpoint = nil
        open = nil
        visits.removeAll()
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(Self.prefix) {
            defaults.removeObject(forKey: key)
        }
        shards.removeAll()
    }
}
