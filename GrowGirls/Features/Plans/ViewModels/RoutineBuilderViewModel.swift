import SwiftUI

@Observable
final class RoutineBuilderViewModel {
    var routineName: String = ""
    var selectedType: WorkoutTypeTag = .strength
    var daysPerWeek: Int = 3
    var plannedExercises: [PlannedExercise] = []
    
    var isFormValid: Bool {
        !routineName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !plannedExercises.isEmpty
    }
    
    var estimatedDurationMinutes: Int {
        let totalSets = plannedExercises.reduce(0) { $0 + $1.sets }
        return max(15, totalSets * 3)
    }
    
    func addExercises(_ exercises: [Exercise]) {
        for exercise in exercises {
            guard !plannedExercises.contains(where: { $0.exercise.id == exercise.id }) else { continue }
            let newItem = PlannedExercise(
                id: "pe_\(UUID().uuidString.prefix(8))",
                exercise: exercise,
                sets: 3,
                reps: selectedType == .cardio ? "45 sec" : "10-12",
                restSeconds: selectedType == .mobility ? 30 : 60
            )
            plannedExercises.append(newItem)
        }
    }
    
    func removeExercise(at offsets: IndexSet) {
        plannedExercises.remove(atOffsets: offsets)
    }
    
    func removeExercise(id: String) {
        plannedExercises.removeAll { $0.id == id }
    }
    
    func incrementSets(for plannedId: String) {
        guard let index = plannedExercises.firstIndex(where: { $0.id == plannedId }),
              plannedExercises[index].sets < 12 else { return }
        plannedExercises[index].sets += 1
    }
    
    func decrementSets(for plannedId: String) {
        guard let index = plannedExercises.firstIndex(where: { $0.id == plannedId }),
              plannedExercises[index].sets > 1 else { return }
        plannedExercises[index].sets -= 1
    }
    
    func buildWorkoutPlan(isActive: Bool = false) -> WorkoutPlan {
        let uniqueGroups = Array(Set(plannedExercises.map { $0.exercise.muscleGroup.capitalized })).sorted()
        
        return WorkoutPlan(
            id: "plan_\(UUID().uuidString.prefix(8))",
            name: routineName.trimmingCharacters(in: .whitespacesAndNewlines),
            description: nil,
            workoutType: selectedType,
            daysPerWeek: daysPerWeek,
            estimatedMinutes: estimatedDurationMinutes,
            focusAreas: uniqueGroups.isEmpty ? [selectedType.rawValue] : uniqueGroups,
            exercises: plannedExercises,
            isActive: isActive
        )
    }
}