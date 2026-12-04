import SwiftUI

enum StatsTimeRange: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case year = "Year"
    
    var id: String { rawValue }
}

enum StatsChartMetric: String, CaseIterable, Identifiable {
    case volume = "Volume"
    case duration = "Duration"
    case workouts = "Workouts"
    
    var id: String { rawValue }
    
    var unitLabel: String {
        switch self {
        case .volume:   return "kg"
        case .duration: return "min"
        case .workouts: return "sessions"
        }
    }
    
    var iconName: String {
        switch self {
        case .volume:   return "scalemass.fill"
        case .duration: return "clock.fill"
        case .workouts: return "flame.fill"
        }
    }
    
    var accentColor: Color {
        switch self {
        case .volume:   return .brandPink
        case .duration: return Color(red: 0.55, green: 0.42, blue: 0.92)
        case .workouts: return Color(red: 0.25, green: 0.72, blue: 0.65)
        }
    }
}

struct ChartDataPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let isCurrentPeriod: Bool
}

struct MuscleBalanceItem: Identifiable {
    let id = UUID()
    let muscleGroup: String
    let setsCount: Int
    let percentage: Double // 0.0 - 1.0
    let color: Color
}

@Observable
final class ProgressStatsViewModel {
    var selectedRange: StatsTimeRange = .week
    var selectedMetric: StatsChartMetric = .volume
    
    // Chart Data Series
    
    var chartPoints: [ChartDataPoint] {
        switch (selectedRange, selectedMetric) {
        // WEEK
        case (.week, .volume):
            return [
                ChartDataPoint(label: "Mon", value: 4200, isCurrentPeriod: false),
                ChartDataPoint(label: "Tue", value: 0, isCurrentPeriod: false),
                ChartDataPoint(label: "Wed", value: 2850, isCurrentPeriod: false),
                ChartDataPoint(label: "Thu", value: 0, isCurrentPeriod: false),
                ChartDataPoint(label: "Fri", value: 4820, isCurrentPeriod: true),
                ChartDataPoint(label: "Sat", value: 1650, isCurrentPeriod: false),
                ChartDataPoint(label: "Sun", value: 0, isCurrentPeriod: false)
            ]
        case (.week, .duration):
            return [
                ChartDataPoint(label: "Mon", value: 52, isCurrentPeriod: false),
                ChartDataPoint(label: "Tue", value: 0, isCurrentPeriod: false),
                ChartDataPoint(label: "Wed", value: 44, isCurrentPeriod: false),
                ChartDataPoint(label: "Thu", value: 0, isCurrentPeriod: false),
                ChartDataPoint(label: "Fri", value: 55, isCurrentPeriod: true),
                ChartDataPoint(label: "Sat", value: 35, isCurrentPeriod: false),
                ChartDataPoint(label: "Sun", value: 0, isCurrentPeriod: false)
            ]
        case (.week, .workouts):
            return [
                ChartDataPoint(label: "Mon", value: 1, isCurrentPeriod: false),
                ChartDataPoint(label: "Tue", value: 0, isCurrentPeriod: false),
                ChartDataPoint(label: "Wed", value: 1, isCurrentPeriod: false),
                ChartDataPoint(label: "Thu", value: 0, isCurrentPeriod: false),
                ChartDataPoint(label: "Fri", value: 1, isCurrentPeriod: true),
                ChartDataPoint(label: "Sat", value: 1, isCurrentPeriod: false),
                ChartDataPoint(label: "Sun", value: 0, isCurrentPeriod: false)
            ]
            
        // MONTH
        case (.month, .volume):
            return [
                ChartDataPoint(label: "W1", value: 11400, isCurrentPeriod: false),
                ChartDataPoint(label: "W2", value: 12900, isCurrentPeriod: false),
                ChartDataPoint(label: "W3", value: 10800, isCurrentPeriod: false),
                ChartDataPoint(label: "W4", value: 13520, isCurrentPeriod: true)
            ]
        case (.month, .duration):
            return [
                ChartDataPoint(label: "W1", value: 165, isCurrentPeriod: false),
                ChartDataPoint(label: "W2", value: 190, isCurrentPeriod: false),
                ChartDataPoint(label: "W3", value: 155, isCurrentPeriod: false),
                ChartDataPoint(label: "W4", value: 186, isCurrentPeriod: true)
            ]
        case (.month, .workouts):
            return [
                ChartDataPoint(label: "W1", value: 3, isCurrentPeriod: false),
                ChartDataPoint(label: "W2", value: 4, isCurrentPeriod: false),
                ChartDataPoint(label: "W3", value: 3, isCurrentPeriod: false),
                ChartDataPoint(label: "W4", value: 4, isCurrentPeriod: true)
            ]
            
        // YEAR
        case (.year, .volume):
            return [
                ChartDataPoint(label: "Jul", value: 38000, isCurrentPeriod: false),
                ChartDataPoint(label: "Aug", value: 42500, isCurrentPeriod: false),
                ChartDataPoint(label: "Sep", value: 45100, isCurrentPeriod: false),
                ChartDataPoint(label: "Oct", value: 41200, isCurrentPeriod: false),
                ChartDataPoint(label: "Nov", value: 48900, isCurrentPeriod: false),
                ChartDataPoint(label: "Dec", value: 51400, isCurrentPeriod: true)
            ]
        case (.year, .duration):
            return [
                ChartDataPoint(label: "Jul", value: 620, isCurrentPeriod: false),
                ChartDataPoint(label: "Aug", value: 680, isCurrentPeriod: false),
                ChartDataPoint(label: "Sep", value: 710, isCurrentPeriod: false),
                ChartDataPoint(label: "Oct", value: 645, isCurrentPeriod: false),
                ChartDataPoint(label: "Nov", value: 740, isCurrentPeriod: false),
                ChartDataPoint(label: "Dec", value: 780, isCurrentPeriod: true)
            ]
        case (.year, .workouts):
            return [
                ChartDataPoint(label: "Jul", value: 13, isCurrentPeriod: false),
                ChartDataPoint(label: "Aug", value: 15, isCurrentPeriod: false),
                ChartDataPoint(label: "Sep", value: 16, isCurrentPeriod: false),
                ChartDataPoint(label: "Oct", value: 14, isCurrentPeriod: false),
                ChartDataPoint(label: "Nov", value: 16, isCurrentPeriod: false),
                ChartDataPoint(label: "Dec", value: 17, isCurrentPeriod: true)
            ]
        }
    }
    
