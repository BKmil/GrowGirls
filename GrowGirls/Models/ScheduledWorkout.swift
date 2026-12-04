import Foundation

struct ScheduledWorkout: Identifiable, Hashable, Codable {
    let id: String
    var date: Date
    var plan: WorkoutPlan
    var isCompleted: Bool
    var timeLabel: String? = "5:30 PM"
}