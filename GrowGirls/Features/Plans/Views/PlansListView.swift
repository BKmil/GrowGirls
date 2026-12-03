import SwiftUI

struct PlansListView: View {
    @State private var viewModel = PlansViewModel()
    @State private var selectedPlan: WorkoutPlan?
    @State private var isShowingCreatePlan = false
    
    var onStartPlan: ((WorkoutPlan) -> Void)? = nil
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 16) {
                headerView
                
                if viewModel.plans.isEmpty {
                    emptyStateView
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            ForEach(viewModel.plans) { plan in
                                WorkoutPlanCardView(
                                    plan: plan,
                                    onSetActive: {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            viewModel.setActivePlan(plan)
                                        }
                                    },
                                    onStartWorkout: {
                                        onStartPlan?(plan)
                                    }
                                )
                                .onTapGesture {
                                    selectedPlan = plan
                                }
                                .contextMenu {
                                    Button {
                                        viewModel.setActivePlan(plan)
                                    } label: {
                                        Label("Set as active plan", systemImage: "checkmark.circle")
                                    }
                                    
                                    Button(role: .destructive) {
                                        withAnimation {
                                            viewModel.deletePlan(plan)
                                        }
                                    } label: {
                                        Label("Delete plan", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 110) // Space for CustomTabBar
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(item: $selectedPlan) { plan in
            PlanDetailView(
                plan: plan,
                onSetActive: { viewModel.setActivePlan(plan) },
                onStartWorkout: { onStartPlan?(plan) }
            )
        }
        .sheet(isPresented: $isShowingCreatePlan) {
            CreateRoutineView { newPlan in
                var planToInsert = newPlan
                if viewModel.plans.isEmpty {
                    planToInsert.isActive = true
                }
                viewModel.plans.insert(planToInsert, at: 0)
            }
        }
    }
    
    // Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Workout Plans")
                    .font(.title2.bold())
                    .foregroundColor(.primary)
                
                Text("\(viewModel.plans.count) \(viewModel.plans.count == 1 ? "plan" : "plans") saved")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button {
                isShowingCreatePlan = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.brandPink)
                    .clipShape(Circle())
                    .shadow(color: Color.brandPink.opacity(0.3), radius: 6, y: 3)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.brandPink.opacity(0.12))
                    .frame(width: 72, height: 72)
                
                Image(systemName: "list.bullet.clipboard")
                    .font(.system(size: 30))
                    .foregroundColor(.brandPink)
            }
            
            Text("No workout plans yet")
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            Text("Create a custom routine and pick exercises from the library to start tracking.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button {
                isShowingCreatePlan = true
            } label: {
                Text("Create first plan")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 13)
                    .background(Color.brandPink)
                    .clipShape(Capsule())
                    .shadow(color: Color.brandPink.opacity(0.3), radius: 6, y: 3)
            }
            .padding(.top, 4)
            
            Spacer()
        }
        .padding(.bottom, 80)
    }
}

// Single Workout Plan Card

struct WorkoutPlanCardView: View {
    let plan: WorkoutPlan
    let onSetActive: () -> Void
    let onStartWorkout: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Top row: workout type badge + active badge + title
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(plan.workoutType.rawValue.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.6)
                            .foregroundColor(plan.workoutType.color)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(plan.workoutType.color.opacity(0.14))
                            .clipShape(Capsule())
                        
