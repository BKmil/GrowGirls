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
    var favoritePlanIds: Set<String> = []
    var isLoading = false
    var isSaving = false
    var errorMessage: String?

    private let api = WorkoutPlansAPI.shared

    var displayedPlans: [WorkoutPlan] {
        switch selectedTab {
        case .myPlans:
            return plans
        case .favorites:
            return (plans + discoverPlans).filter { isFavorite($0) }
        case .discover:
            return discoverPlans
        }
    }

    func isFavorite(_ plan: WorkoutPlan) -> Bool {
        favoritePlanIds.contains(plan.id)
    }

    func toggleFavorite(_ plan: WorkoutPlan) async {
        guard !isLoading, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }

        let shouldFavorite = !isFavorite(plan)
        do {
            try await api.setFavorite(shouldFavorite, planID: plan.id)
            if shouldFavorite {
                favoritePlanIds.insert(plan.id)
            } else {
                favoritePlanIds.remove(plan.id)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setActivePlan(_ plan: WorkoutPlan) async {
        guard !isLoading, !isSaving, plans.contains(where: { $0.id == plan.id }) else { return }
        isSaving = true
        defer { isSaving = false }

        var updatedPlan = plan
        updatedPlan.isActive = true
        do {
            _ = try await api.savePlan(updatedPlan, editing: true)
            await loadPlans()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadPlans() async {
        guard !isLoading else { return }
        guard AppState.shared.accessToken != nil else {
            plans = []
            discoverPlans = []
            favoritePlanIds = []
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let entries = try await api.loadPlans()
            plans = entries.filter { !$0.isTemplate }.map(\.plan)
            discoverPlans = entries.filter(\.isTemplate).map(\.plan)
            favoritePlanIds = Set(entries.filter(\.isFavorite).map { $0.plan.id })
        } catch is CancellationError {
            return
        } catch {
            if !Task.isCancelled {
                errorMessage = error.localizedDescription
            }
        }
    }

    func cardBackgroundColor(for index: Int) -> Color {
        switch index % 3 {
        case 0: return Color.planSoftPink
        case 1: return Color.explorePeach
        default: return Color.exploreLilac
        }
    }
}
