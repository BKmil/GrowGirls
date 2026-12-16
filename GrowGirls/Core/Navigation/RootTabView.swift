import SwiftUI

struct RootTabView: View {
    @State private var selectedTab: TabItem = .home
    @State private var workoutPlan: WorkoutPlan?
    
    var body: some View {
        Group {
            switch selectedTab {
            case .home:
                NavigationStack {
                    HomeView(onStartWorkout: startWorkout) {
                        selectedTab = .profile
                    }
                }
            case .plans:
                NavigationStack {
                    PlansListView(onStartPlan: startWorkout)
                }
            case .calendar:
                NavigationStack {
                    CalendarView()
                }
            case .profile:
                NavigationStack {
                    ProfileView()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            CustomTabBar(selectedTab: $selectedTab) {
                startWorkout(.emptyQuickWorkout)
            }
            .padding(.top, 22)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .ignoresSafeArea(edges: .bottom)
        .fullScreenCover(item: $workoutPlan) { plan in
            ActiveWorkoutView(plan: plan)
        }
    }

    private func startWorkout(_ plan: WorkoutPlan?) {
        workoutPlan = plan ?? .emptyQuickWorkout
    }
}