import SwiftUI

enum CyclePhase: String, CaseIterable {
    case menstrual = "Menstrual Phase"
    case follicular = "Follicular Phase"
    case ovulatory = "Ovulatory Phase"
    case luteal = "Luteal Phase"
    
    var iconName: String {
        switch self {
        case .menstrual: return "drop.fill"
        case .follicular: return "sparkles"
        case .ovulatory: return "sun.max.fill"
        case .luteal: return "moon.stars.fill"
        }
    }
    
    var accentColor: Color {
        switch self {
        case .menstrual: return Color(red: 0.90, green: 0.28, blue: 0.38) // Soft Crimson / Period Rose
        case .follicular: return Color(red: 0.25, green: 0.72, blue: 0.65) // Mint / Fresh Energy
        case .ovulatory: return .brandPink // Peak Brand Pink
        case .luteal: return Color(red: 0.55, green: 0.42, blue: 0.92) // Calm Lavender
        }
    }
    
    var recommendedWorkoutType: WorkoutTypeTag {
        switch self {
        case .menstrual: return .mobility
        case .follicular: return .strength
        case .ovulatory: return .hybrid
        case .luteal: return .cardio
        }
    }
    
    var trainingAdvice: String {
        switch self {
        case .menstrual:
            return "Energy levels are naturally lower. Focus on gentle mobility, stretching, light walks, and prioritizing extra rest."
        case .follicular:
            return "Estrogen is rising and recovery speeds up. Great window for progressive overload, heavier lifts, and learning new movements."
        case .ovulatory:
            return "Peak strength and endurance window. Ideal time for high-intensity hybrid workouts, PR attempts, and dynamic sessions."
        case .luteal:
            return "Body temperature rises and fatigue sets in faster. Opt for steady-state cardio, moderate weights, and longer rest between sets."
        }
    }
}

struct CyclePhaseInfo {
    let phase: CyclePhase
    let cycleDay: Int
}

@Observable
final class CalendarViewModel {
    var selectedDate: Date = Date()
    var currentMonth: Date = Date()
    var scheduledWorkouts: [ScheduledWorkout] = []
    
    // Stores normalized start-of-day timestamps marked as period days
    var periodDays: Set<Date> = []
    
    private let calendar = Calendar.current
    private let averageCycleLength: Int = 28
    
    init() {
        seedInitialData()
    }
    
    // Workouts Management
    
    var workoutsForSelectedDate: [ScheduledWorkout] {
        scheduledWorkouts.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }
    
    func workouts(on date: Date) -> [ScheduledWorkout] {
        scheduledWorkouts.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    func assignPlan(_ plan: WorkoutPlan, to date: Date) {
        let newSchedule = ScheduledWorkout(
            id: "sched_\(UUID().uuidString.prefix(8))",
            date: date,
            plan: plan,
            isCompleted: false
        )
        scheduledWorkouts.append(newSchedule)
    }
    
    func removeScheduledWorkout(id: String) {
        scheduledWorkouts.removeAll { $0.id == id }
    }
    
    func toggleCompletion(for id: String) {
        guard let index = scheduledWorkouts.firstIndex(where: { $0.id == id }) else { return }
        scheduledWorkouts[index].isCompleted.toggle()
    }
    
    // MARK: - Period Tracking & Dynamic Phase Calculation
    
    func isPeriodDay(_ date: Date) -> Bool {
        periodDays.contains(calendar.startOfDay(for: date))
    }
    
    func togglePeriodDay(_ date: Date) {
        let normalized = calendar.startOfDay(for: date)
        if periodDays.contains(normalized) {
            periodDays.remove(normalized)
        } else {
            periodDays.insert(normalized)
        }
    }
    
    /// Calculates the cycle phase dynamically for the currently selected date
    func cyclePhaseInfo(for date: Date) -> CyclePhaseInfo {
        let targetDay = calendar.startOfDay(for: date)
        
        if isPeriodDay(targetDay) {
            // Find the start of the contiguous period block containing `targetDay`
            var blockStart = targetDay
            while let prev = calendar.date(byAdding: .day, value: -1, to: blockStart), isPeriodDay(prev) {
                blockStart = prev
            }
            let dayOffset = (calendar.dateComponents([.day], from: blockStart, to: targetDay).day ?? 0) + 1
            return CyclePhaseInfo(phase: .menstrual, cycleDay: max(1, dayOffset))
        }
        
        // Find the start of the most recent period on or before targetDay
        let pastPeriodDays = periodDays.filter { $0 <= targetDay }.sorted()
        if let latestDay = pastPeriodDays.last {
            var cycleStart = latestDay
            while let prev = calendar.date(byAdding: .day, value: -1, to: cycleStart), isPeriodDay(prev) {
                cycleStart = prev
            }
            
            let daysSinceStart = calendar.dateComponents([.day], from: cycleStart, to: targetDay).day ?? 0
            let cycleDay = (daysSinceStart % averageCycleLength) + 1
            
            let phase: CyclePhase
            switch cycleDay {
            case 1...5:   phase = .menstrual
            case 6...13:  phase = .follicular
            case 14...16: phase = .ovulatory
            default:      phase = .luteal
            }
            
            return CyclePhaseInfo(phase: phase, cycleDay: cycleDay)
        }
        
        // Default fallback if no period days have been logged yet
        return CyclePhaseInfo(phase: .follicular, cycleDay: 8)
    }
    
    // Month Grid Helpers
    
    func changeMonth(by value: Int) {
        if let updated = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = updated
        }
    }
    
    func daysInMonth() -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: currentMonth),
              let firstWeekday = calendar.dateComponents([.weekday], from: monthInterval.start).weekday else {
            return []
        }
        
        // Monday-first grid (Monday = 0 ... Sunday = 6)
        let leadingEmptyDays = (firstWeekday + 5) % 7
        var days: [Date?] = Array(repeating: nil, count: leadingEmptyDays)
        
        var currentDate = monthInterval.start
        while currentDate < monthInterval.end {
            days.append(currentDate)
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: currentDate) else { break }
            currentDate = nextDay
        }
        
        return days
    }
    
    private func seedInitialData() {
        let today = calendar.startOfDay(for: Date())
        // Seed a recent 4-day period ~9 days ago so the user immediately sees cycle phase tracking in action
        for offset in -11 ... -8 {
            if let d = calendar.date(byAdding: .day, value: offset, to: today) {
                periodDays.insert(d)
            }
        }
    }
}