import SwiftUI

enum PlansLibraryTab: String, CaseIterable, Identifiable {
    case myPlans = "My plans"
    case favorites = "Favorites"
    case discover = "Discover"
    
    var id: String { rawValue }
}

@Observable
final class PlansViewModel {
    var plans: [WorkoutPlan] = []
    var discoverPlans: [WorkoutPlan] = []
    var selectedTab: PlansLibraryTab = .myPlans
    var favoritePlanIds: Set<String> = ["plan_1", "plan_2"]
    var isLoading: Bool = false
    var errorMessage: String?
    
    init() {
        loadSamplePlans()
    }
    
    var displayedPlans: [WorkoutPlan] {
        switch selectedTab {
        case .myPlans:
            return plans
        case .favorites:
            let allAvailable = plans + discoverPlans.filter { disc in
                !plans.contains(where: { $0.id == disc.id })
            }
            return allAvailable.filter { favoritePlanIds.contains($0.id) }
        case .discover:
            return discoverPlans
        }
    }
    
    func isFavorite(_ plan: WorkoutPlan) -> Bool {
        favoritePlanIds.contains(plan.id)
    }
    
    func toggleFavorite(_ plan: WorkoutPlan) {
        if favoritePlanIds.contains(plan.id) {
            favoritePlanIds.remove(plan.id)
        } else {
            favoritePlanIds.insert(plan.id)
        }
        
        Task {
            await persistFavoriteStatus(planId: plan.id, isFavorite: favoritePlanIds.contains(plan.id))
        }
    }
    
    func cardBackgroundColor(for index: Int) -> Color {
        switch index % 3 {
        case 0: return Color.planSoftPink
        case 1: return Color.explorePeach
        default: return Color.exploreLilac
        }
    }
    
