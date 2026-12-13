import Foundation

enum SharedConfig {
    // Change this to the App Group identifier used by your signed app and widget.
    static let appGroup = "group.com.timeprojector.app"
    static let goalsKey = "timeProjector.goals.v1"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }
}
