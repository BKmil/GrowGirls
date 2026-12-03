import SwiftUI

@Observable
final class PlansViewModel {
    var plans: [WorkoutPlan] = []
    var isLoading: Bool = false
    var errorMessage: String?
    
    init() {
        loadSamplePlans()
    }
    
    func loadSamplePlans() {
        plans = [
            WorkoutPlan(
                id: "plan_1",
                name: "Glutes & Lower Body",
                description: "Focused hypertrophy session for glutes, hamstrings and quads.",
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
                            instructions: "1. Place rear foot on bench.\n2. Lower hips vertically keeping torso slightly leaned forward.",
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
            ),
            WorkoutPlan(
                id: "plan_2",
                name: "Upper Body & Core Sculpt",
                description: "Balanced push & pull session with core finisher.",
                daysPerWeek: 2,
                estimatedMinutes: 45,
                focusAreas: ["Back", "Shoulders", "Core"],
                exercises: [
                    PlannedExercise(
                        id: "pe_4",
                        exercise: Exercise(
                            id: "ex_4",
                            name: "Lat Pulldown",
                            muscleGroup: "back",
                            instructions: "1. Grip bar slightly wider than shoulders.\n2. Pull bar down to upper chest.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "12",
                        restSeconds: 60
                    ),
                    PlannedExercise(
                        id: "pe_5",
                        exercise: Exercise(
                            id: "ex_5",
                            name: "Dumbbell Shoulder Press",
                            muscleGroup: "shoulders",
                            instructions: "1. Press dumbbells overhead without arching lower back.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "10-12",
                        restSeconds: 60
                    )
                ],
                isActive: false
            )
        ]
    }
    
    func addPlan(name: String, daysPerWeek: Int, selectedExercises: [Exercise]) {
        let plannedExercises = selectedExercises.enumerated().map { index, exercise in
            PlannedExercise(
                id: "pe_\(UUID().uuidString.prefix(8))_\(index)",
                exercise: exercise,
                sets: 3,
                reps: "10-12",
                restSeconds: 60
            )
        }
        
        let uniqueGroups = Array(Set(selectedExercises.map { $0.muscleGroup.capitalized })).sorted()
        
        let newPlan = WorkoutPlan(
            id: "plan_\(UUID().uuidString.prefix(8))",
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: nil,
            daysPerWeek: daysPerWeek,
            estimatedMinutes: max(20, selectedExercises.count * 12),
            focusAreas: uniqueGroups.isEmpty ? ["Full Body"] : uniqueGroups,
            exercises: plannedExercises,
            isActive: plans.isEmpty
        )
        
        plans.insert(newPlan, at: 0)
    }
    
    func setActivePlan(_ plan: WorkoutPlan) {
        for index in plans.indices {
            plans[index].isActive = (plans[index].id == plan.id)
        }
    }
    
    func deletePlan(_ plan: WorkoutPlan) {
        plans.removeAll { $0.id == plan.id }
    }
}