import SwiftUI
import AppKit

struct MenuBarView: View {
    @EnvironmentObject private var store: GoalStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(alignment: .leading, spacing: 14) {
            if let goal = store.goals.first {
                let progress = goal.progress(at: context.date)
                HStack(alignment: .center, spacing: 12) {
                    TimeVisual(progress: progress, style: .dial, accent: goal.accent, dotCount: 12, compact: true)
                        .frame(width: 50, height: 50)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(goal.title).font(.headline).lineLimit(1)
                        Text(progress.primaryText(at: context.date)).font(.subheadline).foregroundStyle(goal.accent.color)
                    }
                }
                TimeVisual(progress: progress, style: .line, accent: goal.accent, compact: true)
                    .frame(height: 18)
                Divider()
            }
            HStack {
                Label("Today", systemImage: "sun.max")
                Spacer()
                Text("\(GeneralTimeScope.today.progress(now: context.date).percent)% passed").monospacedDigit()
            }
            HStack {
                Label("This week", systemImage: "calendar")
                Spacer()
                Text("\(GeneralTimeScope.week.progress(now: context.date).percent)% passed").monospacedDigit()
            }
            Divider()
            Button("Quit Time Projector") { NSApplication.shared.terminate(nil) }
            }
            .padding(16)
            .frame(width: 290)
        }
    }
}

struct SettingsView: View {
    @AppStorage("timeProjector.launchAtLogin") private var launchAtLogin = false
    @AppStorage("timeProjector.reduceMotion") private var reduceMotion = false

    var body: some View {
        Form {
            Section("Appearance") {
                Toggle("Reduce visual motion", isOn: $reduceMotion)
            }
            Section("Energy") {
                LabeledContent("Refresh strategy", value: "Minute-level or lower")
                Text("The app does not use a continuous timer. Displays update only at the required precision.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 230)
        .padding()
    }
}
