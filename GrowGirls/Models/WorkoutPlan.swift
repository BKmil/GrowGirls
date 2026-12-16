import SwiftUI

enum WorkoutTypeTag: String, CaseIterable, Identifiable, Codable, Hashable {
    case strength = "Strength"
    case cardio = "Cardio"
    case mobility = "Mobility"
    case hybrid = "Hybrid"
    
    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        guard let type = Self(rawValue: value.capitalized) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown workout type"))
        }
        self = type
    }
    
    var color: Color {
        switch self {
        case .strength: return .brandPink
        case .cardio:   return .typeCardioOrange
        case .mobility: return .typeMobilityPurple
        case .hybrid:   return .typeHybridBlue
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


extension WorkoutPlan {
    static var emptyQuickWorkout: WorkoutPlan {
        WorkoutPlan(
            id: "quick_\(UUID().uuidString.prefix(8))",
            name: "Quick Workout",
            description: nil,
            workoutType: .strength,
            daysPerWeek: 1,
            estimatedMinutes: 45,
            focusAreas: [],
            exercises: [],
            isActive: false
        )
    }
}