import SwiftUI

struct HistoryMonthSection: Identifiable {
    let id: String
    let title: String
    let entries: [WorkoutHistoryEntry]
}

@Observable
final class WorkoutHistoryViewModel {
    var entries: [WorkoutHistoryEntry] = []
    var selectedTypeFilter: WorkoutTypeTag? = nil
    var isLoading: Bool = false
    
    private let localHistoryKey = "growgirls_workout_history_v1"
    
    init() {
        loadSampleHistory()
    }
    
    var sortedEntries: [WorkoutHistoryEntry] {
        entries.sorted { $0.completedAt > $1.completedAt }
    }
    
    var filteredEntries: [WorkoutHistoryEntry] {
        guard let filter = selectedTypeFilter else { return sortedEntries }
        return sortedEntries.filter { $0.workoutType == filter }
    }
    
    var groupedByMonth: [HistoryMonthSection] {
        var sections: [HistoryMonthSection] = []
        for entry in filteredEntries {
            let title = entry.monthSectionTitle
            if let index = sections.firstIndex(where: { $0.title == title }) {
                let updatedEntries = sections[index].entries + [entry]
                sections[index] = HistoryMonthSection(id: title, title: title, entries: updatedEntries)
            } else {
                sections.append(HistoryMonthSection(id: title, title: title, entries: [entry]))
            }
        }
        return sections
    }
    
    var totalWorkoutsCount: Int {
        filteredEntries.count
    }
    
    var totalAccumulatedVolumeKg: Double {
        filteredEntries.reduce(0) { $0 + $1.totalVolumeKg }
    }
    
    var formattedTotalVolume: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let value = formatter.string(from: NSNumber(value: totalAccumulatedVolumeKg)) ?? "0"
        return "\(value) kg"
    }
    
    func addCompletedWorkout(_ entry: WorkoutHistoryEntry) {
        entries.insert(entry, at: 0)
        saveHistoryLocally()
        
        Task {
            await persistCompletedWorkout(entry)
        }
    }
    
    func loadSampleHistory() {
        if let savedData = UserDefaults.standard.data(forKey: localHistoryKey),
           let decoded = try? JSONDecoder().decode([WorkoutHistoryEntry].self, from: savedData),
           !decoded.isEmpty {
            entries = decoded
            return
        }
        
        let calendar = Calendar.current
        let now = Date()
        
        entries = [
            WorkoutHistoryEntry(
                id: "hist_1",
                planName: "Glutes & Core",
                workoutType: .strength,
                completedAt: now,
                durationMinutes: 45,
                totalVolumeKg: 4820,
                totalSets: 16,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_1", exerciseName: "Barbell Hip Thrust", muscleGroup: "glutes", setsCompleted: 4, topSetSummary: "90 kg × 10 reps"),
                    CompletedExerciseLog(id: "log_2", exerciseName: "Goblet Squat", muscleGroup: "legs", setsCompleted: 3, topSetSummary: "24 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_3", exerciseName: "Romanian Deadlift", muscleGroup: "legs", setsCompleted: 3, topSetSummary: "65 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_4", exerciseName: "Cable Kickbacks", muscleGroup: "glutes", setsCompleted: 3, topSetSummary: "15 kg × 15 reps"),
                    CompletedExerciseLog(id: "log_5", exerciseName: "Dead Bug", muscleGroup: "core", setsCompleted: 3, topSetSummary: "12 / side")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_2",
                planName: "Full Body Sculpt",
                workoutType: .hybrid,
                completedAt: calendar.date(byAdding: .day, value: -1, to: now) ?? now,
                durationMinutes: 52,
                totalVolumeKg: 4260,
                totalSets: 18,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_6", exerciseName: "Dumbbell Thrusters", muscleGroup: "legs", setsCompleted: 4, topSetSummary: "14 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_7", exerciseName: "Kettlebell Swings", muscleGroup: "glutes", setsCompleted: 4, topSetSummary: "20 kg × 20 reps"),
                    CompletedExerciseLog(id: "log_8", exerciseName: "Seated Cable Row", muscleGroup: "back", setsCompleted: 4, topSetSummary: "40 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_9", exerciseName: "Shoulder Press", muscleGroup: "shoulders", setsCompleted: 3, topSetSummary: "12 kg × 10 reps"),
                    CompletedExerciseLog(id: "log_10", exerciseName: "Plank Hold", muscleGroup: "core", setsCompleted: 3, topSetSummary: "60 sec")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_3",
                planName: "Pilates Reset",
                workoutType: .mobility,
                completedAt: calendar.date(byAdding: .day, value: -3, to: now) ?? now,
                durationMinutes: 31,
                totalVolumeKg: 0,
                totalSets: 18,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_11", exerciseName: "Pilates Hundred", muscleGroup: "core", setsCompleted: 6, topSetSummary: "100 pulses"),
                    CompletedExerciseLog(id: "log_12", exerciseName: "90/90 Hip Switches", muscleGroup: "glutes", setsCompleted: 6, topSetSummary: "60 sec"),
                    CompletedExerciseLog(id: "log_13", exerciseName: "Thoracic Openers", muscleGroup: "back", setsCompleted: 6, topSetSummary: "10 / side")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_4",
                planName: "Upper Body Glow",
                workoutType: .strength,
                completedAt: calendar.date(byAdding: .day, value: -5, to: now) ?? now,
                durationMinutes: 44,
                totalVolumeKg: 3105,
                totalSets: 15,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_14", exerciseName: "Lat Pulldown", muscleGroup: "back", setsCompleted: 4, topSetSummary: "45 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_15", exerciseName: "Dumbbell Shoulder Press", muscleGroup: "shoulders", setsCompleted: 4, topSetSummary: "12 kg × 8 reps"),
                    CompletedExerciseLog(id: "log_16", exerciseName: "Cable Row", muscleGroup: "back", setsCompleted: 4, topSetSummary: "40 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_17", exerciseName: "Tricep Pushdowns", muscleGroup: "arms", setsCompleted: 3, topSetSummary: "20 kg × 15 reps")
                ]
            )
        ]
    }
    
    private func saveHistoryLocally() {
        if let encoded = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(encoded, forKey: localHistoryKey)
        }
    }
    
    @MainActor
    func loadHistory() async {
        // Placeholder ready to swap with GET /history paginated endpoint
    }
    
    @MainActor
    func persistCompletedWorkout(_ entry: WorkoutHistoryEntry) async {
        // Placeholder ready to swap with POST /history endpoint when finishing a workout
    }
}