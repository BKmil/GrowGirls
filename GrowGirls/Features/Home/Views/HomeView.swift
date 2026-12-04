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

struct WorkoutHistorySummary: Identifiable, Hashable {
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
    
    init() {
        loadSampleDashboardData()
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
    
    func loadSampleDashboardData() {
        let storedFullName = UserDefaults.standard.string(forKey: "user_full_name") ?? "Maya Rose"
        userName = storedFullName.components(separatedBy: " ").first ?? storedFullName
        userAvatarUrl = UserDefaults.standard.string(forKey: "user_avatar_url")
        scheduledTimeLabel = "TODAY · 5:30 PM"
        
        todaysWorkout = WorkoutPlan(
            id: "plan_1",
            name: "Glutes & Core",
            description: "Focused hypertrophy session for glutes, hamstrings and core.",
            workoutType: .strength,
            daysPerWeek: 3,
            estimatedMinutes: 45,
            focusAreas: ["Glutes", "Legs", "Core"],
            exercises: [
                PlannedExercise(
                    id: "pe_1",
                    exercise: Exercise(
                        id: "ex_1",
                        name: "Barbell Hip Thrust",
                        muscleGroup: "glutes",
                        instructions: "1. Rest upper back against bench.\n2. Drive through heels and squeeze glutes at the top.",
                        mediaUrl: nil,
                        mediaType: "photo",
                        isFavorite: true
                    ),
                    sets: 4,
                    reps: "10-12",
                    restSeconds: 90
                ),
                PlannedExercise(
                    id: "pe_2",
                    exercise: Exercise(
                        id: "ex_2",
                        name: "Goblet Squat",
                        muscleGroup: "legs",
                        instructions: "1. Hold dumbbell close to chest.\n2. Lower hips between knees with upright torso.",
                        mediaUrl: nil,
                        mediaType: "photo",
                        isFavorite: false
                    ),
                    sets: 3,
                    reps: "12",
                    restSeconds: 75
                ),
                PlannedExercise(
                    id: "pe_3",
                    exercise: Exercise(
                        id: "ex_3",
                        name: "Romanian Deadlift",
                        muscleGroup: "legs",
                        instructions: "1. Hinge at the hips with soft knees.\n2. Keep bar close to shins.",
                        mediaUrl: nil,
                        mediaType: "photo",
                        isFavorite: true
                    ),
                    sets: 3,
                    reps: "12",
                    restSeconds: 90
                ),
                PlannedExercise(
                    id: "pe_4",
                    exercise: Exercise(
                        id: "ex_4",
                        name: "Cable Kickbacks",
                        muscleGroup: "glutes",
                        instructions: "1. Hinge slightly forward holding rack.\n2. Kick heel back and squeeze glute.",
                        mediaUrl: nil,
                        mediaType: "photo",
                        isFavorite: false
                    ),
                    sets: 3,
                    reps: "15 / leg",
                    restSeconds: 60
                ),
                PlannedExercise(
                    id: "pe_5",
                    exercise: Exercise(
                        id: "ex_5",
                        name: "Dead Bug",
                        muscleGroup: "core",
                        instructions: "1. Press lower back into floor.\n2. Extend opposite arm and leg slowly.",
                        mediaUrl: nil,
                        mediaType: "photo",
                        isFavorite: false
                    ),
                    sets: 3,
                    reps: "10 / side",
                    restSeconds: 45
                ),
                PlannedExercise(
                    id: "pe_6",
                    exercise: Exercise(
                        id: "ex_6",
                        name: "Plank Hold",
                        muscleGroup: "core",
                        instructions: "1. Keep elbows under shoulders and glutes engaged.",
                        mediaUrl: nil,
                        mediaType: "photo",
                        isFavorite: false
                    ),
                    sets: 3,
                    reps: "60 sec",
                    restSeconds: 45
                )
            ],
            isActive: true
        )
        
        weeklyMetrics = [
            WeeklyRingMetric(
                title: "Workouts",
                displayValue: "4/5",
                currentValue: 4,
                targetValue: 5,
                color: .brandPink
            ),
            WeeklyRingMetric(
                title: "Minutes",
                displayValue: "142",
                currentValue: 142,
                targetValue: 220,
                color: .brandPink
            ),
            WeeklyRingMetric(
                title: "Volume",
                displayValue: "3.8k",
                currentValue: 3800,
                targetValue: 5000,
                color: .brandPink
            )
        ]
        
        recentHistory = [
            WorkoutHistorySummary(
                id: "hist_1",
                planName: "Glutes & Core",
                workoutType: .strength,
                completedAt: Date(),
                durationMinutes: 45,
                totalSets: 16
            ),
            WorkoutHistorySummary(
                id: "hist_2",
                planName: "Full Body Sculpt",
                workoutType: .hybrid,
                completedAt: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
                durationMinutes: 52,
                totalSets: 18
            ),
            WorkoutHistorySummary(
                id: "hist_3",
                planName: "Pilates Reset",
                workoutType: .mobility,
                completedAt: Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date(),
                durationMinutes: 31,
                totalSets: 18
            )
        ]
    }
    
    @MainActor
    func loadDashboard() async {
        // Placeholder ready to swap with GET /dashboard endpoint (profile info, today's workout, weekly goals)
    }
}