    var formattedTotalForPeriod: String {
        let total = chartPoints.reduce(0) { $0 + $1.value }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let formatted = formatter.string(from: NSNumber(value: total)) ?? "\(Int(total))"
        return "\(formatted) \(selectedMetric.unitLabel)"
    }
    
    var formattedAveragePerSession: String {
        let activeBars = chartPoints.filter { $0.value > 0 }
        guard !activeBars.isEmpty else { return "0 \(selectedMetric.unitLabel)" }
        let avg = activeBars.reduce(0) { $0 + $1.value } / Double(activeBars.count)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = selectedMetric == .workouts ? 1 : 0
        let formatted = formatter.string(from: NSNumber(value: avg)) ?? "\(Int(avg))"
        return "\(formatted) \(selectedMetric.unitLabel)"
    }
    
    // Muscle Balance Data
    
    var muscleBalance: [MuscleBalanceItem] {
        let multiplier: Int = {
            switch selectedRange {
            case .week:  return 1
            case .month: return 4
            case .year:  return 24
            }
        }()
        
        return [
            MuscleBalanceItem(
                muscleGroup: "Glutes",
                setsCount: 14 * multiplier,
                percentage: 0.34,
                color: .brandPink
            ),
            MuscleBalanceItem(
                muscleGroup: "Legs",
                setsCount: 11 * multiplier,
                percentage: 0.27,
                color: Color(red: 1.0, green: 0.45, blue: 0.35)
            ),
            MuscleBalanceItem(
                muscleGroup: "Back",
                setsCount: 7 * multiplier,
                percentage: 0.17,
                color: Color(red: 0.55, green: 0.42, blue: 0.92)
            ),
            MuscleBalanceItem(
                muscleGroup: "Shoulders",
                setsCount: 5 * multiplier,
                percentage: 0.12,
                color: Color(red: 0.25, green: 0.72, blue: 0.65)
            ),
            MuscleBalanceItem(
                muscleGroup: "Core",
                setsCount: 4 * multiplier,
                percentage: 0.10,
                color: Color(red: 0.95, green: 0.68, blue: 0.22)
            )
        ]
    }
}