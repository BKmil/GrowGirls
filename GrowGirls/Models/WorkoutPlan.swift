import SwiftUI

enum WorkoutTypeTag: String, CaseIterable, Identifiable, Codable, Hashable {
    case strength = "Strength"
    case cardio = "Cardio"
    case mobility = "Mobility"
    case hybrid = "Hybrid"
    
    var id: String { rawValue }
    
    var color: Color {
        switch self {
        case .strength: return .brandPink
        case .cardio:   return Color(red: 1.0, green: 0.45, blue: 0.35)
        case .mobility: return Color(red: 0.25, green: 0.72, blue: 0.65)
        case .hybrid:   return Color(red: 0.55, green: 0.42, blue: 0.92)
        }
    }
    
    var iconName: String {
        switch self {
        case .strength: return "dumbbell.fill"
        case .cardio:   return "flame.fill"
        case .mobility: return "figure.flexibility"
        case .hybrid:   return "bolt.heart.fill"
        }
    }
}

struct WorkoutPlan: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var description: String?
    var workoutType: WorkoutTypeTag = .strength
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