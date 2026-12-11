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
    
    var errorMessage: String?
    private var isSaving = false
    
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
        let body = ["planId": plan.id, "date": ProfileDetails.dateFormat.string(from: date)]
        changeCalendar("calendar/schedule", method: "POST", body: try? JSONEncoder().encode(body))
    }

    func removeScheduledWorkout(id: String) {
        changeCalendar("calendar/schedule/\(id)", method: "DELETE")
    }

    func toggleCompletion(for id: String) {
        guard let item = scheduledWorkouts.first(where: { $0.id == id }) else { return }
        let body = ["isCompleted": !item.isCompleted]
        changeCalendar("calendar/schedule/\(id)", method: "PATCH", body: try? JSONEncoder().encode(body))
    }

    func isPeriodDay(_ date: Date) -> Bool {
        periodDays.contains(calendar.startOfDay(for: date))
    }
    
    func isOvulationWindowDay(_ date: Date) -> Bool {
        guard let info = cyclePhaseInfo(for: date) else { return false }
        return (14...16).contains(info.cycleDay) && !isPeriodDay(date)
    }
    
    func togglePeriodDay(_ date: Date) {
        let day = ProfileDetails.dateFormat.string(from: date)
        if isPeriodDay(date) {
            changeCalendar("calendar/period/\(day)", method: "DELETE")
        } else {
            changeCalendar("calendar/period", method: "POST", body: try? JSONEncoder().encode(["date": day]))
        }
    }

    func cyclePhaseInfo(for date: Date) -> CyclePhaseInfo? {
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
        
        return nil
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
    
    func loadCalendarData() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let data = try await WorkoutPlansAPI.shared.request("calendar")
            let calendar = try JSONDecoder().decode(CalendarResponse.self, from: data)
            let plans = try await WorkoutPlansAPI.shared.loadPlans()
            let plansByID = Dictionary(uniqueKeysWithValues: plans.map { ($0.plan.id, $0.plan) })
            let formatter = ProfileDetails.dateFormat
            periodDays = Set(calendar.periodDays.compactMap { formatter.date(from: $0) })
            scheduledWorkouts = calendar.scheduledWorkouts.compactMap { item in
                guard let date = formatter.date(from: item.date), let plan = plansByID[item.plan.id] else { return nil }
                return ScheduledWorkout(id: item.id, date: date, plan: plan,
                                        isCompleted: item.isCompleted, timeLabel: item.timeLabel)
            }
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    private func changeCalendar(_ path: String, method: String, body: Data? = nil) {
        guard !isSaving, !isLoading else { return }
        isSaving = true
        errorMessage = nil
        Task {
            defer { isSaving = false }
            do {
                _ = try await WorkoutPlansAPI.shared.request(path, method: method, body: body)
                await loadCalendarData()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private struct CalendarResponse: Decodable {
        let periodDays: [String]
        let scheduledWorkouts: [Schedule]
        struct Schedule: Decodable {
            let id: String
            let date: String
            let isCompleted: Bool
            let timeLabel: String?
            let plan: PlanID
        }
        struct PlanID: Decodable { let id: String }
    }
}
