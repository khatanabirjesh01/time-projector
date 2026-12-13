import SwiftUI

struct GoalEditor: View {
    @Environment(\.dismiss) private var dismiss
    let existingGoal: Goal?
    let onSave: (Goal) -> Void

    @State private var title: String
    @State private var startsAt: Date
    @State private var deadline: Date
    @State private var direction: CounterDirection
    @State private var granularity: TimeGranularity
    @State private var style: VisualStyle
    @State private var accent: Accent
    @State private var dotCount: Int
    @State private var durationAmount: Int = 6
    @State private var durationUnit: EditorDurationUnit = .week

    init(goal: Goal?, onSave: @escaping (Goal) -> Void) {
        existingGoal = goal
        self.onSave = onSave
        _title = State(initialValue: goal?.title ?? "My deadline")
        _startsAt = State(initialValue: goal?.startsAt ?? .now)
        _deadline = State(initialValue: goal?.deadline ?? .now.addingTimeInterval(60 * 60 * 24 * 42))
        _direction = State(initialValue: goal?.direction ?? .remaining)
        _granularity = State(initialValue: goal?.granularity ?? .day)
        _style = State(initialValue: goal?.style ?? .dots)
        _accent = State(initialValue: goal?.accent ?? .violet)
        _dotCount = State(initialValue: goal?.dotCount ?? 42)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Timer") {
                    TextField("Name", text: $title)
                    DatePicker("Starts", selection: $startsAt)
                    DatePicker("Ends", selection: $deadline)
                    HStack {
                        Stepper("Duration: \(durationAmount)", value: $durationAmount, in: 1...3_650)
                        Picker("Unit", selection: $durationUnit) {
                            ForEach(EditorDurationUnit.allCases) { unit in Text(unit.title).tag(unit) }
                        }
                        .labelsHidden()
                        Button("Apply") { applyDuration() }
                    }
                    Picker("Counter", selection: $direction) {
                        ForEach(CounterDirection.allCases) { direction in Text(direction.title).tag(direction) }
                    }
                }
                Section("Visual language") {
                    Picker("Show units as", selection: $granularity) {
                        ForEach(TimeGranularity.allCases) { item in Text(item.title).tag(item) }
                    }
                    Picker("Layout", selection: $style) {
                        ForEach(VisualStyle.allCases) { item in Label(item.title, systemImage: item.symbol).tag(item) }
                    }
                    Picker("Accent", selection: $accent) {
                        ForEach(Accent.allCases) { item in Text(item.title).tag(item) }
                    }
                    Stepper("Time units visible: \(dotCount)", value: $dotCount, in: 12...180, step: 6)
                }
                Section {
                    Preview(goal: goal)
                }
            }
            .formStyle(.grouped)
            Divider()
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button(existingGoal == nil ? "Create timer" : "Save changes") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || deadline <= startsAt)
            }
            .padding()
        }
        .frame(width: 520, height: 560)
    }

    private var goal: Goal {
        Goal(id: existingGoal?.id ?? UUID(), title: title, startsAt: startsAt, deadline: deadline,
             direction: direction, granularity: granularity, style: style, accent: accent,
             dotCount: dotCount, createdAt: existingGoal?.createdAt ?? .now)
    }

    private func save() {
        onSave(goal)
        dismiss()
    }

    private func applyDuration() {
        deadline = Calendar.current.date(byAdding: durationUnit.component, value: durationAmount, to: startsAt)
            ?? deadline
    }
}

private enum EditorDurationUnit: String, CaseIterable, Identifiable {
    case hour, day, week, month, year
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var component: Calendar.Component {
        switch self {
        case .hour: return .hour
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }
}

private struct Preview: View {
    let goal: Goal
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Preview").font(.headline)
            HStack {
                VStack(alignment: .leading) {
                    Text(goal.title.isEmpty ? "My deadline" : goal.title).font(.subheadline.bold())
                    Text(goal.progress().primaryText()).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                TimeVisual(progress: goal.progress(), style: goal.style, accent: goal.accent, dotCount: min(goal.dotCount, 48), compact: true)
                    .frame(width: 200, height: 55)
            }
        }
        .padding(.vertical, 6)
    }
}
