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
    var isSaving: Bool = false
    
    init(editingPlan: WorkoutPlan? = nil) {
        loadSampleExerciseCatalog()
        
        if let plan = editingPlan {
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
        !routineName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !plannedExercises.isEmpty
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
            id: editingPlanId ?? "plan_\(UUID().uuidString.prefix(8))",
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
    
    func loadSampleExerciseCatalog() {
        availableExercises = [
            Exercise(
                id: "ex_1",
                name: "Hip Thrust",
                muscleGroup: "glutes",
                instructions: "1. Rest upper back against bench.\n2. Drive through heels and squeeze glutes at the top.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: true
            ),
            Exercise(
                id: "ex_2",
                name: "Goblet Squat",
                muscleGroup: "glutes",
                instructions: "1. Hold dumbbell close to chest.\n2. Lower hips between knees with upright torso.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_3",
                name: "Romanian Deadlift",
                muscleGroup: "glutes",
                instructions: "1. Hinge at the hips with soft knees.\n2. Keep bar close to shins.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: true
            ),
            Exercise(
                id: "ex_4",
                name: "Bulgarian Split Squat",
                muscleGroup: "legs",
                instructions: "1. Place rear foot on bench.\n2. Lower hips vertically.",
                mediaUrl: nil,
                mediaType: "video",
                isFavorite: false
            ),
            Exercise(
                id: "ex_5",
                name: "Leg Press",
                muscleGroup: "legs",
                instructions: "1. Place feet shoulder-width on sled.\n2. Press smoothly without locking knees.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_6",
                name: "Seated Leg Curl",
                muscleGroup: "hamstrings",
                instructions: "1. Align knee joint with machine pivot.\n2. Curl pad smoothly toward glutes.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_7",
                name: "Dead Bug",
                muscleGroup: "core",
                instructions: "1. Press lower back into floor.\n2. Extend opposite arm and leg slowly.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: true
            ),
            Exercise(
                id: "ex_8",
                name: "Plank Hold",
                muscleGroup: "core",
                instructions: "1. Keep elbows under shoulders and core braced.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_9",
                name: "Incline Dumbbell Press",
                muscleGroup: "chest",
                instructions: "1. Set bench to 30 degrees.\n2. Press dumbbells up and slightly inward.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_10",
                name: "Cable Row",
                muscleGroup: "back",
                instructions: "1. Pull handle toward lower ribs and squeeze shoulder blades.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_11",
                name: "Shoulder Press",
                muscleGroup: "shoulders",
                instructions: "1. Press overhead while keeping ribs stacked above hips.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_12",
                name: "Tricep Rope Pushdown",
                muscleGroup: "arms",
                instructions: "1. Keep elbows pinned by sides.\n2. Extend forearms fully downward.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            )
        ]
    }
    
    @MainActor
    func loadExerciseCatalog() async {
        // Placeholder ready to swap with GET /exercises endpoint
    }
    
    @MainActor
    func savePlan() async -> WorkoutPlan {
        let plan = buildWorkoutPlan()
        if isEditingMode {
            // Placeholder ready to swap with PUT /plans/:id endpoint
        } else {
            // Placeholder ready to swap with POST /plans endpoint
        }
        return plan
    }
}