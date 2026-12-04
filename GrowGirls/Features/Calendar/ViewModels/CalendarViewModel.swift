import SwiftUI

enum CyclePhase: String, CaseIterable {
    case menstrual = "Menstrual phase"
    case follicular = "Follicular phase"
    case ovulatory = "Ovulation phase"
    case luteal = "Luteal phase"
    
    var iconName: String {
        switch self {
        case .menstrual: return "drop.fill"
        case .follicular: return "sparkles"
        case .ovulatory: return "sun.max.fill"
        case .luteal: return "moon.stars.fill"
        }
    }
    
    var cardBackgroundColor: Color {
        switch self {
        case .menstrual: return Color.exploreLilac
        case .follicular: return Color.explorePeach
        case .ovulatory: return Color.ovulationMint
        case .luteal: return Color.brandPink.opacity(0.12)
        }
    }
    
    var accentColor: Color {
        switch self {
        case .menstrual: return Color.brandPink
        case .follicular: return Color(red: 0.95, green: 0.50, blue: 0.15)
        case .ovulatory: return Color(red: 0.18, green: 0.68, blue: 0.48)
        case .luteal: return Color(red: 0.55, green: 0.42, blue: 0.92)
        }
    }
    
    var headlineTitle: String {
        switch self {
        case .menstrual:
            return "Honor your rest day"
        case .follicular:
            return "Build your momentum"
        case .ovulatory:
            return "Go for your strong day"
        case .luteal:
            return "Keep a steady pace"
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
            return "Energy levels are naturally lower. Focus on gentle mobility, stretching, light walks, and extra recovery."
        case .follicular:
            return "Rising energy supports great recovery. A solid window for progressive strength work and learning new movements."
        case .ovulatory:
            return "You may feel your strongest today. Prioritize power and great form, and take on a challenge."
        case .luteal:
            return "Fatigue can set in a bit sooner. Opt for steady cardio, moderate weights, and slightly longer rest."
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
    var periodDays: Set<Date> = []
    var isLoading: Bool = false
    
    private let calendar = Calendar.current
    private let averageCycleLength: Int = 28
    
    init() {
        loadSampleCalendarData()
    }
    
    var workoutsForSelectedDate: [ScheduledWorkout] {
        scheduledWorkouts.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }
    
    var selectedDateHeadlineLabel: String {
        selectedDate.formatted(.dateTime.month(.abbreviated).day())
    }
    
    var plannedWorkoutSummaryText: String {
        let todays = workoutsForSelectedDate
        if let first = todays.first {
            return "\(first.plan.name) planned"
        }
        return "No workout planned"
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
        
        Task {
            await persistScheduledWorkout(newSchedule)
        }
    }
    
    func removeScheduledWorkout(id: String) {
        scheduledWorkouts.removeAll { $0.id == id }
        
        Task {
            await deleteScheduledWorkout(id: id)
        }
    }
    
    func toggleCompletion(for id: String) {
        guard let index = scheduledWorkouts.firstIndex(where: { $0.id == id }) else { return }
        scheduledWorkouts[index].isCompleted.toggle()
    }
    
    func isPeriodDay(_ date: Date) -> Bool {
        periodDays.contains(calendar.startOfDay(for: date))
    }
    
    func isOvulationWindowDay(_ date: Date) -> Bool {
        let info = cyclePhaseInfo(for: date)
        return (14...16).contains(info.cycleDay) && !isPeriodDay(date)
    }
    
    func togglePeriodDay(_ date: Date) {
        let normalized = calendar.startOfDay(for: date)
        let isNowPeriod: Bool
        if periodDays.contains(normalized) {
            periodDays.remove(normalized)
            isNowPeriod = false
        } else {
            periodDays.insert(normalized)
            isNowPeriod = true
        }
        
        Task {
            await persistPeriodDay(date: normalized, isPeriod: isNowPeriod)
        }
    }
    
    func cyclePhaseInfo(for date: Date) -> CyclePhaseInfo {
        let targetDay = calendar.startOfDay(for: date)
        
        if isPeriodDay(targetDay) {
            var blockStart = targetDay
            while let prev = calendar.date(byAdding: .day, value: -1, to: blockStart), isPeriodDay(prev) {
                blockStart = prev
            }
            let dayOffset = (calendar.dateComponents([.day], from: blockStart, to: targetDay).day ?? 0) + 1
            return CyclePhaseInfo(phase: .menstrual, cycleDay: max(1, dayOffset))
        }
        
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
        
        return CyclePhaseInfo(phase: .follicular, cycleDay: 8)
    }
    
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
    
    func loadSampleCalendarData() {
        let today = calendar.startOfDay(for: Date())
        selectedDate = today
        currentMonth = today
        
        // Seed 4 period days 15 days before today so today lands on Cycle Day 16 (Ovulation phase) as in mockup
        periodDays.removeAll()
        for offset in -15 ... -12 {
            if let d = calendar.date(byAdding: .day, value: offset, to: today) {
                periodDays.insert(d)
            }
        }
        
        let glutesPlan = WorkoutPlan(
            id: "plan_1",
            name: "Glutes & Core",
            description: "Focused lower body and core strength session.",
            workoutType: .strength,
            daysPerWeek: 3,
            estimatedMinutes: 45,
            focusAreas: ["Glutes", "Core"],
            exercises: [],
            isActive: true
        )
        
        let cardioPlan = WorkoutPlan(
            id: "plan_2",
            name: "Full Body Sculpt",
            description: "High-energy cardio and toning circuit.",
            workoutType: .cardio,
            daysPerWeek: 2,
            estimatedMinutes: 40,
            focusAreas: ["Full Body"],
            exercises: [],
            isActive: false
        )
        
        let mobilityPlan = WorkoutPlan(
            id: "plan_3",
            name: "Pilates Reset",
            description: "Gentle core stability and hip mobility.",
            workoutType: .mobility,
            daysPerWeek: 2,
            estimatedMinutes: 30,
            focusAreas: ["Core", "Mobility"],
            exercises: [],
            isActive: false
        )
        
        scheduledWorkouts = [
            ScheduledWorkout(
                id: "sched_1",
                date: today,
                plan: glutesPlan,
                isCompleted: false
            ),
            ScheduledWorkout(
                id: "sched_2",
                date: calendar.date(byAdding: .day, value: -7, to: today) ?? today,
                plan: glutesPlan,
                isCompleted: true
            ),
            ScheduledWorkout(
                id: "sched_3",
                date: calendar.date(byAdding: .day, value: -18, to: today) ?? today,
                plan: cardioPlan,
                isCompleted: true
            ),
            ScheduledWorkout(
                id: "sched_4",
                date: calendar.date(byAdding: .day, value: 7, to: today) ?? today,
                plan: mobilityPlan,
                isCompleted: false
            )
        ]
    }
    
    @MainActor
    func loadCalendarData() async {
        // Placeholder ready to swap with GET /calendar endpoint (period days & scheduled workouts)
    }
    
    @MainActor
    func persistPeriodDay(date: Date, isPeriod: Bool) async {
        // Placeholder ready to swap with POST / DELETE /calendar/period endpoint
    }
    
    @MainActor
    func persistScheduledWorkout(_ item: ScheduledWorkout) async {
        // Placeholder ready to swap with POST /calendar/schedule endpoint
    }
    
    @MainActor
    func deleteScheduledWorkout(id: String) async {
        // Placeholder ready to swap with DELETE /calendar/schedule/:id endpoint
    }
}