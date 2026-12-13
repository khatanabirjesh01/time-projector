import Foundation

enum CounterDirection: String, Codable, CaseIterable, Identifiable {
    case passed
    case remaining

    var id: String { rawValue }
    var title: String { self == .passed ? "Time passed" : "Time remaining" }
    var shortTitle: String { self == .passed ? "passed" : "left" }
}

enum TimeGranularity: String, Codable, CaseIterable, Identifiable {
    case automatic
    case minute
    case hour
    case day
    case week

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    func component(for total: TimeInterval) -> Calendar.Component {
        if self != .automatic {
            return component
        }
        switch total {
        case ..<7_200: return .minute
        case ..<172_800: return .hour
        case ..<15_552_000: return .day
        default: return .weekOfYear
        }
    }

    var component: Calendar.Component {
        switch self {
        case .automatic, .day: return .day
        case .minute: return .minute
        case .hour: return .hour
        case .week: return .weekOfYear
        }
    }
}

enum VisualStyle: String, Codable, CaseIterable, Identifiable {
    case dots
    case line
    case dial
    case horizon
    case blocks

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .dots: return "circle.grid.3x3.fill"
        case .line: return "chart.bar.fill"
        case .dial: return "gauge.with.dots.needle.50percent"
        case .horizon: return "sun.horizon.fill"
        case .blocks: return "square.grid.3x3.fill"
        }
    }
}

enum Accent: String, Codable, CaseIterable, Identifiable {
    case violet, blue, mint, orange, pink

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

struct Goal: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var startsAt: Date
    var deadline: Date
    var direction: CounterDirection
    var granularity: TimeGranularity
    var style: VisualStyle
    var accent: Accent
    var dotCount: Int
    var createdAt: Date = .now

    static let preview = Goal(
        title: "Ship Time Projector",
        startsAt: .now.addingTimeInterval(-60 * 60 * 24 * 12),
        deadline: .now.addingTimeInterval(60 * 60 * 24 * 30),
        direction: .remaining,
        granularity: .day,
        style: .dots,
        accent: .violet,
        dotCount: 42
    )
}

struct ProgressSnapshot: Equatable {
    let elapsed: TimeInterval
    let total: TimeInterval
    let completedFraction: Double
    let displayFraction: Double
    let direction: CounterDirection
    let start: Date
    let end: Date
    let component: Calendar.Component

    var isComplete: Bool { completedFraction >= 1 }
    var percent: Int { Int((displayFraction * 100).rounded()) }

    var currentDate: Date {
        start.addingTimeInterval(total * completedFraction)
    }

    func primaryText(at date: Date = .now, calendar: Calendar = .current) -> String {
        if isComplete && direction == .remaining { return "Complete" }
        let remaining = max(0, end.timeIntervalSince(date))
        let passed = max(0, date.timeIntervalSince(start))
        let interval = direction == .remaining ? remaining : passed
        let value = calendar.dateComponents([component], from: date, to: direction == .remaining ? end : start).value(for: component) ?? 0
        let shown = direction == .remaining ? max(0, value) : max(0, -value)
        let unit: String
        switch component {
        case .minute: unit = shown == 1 ? "minute" : "minutes"
        case .hour: unit = shown == 1 ? "hour" : "hours"
        case .weekOfYear: unit = shown == 1 ? "week" : "weeks"
        default: unit = shown == 1 ? "day" : "days"
        }
        if interval < 1 && direction == .remaining { return "less than a minute left" }
        return "\(shown) \(unit) \(direction.shortTitle)"
    }
}

extension Goal {
    func progress(at date: Date = .now, calendar: Calendar = .current) -> ProgressSnapshot {
        let total = max(1, deadline.timeIntervalSince(startsAt))
        let elapsed = min(max(0, date.timeIntervalSince(startsAt)), total)
        let completed = elapsed / total
        return ProgressSnapshot(
            elapsed: elapsed,
            total: total,
            completedFraction: completed,
            displayFraction: direction == .passed ? completed : 1 - completed,
            direction: direction,
            start: startsAt,
            end: deadline,
            component: granularity.component(for: total)
        )
    }
}

enum GeneralTimeScope: String, CaseIterable, Identifiable {
    case today, week, year
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    func range(calendar: Calendar = .current, now: Date = .now) -> (Date, Date) {
        let component: Calendar.Component = switch self {
        case .today: .day
        case .week: .weekOfYear
        case .year: .year
        }
        let start = calendar.dateInterval(of: component, for: now)?.start ?? now
        let end = calendar.date(byAdding: component, value: 1, to: start) ?? now
        return (start, end)
    }

    func progress(direction: CounterDirection = .passed, now: Date = .now, calendar: Calendar = .current) -> ProgressSnapshot {
        let (start, end) = range(calendar: calendar, now: now)
        let total = end.timeIntervalSince(start)
        let completed = min(max(0, now.timeIntervalSince(start) / total), 1)
        return ProgressSnapshot(
            elapsed: now.timeIntervalSince(start), total: total,
            completedFraction: completed,
            displayFraction: direction == .passed ? completed : 1 - completed,
            direction: direction, start: start, end: end,
            component: self == .today ? .hour : .day
        )
    }
}