                        if plan.isActive {
                            Text("ACTIVE PLAN")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.6)
                                .foregroundColor(.brandPink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.brandPink.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                    
                    Text(plan.name)
                        .font(.headline.bold())
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.gray.opacity(0.5))
                    .padding(.top, 4)
            }
            
            // Metadata row: days/week, duration, exercise count
            HStack(spacing: 14) {
                Label("\(plan.daysPerWeek)x / week", systemImage: "calendar")
                Label("~\(plan.estimatedMinutes) min", systemImage: "clock")
                Label(plan.exerciseCountText, systemImage: "dumbbell")
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            // Focus area pills
            if !plan.focusAreas.isEmpty {
                HStack(spacing: 8) {
                    ForEach(plan.focusAreas, id: \.self) { area in
                        Text(area)
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.primary.opacity(0.75))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.appBackground)
                            .clipShape(Capsule())
                    }
                }
            }
            
            Divider()
                .overlay(Color.gray.opacity(0.12))
            
            // Bottom action row
            HStack {
                if !plan.isActive {
                    Button(action: onSetActive) {
                        Text("Set active")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)
                    }
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.brandPink)
                        Text("Current routine")
                            .foregroundColor(.secondary)
                    }
                    .font(.caption.weight(.medium))
                }
                
                Spacer()
                
                Button(action: onStartWorkout) {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 10))
                        Text("Start")
                            .font(.caption.bold())
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.brandPink)
                    .clipShape(Capsule())
                }
            }
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(plan.isActive ? Color.brandPink.opacity(0.45) : Color.clear, lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
}

// Plan Detail View

struct PlanDetailView: View {
    let plan: WorkoutPlan
    var onSetActive: () -> Void
    var onStartWorkout: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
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
                        // Summary card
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
                    .padding(.bottom, 100)
                }
            }
            
            Button {
                onStartWorkout()
            } label: {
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
            .padding(.bottom, 16)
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

// Create Plan Sheet (uses ExerciseListView in selection mode)

struct CreatePlanSheet: View {
    @State private var planName: String = ""
    @State private var daysPerWeek: Int = 3
    @State private var selectedExercises: [Exercise] = []
    @State private var isSelectingExercises: Bool = false
    
    @Environment(\.dismiss) private var dismiss
    var onCreate: (String, Int, [Exercise]) -> Void
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color.appBackground.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .frame(width: 40, height: 40)
                                    .background(Color.white)
                                    .clipShape(Circle())
                            }
                            
                            Text("Create Workout Plan")
                                .font(.title3.bold())
                                .padding(.leading, 8)
                            
                            Spacer()
                        }
                        
                        // Plan name
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Plan name")
                                .font(.subheadline.bold())
                            
                            TextField("e.g. Full Body Glow", text: $planName)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        
                        // Days per week
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Days per week")
                                .font(.subheadline.bold())
                            
                            HStack(spacing: 10) {
                                ForEach(1...6, id: \.self) { day in
                                    Button {
                                        daysPerWeek = day
                                    } label: {
                                        Text("\(day)d")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundColor(daysPerWeek == day ? .white : .primary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(daysPerWeek == day ? Color.brandPink : Color.white)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                }
                            }
                        }
                        
                        // Selected exercises list
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Exercises (\(selectedExercises.count))")
                                    .font(.subheadline.bold())
                                
                                Spacer()
                                
                                Button {
                                    isSelectingExercises = true
                                } label: {
                                    Label("Add from library", systemImage: "plus")
                                        .font(.caption.bold())
                                        .foregroundColor(.brandPink)
                                }
                            }
                            
                            if selectedExercises.isEmpty {
                                Button {
                                    isSelectingExercises = true
                                } label: {
                                    HStack {
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundColor(.brandPink)
                                        Text("Select exercises from library")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundColor(.primary.opacity(0.8))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 24)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                            } else {
                                ForEach(selectedExercises) { exercise in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(exercise.name)
                                                .font(.subheadline.bold())
                                            Text(exercise.muscleGroup.capitalized)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Button {
                                            selectedExercises.removeAll { $0.id == exercise.id }
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                        }
                                    }
                                    .padding(14)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 90)
                }
                
                Button {
                    onCreate(planName, daysPerWeek, selectedExercises)
                    dismiss()
                } label: {
                    Text("Save plan")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(isFormValid ? Color.brandPink : Color.gray.opacity(0.35))
                        .clipShape(Capsule())
                }
                .disabled(!isFormValid)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $isSelectingExercises) {
                ExerciseListView(mode: .selection { chosen in
                    for item in chosen where !selectedExercises.contains(where: { $0.id == item.id }) {
                        selectedExercises.append(item)
                    }
                })
            }
        }
    }
    
    private var isFormValid: Bool {
        !planName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !selectedExercises.isEmpty
    }
}