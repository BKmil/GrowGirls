import SwiftUI

enum StatsTimeRange: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case year = "Year"
    
    var id: String { rawValue }
    
    var comparisonPeriodLabel: String {
        switch self {
        case .week:  return "last week"
        case .month: return "last month"
        case .year:  return "last year"
        }
    }
    
    var startDate: Date {
        let calendar = Calendar.current
        let now = Date()
        switch self {
        case .week:  return calendar.date(byAdding: .day, value: -6, to: now) ?? now
        case .month: return calendar.date(byAdding: .month, value: -1, to: now) ?? now
        case .year:  return calendar.date(byAdding: .year, value: -1, to: now) ?? now
        }
    }
    
    var startDateLabel: String {
        switch self {
        case .week, .month:
            return startDate.formatted(.dateTime.day().month(.abbreviated))
        case .year:
            return startDate.formatted(.dateTime.month(.abbreviated).year())
        }
    }
    
    var endDateLabel: String {
        let now = Date()
        switch self {
        case .week, .month:
            return now.formatted(.dateTime.day().month(.abbreviated))
        case .year:
            return now.formatted(.dateTime.month(.abbreviated).year())
        }
    }
    
    var dateRangeLabel: String {
        "\(startDateLabel) – \(endDateLabel)"
    }
}

enum StatsCarouselSlide: Int, CaseIterable, Identifiable {
    case volume = 0
    case duration = 1
    case workouts = 2
    
    var id: Int { rawValue }
    
    var headerTitle: String {
        switch self {
        case .volume:   return "Total volume"
        case .duration: return "Total duration"
        case .workouts: return "Total workouts"
        }
    }
    
    var unitSuffix: String {
        switch self {
        case .volume:   return "kg"
        case .duration: return "min"
        case .workouts: return "workouts"
        }
    }
}

struct StatBarPoint: Identifiable {
    let id: Int
    let value: Double
}

struct MuscleBalanceRowData: Identifiable, Decodable {
    var id: String { name }
    let name: String
    let percentage: Int
}

struct RangeStatsSnapshot: Decodable {
    let totalVolumeKg: Double
    let volumeDeltaPercent: Int
    let volumeSeries: [Double]
    
    let totalDurationMinutes: Int
    let durationDeltaPercent: Int
    let durationSeries: [Double]
    
    let totalWorkouts: Int
    let workoutsDeltaPercent: Int
    let workoutsSeries: [Double]
    
    let muscleBalance: [MuscleBalanceRowData]
}

@Observable
final class ProgressStatsViewModel {
    var selectedRange: StatsTimeRange = .month
    var activeSlideIndex: Int = 0
    
    private var statsByRange: [StatsTimeRange: RangeStatsSnapshot] = [:]
    
    var errorMessage: String?
    
    var currentSlide: StatsCarouselSlide {
        StatsCarouselSlide(rawValue: activeSlideIndex) ?? .volume
    }
    
    private var currentSnapshot: RangeStatsSnapshot? {
        statsByRange[selectedRange]
    }
    
    var formattedHeroValue: String {
        guard let snapshot = currentSnapshot else { return "0" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        
        switch currentSlide {
        case .volume:
            return formatter.string(from: NSNumber(value: snapshot.totalVolumeKg)) ?? "0"
        case .duration:
            return formatter.string(from: NSNumber(value: snapshot.totalDurationMinutes)) ?? "0"
        case .workouts:
            return "\(snapshot.totalWorkouts)"
        }
    }
    
    var deltaPercentage: Int {
        guard let snapshot = currentSnapshot else { return 0 }
        switch currentSlide {
        case .volume:   return snapshot.volumeDeltaPercent
        case .duration: return snapshot.durationDeltaPercent
        case .workouts: return snapshot.workoutsDeltaPercent
        }
    }
    
    var deltaCaptionText: String {
        let sign = deltaPercentage >= 0 ? "+" : ""
        return "\(sign)\(deltaPercentage)% from \(selectedRange.comparisonPeriodLabel)"
    }
    
    var dateRangeLabel: String {
        selectedRange.dateRangeLabel
    }
    
    var startDateLabel: String {
        selectedRange.startDateLabel
    }
    
    var endDateLabel: String {
        selectedRange.endDateLabel
    }
    
    var activeBarPoints: [StatBarPoint] {
        guard let snapshot = currentSnapshot else { return [] }
        let values: [Double]
        switch currentSlide {
        case .volume:   values = snapshot.volumeSeries
        case .duration: values = snapshot.durationSeries
        case .workouts: values = snapshot.workoutsSeries
        }
        return values.enumerated().map { StatBarPoint(id: $0.offset, value: $0.element) }
    }
    
    var muscleBalanceItems: [MuscleBalanceRowData] {
        currentSnapshot?.muscleBalance ?? []
    }
    
    func goToPreviousSlide() {
        let count = StatsCarouselSlide.allCases.count
        activeSlideIndex = (activeSlideIndex - 1 + count) % count
    }
    
    func goToNextSlide() {
        let count = StatsCarouselSlide.allCases.count
        activeSlideIndex = (activeSlideIndex + 1) % count
    }
    
    func loadStats() async {
        let range = selectedRange
        errorMessage = nil
        do {
            let data = try await WorkoutPlansAPI.shared.request("stats", query: [
                .init(name: "range", value: range.rawValue.lowercased())
            ])
            statsByRange[range] = try JSONDecoder().decode(RangeStatsSnapshot.self, from: data)
        } catch {
            if !Task.isCancelled && range == selectedRange { errorMessage = error.localizedDescription }
        }
    }
}