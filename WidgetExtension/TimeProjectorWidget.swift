// Add this file to a macOS Widget Extension target in Xcode.
// Enable the same App Group in both targets and add Models.swift, Visuals.swift,
// and SharedConfig.swift to this extension target too.

import WidgetKit
import SwiftUI

struct ProjectorEntry: TimelineEntry {
    let date: Date
    let goal: Goal
}

struct ProjectorProvider: TimelineProvider {
    func placeholder(in context: Context) -> ProjectorEntry { .init(date: .now, goal: .preview) }
    func getSnapshot(in context: Context, completion: @escaping (ProjectorEntry) -> Void) {
        completion(.init(date: .now, goal: .preview))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ProjectorEntry>) -> Void) {
        let goal = loadGoal()
        let refresh: Date
        switch goal.granularity.component(for: goal.deadline.timeIntervalSince(goal.startsAt)) {
        case .minute: refresh = Calendar.current.date(byAdding: .minute, value: 1, to: .now)!
        case .hour: refresh = Calendar.current.date(byAdding: .hour, value: 1, to: .now)!
        default: refresh = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        }
        completion(Timeline(entries: [.init(date: .now, goal: goal)], policy: .after(refresh)))
    }

    private func loadGoal() -> Goal {
        guard let data = SharedConfig.defaults.data(forKey: SharedConfig.goalsKey),
              let goals = try? JSONDecoder().decode([Goal].self, from: data),
              let goal = goals.first else { return .preview }
        return goal
    }
}

struct TimeProjectorWidgetView: View {
    let entry: ProjectorEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let progress = entry.goal.progress(at: entry.date)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.goal.title).font(.headline).lineLimit(1)
                Spacer()
                Text("\(progress.percent)%").font(.caption.bold()).monospacedDigit()
            }
            TimeVisual(progress: progress, style: entry.goal.style, accent: entry.goal.accent,
                       dotCount: family == .systemSmall ? 24 : entry.goal.dotCount,
                       compact: family == .systemSmall)
                .frame(maxHeight: family == .systemSmall ? 76 : .infinity)
            Text(progress.primaryText(at: entry.date)).font(.caption).foregroundStyle(.secondary)
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}

@main
struct TimeProjectorWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TimeProjectorWidget", provider: ProjectorProvider()) { entry in
            TimeProjectorWidgetView(entry: entry)
        }
        .configurationDisplayName("Time Projector")
        .description("A goal, deadline, or everyday time view.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
    }
}
