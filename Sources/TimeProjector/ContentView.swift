import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: GoalStore
    @State private var selectedGoalID: Goal.ID?
    @State private var showingEditor = false
    @State private var editingGoal: Goal?
    @State private var selectedScope: GeneralTimeScope = .today

    private var selectedGoal: Goal? {
        if let selectedGoalID, let goal = store.goals.first(where: { $0.id == selectedGoalID }) { return goal }
        return store.goals.first
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedGoalID) {
                Section("Your timers") {
                    ForEach(store.goals) { goal in
                        GoalRow(goal: goal)
                            .tag(goal.id)
                            .contextMenu {
                                Button("Edit") { editingGoal = goal; showingEditor = true }
                                Button("Delete", role: .destructive) { store.remove(id: goal.id) }
                            }
                    }
                }
            }
            .navigationTitle("Time Projector")
            .toolbar {
                Button { editingGoal = nil; showingEditor = true } label: {
                    Label("New timer", systemImage: "plus")
                }
            }
            .frame(minWidth: 220)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let goal = selectedGoal {
                        GoalDetail(goal: goal, onEdit: { editingGoal = goal; showingEditor = true })
                    } else {
                        ContentUnavailableView("No timers yet", systemImage: "timer", description: Text("Create a timer for a goal or deadline."))
                    }
                    GeneralTimeSection(selectedScope: $selectedScope)
                }
                .padding(28)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .sheet(isPresented: $showingEditor) {
            GoalEditor(goal: editingGoal) { goal in
                if store.goals.contains(where: { $0.id == goal.id }) { store.update(goal) } else { store.add(goal) }
                selectedGoalID = goal.id
            }
        }
    }
}

private struct GoalRow: View {
    let goal: Goal

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let progress = goal.progress(at: context.date)
            HStack(spacing: 10) {
                TimeVisual(progress: progress, style: .dial, accent: goal.accent, dotCount: 12, compact: true)
                    .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title).lineLimit(1)
                    Text(progress.primaryText(at: context.date)).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct GoalDetail: View {
    let goal: Goal
    let onEdit: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let progress = goal.progress(at: context.date)
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(goal.title).font(.system(size: 34, weight: .bold, design: .rounded))
                        HStack(spacing: 8) {
                            Text(progress.primaryText(at: context.date)).font(.title3.weight(.semibold)).foregroundStyle(goal.accent.color)
                            UrgencyPill(progress: progress)
                        }
                    }
                    Spacer()
                    Button("Edit", action: onEdit)
                }

                TimeVisual(progress: progress, style: goal.style, accent: goal.accent, dotCount: goal.dotCount)
                    .frame(height: goal.style == .line ? 60 : 230)
                    .padding(22)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))

                HStack(spacing: 30) {
                    Stat(label: goal.direction == .passed ? "Completed" : "Remaining", value: "\(progress.percent)%")
                    Stat(label: "Starts", value: goal.startsAt.formatted(date: .abbreviated, time: .shortened))
                    Stat(label: "Deadline", value: goal.deadline.formatted(date: .abbreviated, time: .shortened))
                    Stat(label: "Display", value: "\(goal.granularity.title) · \(goal.direction.title)")
                }
            }
        }
    }
}

private struct Stat: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.medium)).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct GeneralTimeSection: View {
    @Binding var selectedScope: GeneralTimeScope
    @State private var direction: CounterDirection = .passed
    @State private var style: VisualStyle = .dots

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let progress = selectedScope.progress(direction: direction, now: context.date)
            VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading) {
                    Text("The rhythm around you").font(.title2.bold())
                    Text("Today, this week, and this year—seen your way.").foregroundStyle(.secondary)
                }
                Spacer()
                Picker("Scope", selection: $selectedScope) {
                    ForEach(GeneralTimeScope.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
            }
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(progress.percent)% \(direction.shortTitle)").font(.title3.bold())
                    Text(selectedScope.title).foregroundStyle(.secondary)
                }
                TimeVisual(progress: progress, style: style, accent: .blue, dotCount: 60, compact: true)
                    .frame(maxWidth: .infinity, minHeight: 52, maxHeight: 76)
                Picker("Direction", selection: $direction) { ForEach(CounterDirection.allCases) { Text($0.title).tag($0) } }
                    .labelsHidden().frame(width: 125)
                Picker("Visual", selection: $style) { ForEach(VisualStyle.allCases) { Text($0.title).tag($0) } }
                    .labelsHidden().frame(width: 100)
            }
            .padding(18)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }
}
