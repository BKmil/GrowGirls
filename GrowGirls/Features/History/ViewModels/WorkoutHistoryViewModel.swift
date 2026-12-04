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
    
    init() {
        loadSampleHistory()
    }
    
    var filteredEntries: [WorkoutHistoryEntry] {
        let sorted = entries.sorted { $0.completedAt > $1.completedAt }
        guard let filter = selectedTypeFilter else { return sorted }
        return sorted.filter { $0.workoutType == filter }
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
    
    func loadSampleHistory() {
        let calendar = Calendar.current
        let now = Date()
        
        entries = [
            WorkoutHistoryEntry(
                id: "hist_1",
                planName: "Glutes & Lower Body",
                workoutType: .strength,
                completedAt: calendar.date(byAdding: .day, value: -1, to: now) ?? now,
                durationMinutes: 54,
                totalVolumeKg: 4820,
                totalSets: 13,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_1", exerciseName: "Barbell Hip Thrust", muscleGroup: "glutes", setsCompleted: 4, topSetSummary: "90 kg × 10 reps"),
                    CompletedExerciseLog(id: "log_2", exerciseName: "Bulgarian Split Squat", muscleGroup: "legs", setsCompleted: 3, topSetSummary: "24 kg × 10 reps"),
                    CompletedExerciseLog(id: "log_3", exerciseName: "Romanian Deadlift", muscleGroup: "legs", setsCompleted: 3, topSetSummary: "65 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_4", exerciseName: "Cable Kickbacks", muscleGroup: "glutes", setsCompleted: 3, topSetSummary: "15 kg × 15 reps")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_2",
                planName: "Upper Body & Core Sculpt",
                workoutType: .strength,
                completedAt: calendar.date(byAdding: .day, value: -3, to: now) ?? now,
                durationMinutes: 46,
                totalVolumeKg: 2640,
                totalSets: 12,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_5", exerciseName: "Lat Pulldown", muscleGroup: "back", setsCompleted: 4, topSetSummary: "45 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_6", exerciseName: "Dumbbell Shoulder Press", muscleGroup: "shoulders", setsCompleted: 4, topSetSummary: "12 kg × 10 reps"),
                    CompletedExerciseLog(id: "log_7", exerciseName: "Seated Cable Row", muscleGroup: "back", setsCompleted: 4, topSetSummary: "40 kg × 12 reps")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_3",
                planName: "Sweat & Core Hybrid",
                workoutType: .hybrid,
                completedAt: calendar.date(byAdding: .day, value: -6, to: now) ?? now,
                durationMinutes: 38,
                totalVolumeKg: 1450,
                totalSets: 10,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_8", exerciseName: "Kettlebell Swings", muscleGroup: "glutes", setsCompleted: 4, topSetSummary: "16 kg × 20 reps"),
                    CompletedExerciseLog(id: "log_9", exerciseName: "Dumbbell Thrusters", muscleGroup: "legs", setsCompleted: 3, topSetSummary: "10 kg × 12 reps"),
                    CompletedExerciseLog(id: "log_10", exerciseName: "Plank Hold", muscleGroup: "core", setsCompleted: 3, topSetSummary: "60 sec")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_4",
                planName: "Glutes & Lower Body",
                workoutType: .strength,
                completedAt: calendar.date(byAdding: .day, value: -10, to: now) ?? now,
                durationMinutes: 52,
                totalVolumeKg: 4590,
                totalSets: 13,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_11", exerciseName: "Barbell Hip Thrust", muscleGroup: "glutes", setsCompleted: 4, topSetSummary: "85 kg × 10 reps"),
                    CompletedExerciseLog(id: "log_12", exerciseName: "Romanian Deadlift", muscleGroup: "legs", setsCompleted: 3, topSetSummary: "60 kg × 12 reps")
                ]
            ),
            WorkoutHistoryEntry(
                id: "hist_5",
                planName: "Full Body Mobility Flow",
                workoutType: .mobility,
                completedAt: calendar.date(byAdding: .day, value: -14, to: now) ?? now,
                durationMinutes: 30,
                totalVolumeKg: 0,
                totalSets: 8,
                exercisesSummary: [
                    CompletedExerciseLog(id: "log_13", exerciseName: "90/90 Hip Switches", muscleGroup: "glutes", setsCompleted: 4, topSetSummary: "60 sec"),
                    CompletedExerciseLog(id: "log_14", exerciseName: "Thoracic Openers", muscleGroup: "back", setsCompleted: 4, topSetSummary: "10 / side")
                ]
            )
        ]
    }
}