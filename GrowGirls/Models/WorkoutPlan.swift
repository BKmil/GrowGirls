import Foundation

struct WorkoutPlan: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var description: String?
    var daysPerWeek: Int
    var estimatedMinutes: Int
    var focusAreas: [String]
    var exercises: [PlannedExercise]
    var isActive: Bool
    
    var exerciseCountText: String {
        "\(exercises.count) \(exercises.count == 1 ? "exercise" : "exercises")"
    }
}

struct PlannedExercise: Identifiable, Codable, Hashable {
    let id: String
    let exercise: Exercise
    var sets: Int
    var reps: String
    var restSeconds: Int
}