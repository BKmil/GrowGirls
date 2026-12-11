import SwiftUI

struct PlansListView: View {
    @State private var viewModel = PlansViewModel()
    @State private var selectedPlan: WorkoutPlan?
    @State private var isShowingCreatePlan = false
    @State private var planToEdit: WorkoutPlan?
    @Environment(\.dismiss) private var dismiss
    
    var onStartPlan: ((WorkoutPlan) -> Void)? = nil
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 18) {
                headerView
                tabPillsRow

                if viewModel.isLoading && viewModel.displayedPlans.isEmpty {
                    ProgressView("Loading plans")
                    Spacer()
                } else if let error = viewModel.errorMessage {
                    Text(error).foregroundStyle(.red)
                    Button("Reload plans") {
                        Task { await viewModel.loadPlans() }
                    }
                    .disabled(viewModel.isLoading || viewModel.isSaving)
                    Spacer()
                } else if viewModel.displayedPlans.isEmpty {
                    emptyStateView
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            ForEach(Array(viewModel.displayedPlans.enumerated()), id: \.element.id) { index, plan in
                                WorkoutPlanCardView(
                                    plan: plan,
                                    backgroundColor: viewModel.cardBackgroundColor(for: index),
                                    isFavorite: viewModel.isFavorite(plan),
                                    onToggleFavorite: {
                                        Task { await viewModel.toggleFavorite(plan) }
                                    }
                                )
                                .onTapGesture {
                                    selectedPlan = plan
                                }
                                .contextMenu {
                                    Button {
                                        onStartPlan?(plan)
                                    } label: {
                                        Label("Start workout", systemImage: "play.fill")
                                    }
                                    
                                    if viewModel.plans.contains(where: { $0.id == plan.id }) {
                                        Button {
                                            Task { await viewModel.setActivePlan(plan) }
                                        } label: {
                                            Label("Set as active plan", systemImage: "checkmark.circle")
                                        }
                                        Button {
                                            planToEdit = plan
                                        } label: {
                                            Label("Edit plan", systemImage: "pencil")
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 2)
                        .padding(.bottom, 160)
                    }
                }
            }
            
            floatingCreateButton
                .disabled(viewModel.isLoading || viewModel.isSaving || viewModel.errorMessage != nil)
        }
        .navigationBarHidden(true)
        .task {
            await viewModel.loadPlans()
        }
        .navigationDestination(item: $selectedPlan) { plan in
            PlanDetailView(
                plan: plan,
                onStartWorkout: { onStartPlan?(plan) }
            )
        }
        .sheet(isPresented: $isShowingCreatePlan) {
            CreateRoutineView(makeActive: viewModel.plans.isEmpty) {
                Task { await viewModel.loadPlans() }
            }
        }
        .sheet(item: $planToEdit) { plan in
            CreateRoutineView(editingPlan: plan) {
                Task { await viewModel.loadPlans() }
            }
        }
    }
    
    private var headerView: some View {
        HStack(spacing: 14) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
            
            Text("Workout plans")
                .font(.title2.bold())
                .foregroundColor(.primary)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var tabPillsRow: some View {
        HStack(spacing: 10) {
            ForEach(PlansLibraryTab.allCases) { tab in
                let isSelected = viewModel.selectedTab == tab
                
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        viewModel.selectedTab = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.subheadline.weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : .primary.opacity(0.65))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(isSelected ? Color.brandPink : Color.white)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? Color.clear : Color.gray.opacity(0.14), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
    }
    
    private var floatingCreateButton: some View {
        Button {
            isShowingCreatePlan = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 56, height: 56)
                .background(Color.brandPink)
                .clipShape(Circle())
                .shadow(color: Color.brandPink.opacity(0.35), radius: 10, y: 4)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 98)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.brandPink.opacity(0.12))
                    .frame(width: 68, height: 68)
                
                Image(systemName: viewModel.selectedTab == .favorites ? "heart" : "list.bullet.clipboard")
                    .font(.system(size: 28))
                    .foregroundColor(.brandPink)
            }
            
            Text(viewModel.selectedTab == .favorites ? "No favorite plans yet" : "No workout plans yet")
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            Text(
                viewModel.selectedTab == .favorites
                ? "Tap the heart icon on any plan to keep it in your favorites."
                : "Tap the + button to build your first custom routine."
            )
            .font(.subheadline)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
            
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 100)
    }
}

struct WorkoutPlanCardView: View {
    let plan: WorkoutPlan
    let backgroundColor: Color
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    
    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text(plan.name)
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text("\(plan.exercises.count) exercises · \(plan.estimatedMinutes) min")
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(isFavorite ? .brandPink : .secondary.opacity(0.6))
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .contentShape(RoundedRectangle(cornerRadius: 22))
    }
}

struct PlanDetailView: View {
    let plan: WorkoutPlan
    var onStartWorkout: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                    }
                    
                    Text(plan.name)
                        .font(.title3.bold())
                        .lineLimit(1)
                        .padding(.leading, 8)
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 0) {
                            statColumn(value: "\(plan.daysPerWeek)x", label: "Per week")
                            Divider().frame(height: 30)
                            statColumn(value: "\(plan.estimatedMinutes)m", label: "Duration")
                            Divider().frame(height: 30)
                            statColumn(value: "\(plan.exercises.count)", label: "Exercises")
                        }
                        .padding(.vertical, 16)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
                        
                        Text("Exercises")
                            .font(.headline.bold())
                            .padding(.top, 4)
                        
                        ForEach(Array(plan.exercises.enumerated()), id: \.element.id) { index, item in
                            HStack(spacing: 14) {
                                Text("\(index + 1)")
                                    .font(.caption.bold())
                                    .foregroundColor(.brandPink)
                                    .frame(width: 28, height: 28)
                                    .background(Color.brandPink.opacity(0.12))
                                    .clipShape(Circle())
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.exercise.name)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.primary)
                                    
                                    Text("\(item.sets) sets × \(item.reps) • \(item.restSeconds)s rest")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Text(item.exercise.muscleGroup.capitalized)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.appBackground)
                                    .clipShape(Capsule())
                            }
                            .padding(14)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }

                Button(action: onStartWorkout) {
                    Text("Start this workout")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.brandPink)
                        .clipShape(Capsule())
                        .shadow(color: Color.brandPink.opacity(0.3), radius: 8, y: 4)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
        .navigationBarHidden(true)
    }
    
    private func statColumn(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.bold())
                .foregroundColor(.primary)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
