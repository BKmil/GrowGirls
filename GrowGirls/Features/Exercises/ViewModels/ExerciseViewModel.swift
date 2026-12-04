import SwiftUI

@Observable
final class ExerciseViewModel {
    var allExercises: [Exercise] = []
    var exercises: [Exercise] = []
    var muscleGroups: [String] = []
    
    var searchText: String = ""
    var selectedMuscleGroup: String = "All"
    var isLoading: Bool = false
    var errorMessage: String?
    
    var selectedExerciseIDs: Set<String> = []
    
    init() {
        loadSampleExercises()
    }
    
    func loadSampleExercises() {
        muscleGroups = ["All", "Glutes", "Legs", "Core", "Shoulders", "Back", "Chest", "Arms"]
        
        allExercises = [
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
                muscleGroup: "legs",
                instructions: "1. Hold dumbbell close to chest.\n2. Lower hips between knees with upright torso.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_3",
                name: "Dead Bug",
                muscleGroup: "core",
                instructions: "1. Press lower back into floor.\n2. Extend opposite arm and leg slowly.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: true
            ),
            Exercise(
                id: "ex_4",
                name: "Shoulder Press",
                muscleGroup: "shoulders",
                instructions: "Press overhead while keeping your ribs stacked above your hips.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_5",
                name: "Romanian Deadlift",
                muscleGroup: "legs",
                instructions: "1. Hinge at the hips with soft knees.\n2. Keep bar close to shins.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_6",
                name: "Cable Row",
                muscleGroup: "back",
                instructions: "1. Pull handle toward lower ribs.\n2. Squeeze shoulder blades together without shrugging.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_7",
                name: "Incline Dumbbell Press",
                muscleGroup: "chest",
                instructions: "1. Set bench to 30 degrees.\n2. Press dumbbells up and slightly inward.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            ),
            Exercise(
                id: "ex_8",
                name: "Tricep Rope Pushdown",
                muscleGroup: "arms",
                instructions: "1. Keep elbows pinned by sides.\n2. Extend forearms fully downward.",
                mediaUrl: nil,
                mediaType: "photo",
                isFavorite: false
            )
        ]
        
        applyLocalFilters()
    }
    
    func addCreatedExercise(_ exercise: Exercise) {
        allExercises.insert(exercise, at: 0)
        applyLocalFilters()
    }
    
    private func applyLocalFilters() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let selectedGroup = selectedMuscleGroup.lowercased()
        
        exercises = allExercises.filter { exercise in
            let matchesGroup = (selectedGroup == "all") || (exercise.muscleGroup.lowercased() == selectedGroup)
            let matchesSearch = query.isEmpty
                || exercise.name.lowercased().contains(query)
                || exercise.muscleGroup.lowercased().contains(query)
            return matchesGroup && matchesSearch
        }
    }
    
    @MainActor
    func loadInitialData() async {
        applyLocalFilters()
        // Placeholder ready to swap with GET /exercises & GET /exercises/muscle-groups endpoints
    }
    
    @MainActor
    func filterExercises() async {
        applyLocalFilters()
        // Placeholder ready to swap with GET /exercises?search=&muscleGroup= endpoint if server-side filtering is used
    }
    
    @MainActor
    func toggleFavorite(for exercise: Exercise) async {
        let currentStatus = exercise.isFavorite ?? false
        let newStatus = !currentStatus
        
        if let allIndex = allExercises.firstIndex(where: { $0.id == exercise.id }) {
            allExercises[allIndex].isFavorite = newStatus
        }
        if let visibleIndex = exercises.firstIndex(where: { $0.id == exercise.id }) {
            exercises[visibleIndex].isFavorite = newStatus
        }
        
        // Placeholder ready to swap with POST / DELETE /exercises/:id/favorite endpoint
    }
    
    func toggleSelection(for exercise: Exercise) {
        if selectedExerciseIDs.contains(exercise.id) {
            selectedExerciseIDs.remove(exercise.id)
        } else {
            selectedExerciseIDs.insert(exercise.id)
        }
    }
}