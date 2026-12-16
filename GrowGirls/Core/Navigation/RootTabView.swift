import SwiftUI

struct RootTabView: View {
    @State private var selectedTab: TabItem = .home
    @State private var isWorkoutActive: Bool = false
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
            // Reserve room for the center button, which rises above the bar.
            .padding(.top, 22)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .ignoresSafeArea(edges: .bottom)
        .fullScreenCover(isPresented: $isWorkoutActive) {
            ActiveWorkoutView(plan: workoutPlan)
        }
    }

    private func startWorkout(_ plan: WorkoutPlan?) {
        workoutPlan = plan
        isWorkoutActive = true
    }
}
