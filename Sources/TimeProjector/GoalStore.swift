import Foundation
import Combine

@MainActor
final class GoalStore: ObservableObject {
    @Published private(set) var goals: [Goal] = [] {
        didSet { save() }
    }

    init() {
        guard let data = SharedConfig.defaults.data(forKey: SharedConfig.goalsKey),
              let decoded = try? JSONDecoder().decode([Goal].self, from: data) else {
            goals = [Goal.preview]
            return
        }
        goals = decoded
    }

    func add(_ goal: Goal) {
        goals.insert(goal, at: 0)
    }

    func update(_ goal: Goal) {
        guard let index = goals.firstIndex(where: { $0.id == goal.id }) else { return }
        goals[index] = goal
    }

    func remove(id: Goal.ID) {
        goals.removeAll { $0.id == id }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(goals) else { return }
        SharedConfig.defaults.set(data, forKey: SharedConfig.goalsKey)
    }
}
