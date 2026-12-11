import SwiftUI

struct WeeklyRingMetric: Identifiable {
    let id = UUID()
    let title: String
    let displayValue: String
    let currentValue: Double
    let targetValue: Double
    let color: Color
    
    var progress: Double {
        guard targetValue > 0 else { return 0 }
        return min(currentValue / targetValue, 1.0)
    }
}

struct WorkoutHistorySummary: Identifiable, Hashable, Codable {
    let id: String
    let planName: String
    let workoutType: WorkoutTypeTag
    let completedAt: Date
    let durationMinutes: Int
    let totalSets: Int
}

@Observable
final class HomeViewModel {
    var userName: String = ""
    var userAvatarUrl: String? = nil
    var scheduledTimeLabel: String = ""
    var todaysWorkout: WorkoutPlan?
    var weeklyMetrics: [WeeklyRingMetric] = []
    var recentHistory: [WorkoutHistorySummary] = []
    var isLoading: Bool = false
    
    var errorMessage: String?

    init() {
        userName = AppState.shared.profile?.name?.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? "there"
    }
    
    var greetingPrefix: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning,"
        case 12..<18: return "Good afternoon,"
        default:      return "Good evening,"
        }
    }
    
    var formattedTodayDate: String {
        Date().formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
    
    func loadDashboard() async {
        guard let accountID = AppState.shared.profile?.id, !isLoading else { return }
        let cacheKey = "dashboard.\(accountID)"
        let cachedPlanKey = "\(cacheKey).plan"
        if let planData = UserDefaults.standard.data(forKey: cachedPlanKey) {
            todaysWorkout = try? JSONDecoder().decode(WorkoutPlan.self, from: planData)
        }
        if let cached = UserDefaults.standard.data(forKey: cacheKey),
           let dashboard = try? WorkoutPlansAPI.decode(Dashboard.self, from: cached) {
            apply(dashboard)
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let data = try await WorkoutPlansAPI.shared.request("dashboard")
            let dashboard = try WorkoutPlansAPI.decode(Dashboard.self, from: data)
            apply(dashboard)
            UserDefaults.standard.set(data, forKey: cacheKey)
            if let scheduled = dashboard.todaysWorkout, !scheduled.isCompleted {
                let planData = try await WorkoutPlansAPI.shared.request("plans/\(scheduled.plan.id)")
                todaysWorkout = try JSONDecoder().decode(WorkoutPlan.self, from: planData)
                UserDefaults.standard.set(planData, forKey: cachedPlanKey)
            } else {
                UserDefaults.standard.removeObject(forKey: cachedPlanKey)
            }
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    private func apply(_ dashboard: Dashboard) {
        recentHistory = dashboard.recentHistory
        let goals = dashboard.weeklyGoals
        weeklyMetrics = [
            metric("Workouts", goals.workouts, .brandPink),
            metric("Minutes", goals.minutes, .typeMobilityPurple),
            metric("Volume (kg)", goals.volumeKg, .typeCardioOrange)
        ]
        let scheduled = dashboard.todaysWorkout
        scheduledTimeLabel = scheduled?.timeLabel ?? "TODAY"
        if todaysWorkout?.id != scheduled?.plan.id || scheduled?.isCompleted == true {
            todaysWorkout = nil
        }
    }

    private func metric(_ title: String, _ goal: Dashboard.Goal, _ color: Color) -> WeeklyRingMetric {
        WeeklyRingMetric(title: title, displayValue: "\(Int(goal.current))/\(Int(goal.target))",
                         currentValue: goal.current, targetValue: goal.target, color: color)
    }

    private struct Dashboard: Decodable {
        let todaysWorkout: Scheduled?
        let weeklyGoals: Goals
        let recentHistory: [WorkoutHistorySummary]

        struct Scheduled: Decodable {
            let timeLabel: String?
            let isCompleted: Bool
            let plan: PlanID
        }

        struct PlanID: Decodable { let id: String }
        struct Goal: Decodable { let current: Double; let target: Double }
        struct Goals: Decodable { let workouts: Goal; let minutes: Goal; let volumeKg: Goal }
    }
}
