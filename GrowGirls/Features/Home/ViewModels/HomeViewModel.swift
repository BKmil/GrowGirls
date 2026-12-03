import SwiftUI

struct WeeklyRingMetric: Identifiable {
    let id = UUID()
    let title: String
    let currentValue: Int
    let targetValue: Int
    let unit: String
    let color: Color
    let iconName: String
    
    var progress: Double {
        guard targetValue > 0 else { return 0 }
        return min(Double(currentValue) / Double(targetValue), 1.0)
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
    var userName: String = "User"
    var todaysWorkout: WorkoutPlan?
    var weeklyMetrics: [WeeklyRingMetric] = []
    var recentHistory: [WorkoutHistorySummary] = []
    
    init() {
        loadDashboardData()
    }
    
    var greetingTitle: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning"
        case 12..<18: return "Good afternoon"
        default:      return "Good evening"
        }
    }
    
    var formattedTodayDate: String {
        Date().formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
    
    func loadDashboardData() {
        // Default today's scheduled/active workout
        todaysWorkout = WorkoutPlan(
            id: "plan_1",
            name: "Glutes & Lower Body",
            description: "Focused hypertrophy session for glutes, hamstrings and quads.",
            workoutType: .strength,
            daysPerWeek: 3,
            estimatedMinutes: 55,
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
                        name: "Bulgarian Split Squat",
                        muscleGroup: "legs",
                        instructions: "1. Place rear foot on bench.\n2. Lower hips vertically.",
                        mediaUrl: nil,
                        mediaType: "video",
                        isFavorite: false
                    ),
                    sets: 3,
                    reps: "10 / leg",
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
                )
            ],
            isActive: true
        )
        
        // Weekly circular ring targets
        weeklyMetrics = [
            WeeklyRingMetric(
                title: "Workouts",
                currentValue: 3,
                targetValue: 4,
                unit: "sessions",
                color: .brandPink,
                iconName: "flame.fill"
            ),
            WeeklyRingMetric(
                title: "Active Time",
                currentValue: 145,
                targetValue: 180,
                unit: "min",
                color: Color(red: 0.55, green: 0.42, blue: 0.92),
                iconName: "clock.fill"
            ),
            WeeklyRingMetric(
                title: "Sets Done",
                currentValue: 36,
                targetValue: 45,
                unit: "sets",
                color: Color(red: 0.25, green: 0.72, blue: 0.65),
                iconName: "checkmark.circle.fill"
            )
        ]
        
        // Sample workout history items
        recentHistory = [
            WorkoutHistorySummary(
                id: "hist_1",
                planName: "Upper Body & Core Sculpt",
                workoutType: .strength,
                completedAt: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date(),
                durationMinutes: 48,
                totalSets: 14
            ),
            WorkoutHistorySummary(
                id: "hist_2",
                planName: "HIIT & Core Burner",
                workoutType: .cardio,
                completedAt: Calendar.current.date(byAdding: .day, value: -4, to: Date()) ?? Date(),
                durationMinutes: 35,
                totalSets: 10
            ),
            WorkoutHistorySummary(
                id: "hist_3",
                planName: "Full Body Mobility Flow",
                workoutType: .mobility,
                completedAt: Calendar.current.date(byAdding: .day, value: -6, to: Date()) ?? Date(),
                durationMinutes: 30,
                totalSets: 8
            )
        ]
    }
}