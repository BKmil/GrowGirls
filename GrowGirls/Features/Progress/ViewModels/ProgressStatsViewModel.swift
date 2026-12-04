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

struct MuscleBalanceRowData: Identifiable {
    let id = UUID()
    let name: String
    let percentage: Int
}

struct RangeStatsSnapshot {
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
    
    init() {
        loadSampleStats()
    }
    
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
    
    func loadSampleStats() {
        statsByRange = [
            .week: RangeStatsSnapshot(
                totalVolumeKg: 4820,
                volumeDeltaPercent: 8,
                volumeSeries: [950, 0, 1200, 820, 0, 1100, 750],
                totalDurationMinutes: 185,
                durationDeltaPercent: 5,
                durationSeries: [45, 0, 50, 35, 0, 30, 25],
                totalWorkouts: 4,
                workoutsDeltaPercent: 12,
                workoutsSeries: [1, 0, 1, 1, 0, 1, 0],
                muscleBalance: [
                    MuscleBalanceRowData(name: "Glutes", percentage: 88),
                    MuscleBalanceRowData(name: "Legs", percentage: 74),
                    MuscleBalanceRowData(name: "Core", percentage: 60),
                    MuscleBalanceRowData(name: "Upper body", percentage: 44),
                    MuscleBalanceRowData(name: "Back", percentage: 36)
                ]
            ),
            .month: RangeStatsSnapshot(
                totalVolumeKg: 18420,
                volumeDeltaPercent: 14,
                volumeSeries: [
                    620, 880, 740, 1100, 920, 1340, 980, 1180,
                    790, 1050, 1420, 1150, 860, 1290, 1080, 940,
                    1210, 830, 1160, 1390, 970, 1120, 890, 1260
                ],
                totalDurationMinutes: 740,
                durationDeltaPercent: 11,
                durationSeries: [
                    35, 45, 40, 55, 48, 60, 42, 52,
                    38, 46, 58, 50, 40, 54, 48, 44,
                    50, 36, 52, 62, 45, 49, 41, 56
                ],
                totalWorkouts: 16,
                workoutsDeltaPercent: 18,
                workoutsSeries: [
                    1, 1, 0, 1, 1, 1, 0, 1,
                    1, 0, 1, 1, 1, 1, 0, 1,
                    1, 0, 1, 1, 1, 0, 1, 1
                ],
                muscleBalance: [
                    MuscleBalanceRowData(name: "Glutes", percentage: 84),
                    MuscleBalanceRowData(name: "Legs", percentage: 72),
                    MuscleBalanceRowData(name: "Core", percentage: 58),
                    MuscleBalanceRowData(name: "Upper body", percentage: 46),
                    MuscleBalanceRowData(name: "Back", percentage: 39)
                ]
            ),
            .year: RangeStatsSnapshot(
                totalVolumeKg: 214600,
                volumeDeltaPercent: 24,
                volumeSeries: [
                    14200, 15800, 16400, 15100, 17900, 18420,
                    17200, 19100, 18600, 20300, 19800, 21780
                ],
                totalDurationMinutes: 8640,
                durationDeltaPercent: 19,
                durationSeries: [
                    610, 650, 680, 640, 720, 740,
                    700, 760, 750, 810, 790, 890
                ],
                totalWorkouts: 186,
                workoutsDeltaPercent: 21,
                workoutsSeries: [
                    13, 14, 15, 14, 16, 16,
                    15, 17, 16, 17, 16, 17
                ],
                muscleBalance: [
                    MuscleBalanceRowData(name: "Glutes", percentage: 86),
                    MuscleBalanceRowData(name: "Legs", percentage: 75),
                    MuscleBalanceRowData(name: "Core", percentage: 62),
                    MuscleBalanceRowData(name: "Upper body", percentage: 48),
                    MuscleBalanceRowData(name: "Back", percentage: 41)
                ]
            )
        ]
    }
    
    @MainActor
    func loadStats() async {
        // Placeholder ready to swap with API call later
    }
}