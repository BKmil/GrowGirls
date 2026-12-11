import SwiftUI

@Observable
final class ExerciseDetailViewModel {
    var exercise: Exercise
    var personalBest: ExercisePersonalBest?
    var isLoading = false
    var isChangingFavorite = false
    var records: [ExercisePersonalBest] = []
    var errorMessage: String?
    
    init(exercise: Exercise, personalBest: ExercisePersonalBest? = nil) {
        self.exercise = exercise
        self.personalBest = personalBest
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
            return "No workout logged yet"
        }
        let weightText = pb.weightKg.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(pb.weightKg))"
            : String(format: "%.1f", pb.weightKg)
        return "\(weightText) kg · \(pb.reps) reps"
    }
    
    var hasPersonalBestBadge: Bool {
        personalBest != nil
    }
    
    func refreshDetail() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let detail = try await ExerciseService.shared.fetchDetails(id: exercise.id)
            exercise = detail.exercise
            personalBest = detail.personalBest
            records = detail.prHistory
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    func toggleFavorite() async {
        guard !isChangingFavorite, !isLoading else { return }
        isChangingFavorite = true
        defer { isChangingFavorite = false }
        do {
            let newStatus = !isFavorite
            try await ExerciseService.shared.setFavorite(newStatus, exerciseID: exercise.id)
            exercise.isFavorite = newStatus
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
