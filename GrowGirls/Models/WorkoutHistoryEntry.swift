import Foundation

struct WorkoutHistoryEntry: Identifiable, Codable, Hashable {
    let id: String
    let planName: String
    let workoutType: WorkoutTypeTag
    let completedAt: Date
    let durationMinutes: Int
    let totalVolumeKg: Double
    let totalSets: Int
    let exercisesSummary: [CompletedExerciseLog]
    
    var formattedVolume: String {
        if totalVolumeKg <= 0 {
            return "Bodyweight"
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let formatted = formatter.string(from: NSNumber(value: totalVolumeKg)) ?? "\(Int(totalVolumeKg))"
        return "\(formatted) kg"
    }
    
    var monthSectionTitle: String {
        completedAt.formatted(.dateTime.month(.wide).year())
    }
}

struct CompletedExerciseLog: Identifiable, Codable, Hashable {
    let id: String
    let exerciseName: String
    let muscleGroup: String
    let setsCompleted: Int
    let topSetSummary: String
}