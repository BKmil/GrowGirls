import SwiftUI

enum BuilderMuscleGroup: String, CaseIterable, Identifiable {
    case glutes = "Glutes"
    case legs = "Legs"
    case hamstrings = "Hamstrings"
    case core = "Core"
    case chest = "Chest"
    case back = "Back"
    case shoulders = "Shoulders"
    case arms = "Arms"
    
    var id: String { rawValue }
    
    var sectionHeaderTitle: String {
        "\(rawValue) exercises"
    }
}

@Observable
final class RoutineBuilderViewModel {
    var editingPlanId: String? = nil
    var routineName: String = ""
    var selectedType: WorkoutTypeTag = .strength
    var selectedMuscleGroup: BuilderMuscleGroup = .glutes
    var daysPerWeek: Int = 3
    
    var availableExercises: [Exercise] = []
    var plannedExercises: [PlannedExercise] = []
    var isSaving = false
    var isLoading = false
    var errorMessage: String?
    private var originalPlan: WorkoutPlan?
    
    init(editingPlan: WorkoutPlan? = nil) {
        if let plan = editingPlan {
            originalPlan = plan
            editingPlanId = plan.id
            routineName = plan.name
            selectedType = plan.workoutType
            daysPerWeek = plan.daysPerWeek
            plannedExercises = plan.exercises
        }
    }
    
    var isEditingMode: Bool {
        editingPlanId != nil
    }
    
    var isFormValid: Bool {
        let name = routineName.trimmingCharacters(in: .whitespacesAndNewlines)
        return (1...100).contains(name.count) && !plannedExercises.isEmpty
    }
    
    var totalSetsCount: Int {
        plannedExercises.reduce(0) { $0 + $1.sets }
    }
    
    var estimatedDurationMinutes: Int {
        max(15, totalSetsCount * 4)
    }
    
    var filteredCatalogExercises: [Exercise] {
        let target = selectedMuscleGroup.rawValue.lowercased()
        return availableExercises.filter { exercise in
            let group = exercise.muscleGroup.lowercased()
            if target == "hamstrings" {
                return group.contains("hamstring") || exercise.name.lowercased().contains("romanian")
            }
            if target == "arms" {
                return ["arms", "biceps", "triceps"].contains(group)
            }
            return group == target
        }
    }
    
    func isExerciseSelected(_ exercise: Exercise) -> Bool {
        plannedExercises.contains(where: { $0.exercise.id == exercise.id })
    }
    
    func toggleExerciseSelection(_ exercise: Exercise) {
        if let existingIndex = plannedExercises.firstIndex(where: { $0.exercise.id == exercise.id }) {
            plannedExercises.remove(at: existingIndex)
        } else {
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
    
    func moveExercises(from source: IndexSet, to destination: Int) {
        plannedExercises.move(fromOffsets: source, toOffset: destination)
    }
    
    func incrementSets(for plannedId: String) {
        guard let index = plannedExercises.firstIndex(where: { $0.id == plannedId }),
              plannedExercises[index].sets < 20 else { return }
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
            id: editingPlanId ?? "plan_\(UUID().uuidString.prefix(8))",
            name: routineName.trimmingCharacters(in: .whitespacesAndNewlines),
            description: originalPlan?.description,
            workoutType: selectedType,
            daysPerWeek: daysPerWeek,
            estimatedMinutes: estimatedDurationMinutes,
            focusAreas: uniqueGroups.isEmpty ? [selectedType.rawValue] : uniqueGroups,
            exercises: plannedExercises,
            isActive: isActive
        )
    }
    
    func loadExerciseCatalog() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            availableExercises = try await WorkoutPlansAPI.shared.loadExercises()
        } catch {
            if !Task.isCancelled {
                errorMessage = error.localizedDescription
            }
        }
    }

    func savePlan(makeActive: Bool) async -> Bool {
        guard isFormValid, !isSaving else { return false }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let plan = buildWorkoutPlan(isActive: originalPlan?.isActive ?? makeActive)
        do {
            _ = try await WorkoutPlansAPI.shared.savePlan(plan, editing: isEditingMode)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
