import SwiftUI

@Observable
final class ExerciseDetailViewModel {
    var exercise: Exercise
    var personalBest: ExercisePersonalBest?
    var isLoading: Bool = false
    var errorMessage: String?
    
    init(exercise: Exercise, personalBest: ExercisePersonalBest? = nil) {
        self.exercise = exercise
        if let personalBest {
            self.personalBest = personalBest
        } else {
            loadSamplePersonalBest()
        }
    }
    
    var isFavorite: Bool {
        exercise.isFavorite ?? false
    }
    
    var muscleTagLabel: String {
        exercise.muscleGroup.capitalized
    }
    
    var secondaryTagLabel: String {
        "Technique"
    }
    
    var instructionSteps: [String] {
        exercise.instructions
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
    
    var formattedLastPerformance: String {
        guard let pb = personalBest else {
            return "12 kg · 8 reps"
        }
        let weightText = pb.weightKg.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(pb.weightKg))"
            : String(format: "%.1f", pb.weightKg)
        return "\(weightText) kg · \(pb.reps) reps"
    }
    
    var hasPersonalBestBadge: Bool {
        personalBest != nil
    }
    
    func loadSamplePersonalBest() {
        let name = exercise.name.lowercased()
        if name.contains("hip thrust") {
            personalBest = ExercisePersonalBest(weightKg: 90, reps: 10, achievedAt: Date())
        } else if name.contains("squat") {
            personalBest = ExercisePersonalBest(weightKg: 24, reps: 12, achievedAt: Date())
        } else if name.contains("deadlift") {
            personalBest = ExercisePersonalBest(weightKg: 65, reps: 12, achievedAt: Date())
        } else {
            personalBest = ExercisePersonalBest(weightKg: 12, reps: 8, achievedAt: Date())
        }
    }
    
    @MainActor
    func refreshDetail() async {
        // Placeholder ready to swap with GET /exercises/:id and GET /exercises/:id/personal-best endpoints
    }
    
    @MainActor
    func toggleFavorite() async {
        let currentStatus = exercise.isFavorite ?? false
        exercise.isFavorite = !currentStatus
        
        // Placeholder ready to swap with POST / DELETE /exercises/:id/favorite endpoint
    }
}