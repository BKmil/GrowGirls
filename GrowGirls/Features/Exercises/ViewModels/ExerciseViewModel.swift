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
    
    private var changingFavorites: Set<String> = []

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
    
    func loadInitialData() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            muscleGroups = ["All"] + (try await ExerciseService.shared.fetchMuscleGroups()).map(\.capitalized)
            allExercises = try await WorkoutPlansAPI.shared.loadExercises()
            applyLocalFilters()
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    func filterExercises() async {
        applyLocalFilters()
    }

    func toggleFavorite(for exercise: Exercise) async {
        guard changingFavorites.insert(exercise.id).inserted else { return }
        defer { changingFavorites.remove(exercise.id) }
        do {
            let newStatus = !(exercise.isFavorite ?? false)
            try await ExerciseService.shared.setFavorite(newStatus, exerciseID: exercise.id)
            setFavorite(newStatus, exerciseID: exercise.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setFavorite(_ isFavorite: Bool, exerciseID: String) {
        if let index = allExercises.firstIndex(where: { $0.id == exerciseID }) {
            allExercises[index].isFavorite = isFavorite
            applyLocalFilters()
        }
    }

    func toggleSelection(for exercise: Exercise) {
        if selectedExerciseIDs.contains(exercise.id) {
            selectedExerciseIDs.remove(exercise.id)
        } else {
            selectedExerciseIDs.insert(exercise.id)
        }
    }
}