    func loadSamplePlans() {
        plans = [
            WorkoutPlan(
                id: "plan_1",
                name: "Glutes & Core",
                description: "Focused hypertrophy session for glutes, hamstrings and core.",
                daysPerWeek: 3,
                estimatedMinutes: 45,
                focusAreas: ["Glutes", "Legs", "Core"],
                exercises: [
                    PlannedExercise(
                        id: "pe_1",
                        exercise: Exercise(
                            id: "ex_1",
                            name: "Hip Thrust",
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
                            instructions: "1. Hold dumbbell close to chest.\n2. Lower hips vertically.",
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
                            name: "Dead Bug",
                            muscleGroup: "core",
                            instructions: "1. Press lower back into floor.\n2. Extend opposite arm and leg.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "10 / side",
                        restSeconds: 60
                    ),
                    PlannedExercise(
                        id: "pe_4",
                        exercise: Exercise(
                            id: "ex_4",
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
                        id: "pe_5",
                        exercise: Exercise(
                            id: "ex_5",
                            name: "Cable Kickbacks",
                            muscleGroup: "glutes",
                            instructions: "1. Kick heel back and squeeze glute at peak contraction.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "15 / leg",
                        restSeconds: 60
                    ),
                    PlannedExercise(
                        id: "pe_6",
                        exercise: Exercise(
                            id: "ex_6",
                            name: "Plank Hold",
                            muscleGroup: "core",
                            instructions: "1. Keep elbows under shoulders and core braced.",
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
            ),
            WorkoutPlan(
                id: "plan_2",
                name: "Full Body Sculpt",
                description: "Balanced full-body strength and metabolic conditioning.",
                daysPerWeek: 3,
                estimatedMinutes: 55,
                focusAreas: ["Full Body", "Core"],
                exercises: [
                    PlannedExercise(
                        id: "pe_7",
                        exercise: Exercise(
                            id: "ex_2",
                            name: "Goblet Squat",
                            muscleGroup: "legs",
                            instructions: "1. Hold dumbbell close to chest.\n2. Squat deep with upright torso.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 4,
                        reps: "12",
                        restSeconds: 75
                    ),
                    PlannedExercise(
                        id: "pe_8",
                        exercise: Exercise(
                            id: "ex_5",
                            name: "Shoulder Press",
                            muscleGroup: "shoulders",
                            instructions: "1. Press overhead while keeping ribs stacked above hips.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "10",
                        restSeconds: 60
                    )
                ],
                isActive: false
            ),
            WorkoutPlan(
                id: "plan_3",
                name: "Pilates Reset",
                description: "Low-impact core stability, posture and mobility flow.",
                daysPerWeek: 2,
                estimatedMinutes: 30,
                focusAreas: ["Core", "Mobility"],
                exercises: [
                    PlannedExercise(
                        id: "pe_9",
                        exercise: Exercise(
                            id: "ex_3",
                            name: "Dead Bug",
                            muscleGroup: "core",
                            instructions: "1. Move slowly with controlled breath.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "12 / side",
                        restSeconds: 45
                    )
                ],
                isActive: false
            ),
            WorkoutPlan(
                id: "plan_4",
                name: "Upper Body Glow",
                description: "Sculpting session for back, shoulders and arms.",
                daysPerWeek: 2,
                estimatedMinutes: 40,
                focusAreas: ["Back", "Shoulders", "Arms"],
                exercises: [
                    PlannedExercise(
                        id: "pe_10",
                        exercise: Exercise(
                            id: "ex_6",
                            name: "Cable Row",
                            muscleGroup: "back",
                            instructions: "1. Pull handle toward lower ribs and squeeze shoulder blades.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 4,
                        reps: "12",
                        restSeconds: 60
                    ),
                    PlannedExercise(
                        id: "pe_11",
                        exercise: Exercise(
                            id: "ex_5",
                            name: "Shoulder Press",
                            muscleGroup: "shoulders",
                            instructions: "1. Press overhead while keeping ribs stacked above hips.",
                            mediaUrl: nil,
                            mediaType: "photo",
                            isFavorite: false
                        ),
                        sets: 3,
                        reps: "8-10",
                        restSeconds: 60
                    )
                ],
                isActive: false
            )
        ]
        
        discoverPlans = [
            WorkoutPlan(
                id: "disc_1",
                name: "Hourglass Glute Builder",
                description: "4-week progressive glute & hamstring specialization.",
                daysPerWeek: 3,
                estimatedMinutes: 50,
                focusAreas: ["Glutes", "Hamstrings"],
                exercises: plans.first?.exercises ?? [],
                isActive: false
            ),
            WorkoutPlan(
                id: "disc_2",
                name: "Luteal Phase Low-Impact",
                description: "Gentle strength & mobility tailored for lower energy days.",
                daysPerWeek: 2,
                estimatedMinutes: 35,
                focusAreas: ["Mobility", "Core"],
                exercises: plans.last?.exercises ?? [],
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
            estimatedMinutes: max(20, selectedExercises.count * 10),
            focusAreas: uniqueGroups.isEmpty ? ["Full Body"] : uniqueGroups,
            exercises: plannedExercises,
            isActive: plans.isEmpty
        )
        
        plans.insert(newPlan, at: 0)
        
        Task {
            await persistNewPlan(newPlan)
        }
    }
    
    func updatePlan(_ updatedPlan: WorkoutPlan) {
        if let index = plans.firstIndex(where: { $0.id == updatedPlan.id }) {
            plans[index] = updatedPlan
        }
        
        Task {
            await persistUpdatedPlan(updatedPlan)
        }
    }
    
    func setActivePlan(_ plan: WorkoutPlan) {
        for index in plans.indices {
            plans[index].isActive = (plans[index].id == plan.id)
        }
    }
    
    func deletePlan(_ plan: WorkoutPlan) {
        plans.removeAll { $0.id == plan.id }
        favoritePlanIds.remove(plan.id)
        
        Task {
            await deleteRemotePlan(id: plan.id)
        }
    }
    
    @MainActor
    func loadPlans() async {
        // Placeholder ready to swap with GET /plans endpoint (user plans, favorites & discover templates)
    }
    
    @MainActor
    func persistNewPlan(_ plan: WorkoutPlan) async {
        // Placeholder ready to swap with POST /plans endpoint
    }
    
    @MainActor
    func persistUpdatedPlan(_ plan: WorkoutPlan) async {
        // Placeholder ready to swap with PUT /plans/:id endpoint
    }
    
    @MainActor
    func persistFavoriteStatus(planId: String, isFavorite: Bool) async {
        // Placeholder ready to swap with PATCH /plans/:id/favorite endpoint
    }
    
    @MainActor
    func deleteRemotePlan(id: String) async {
        // Placeholder ready to swap with DELETE /plans/:id endpoint
    }
}