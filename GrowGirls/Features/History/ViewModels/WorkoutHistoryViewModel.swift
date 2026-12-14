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
    
    var errorMessage: String?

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
    
    func loadHistory() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            entries = try await WorkoutPlansAPI.shared.loadWorkoutHistory()
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }
}
