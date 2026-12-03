import SwiftUI

struct CreateRoutineView: View {
    @State private var viewModel = RoutineBuilderViewModel()
    @State private var isShowingExercisePicker = false
    @Environment(\.dismiss) private var dismiss
    
    var onSaveRoutine: (WorkoutPlan) -> Void
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color.appBackground.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    headerView
                    
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            routineNameSection
                            workoutTypeSection
                            frequencySection
                            exercisesSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 110)
                    }
                }
                
                saveRoutineButton
            }
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $isShowingExercisePicker) {
                RoutineExercisePickerView(
                    alreadySelectedIDs: Set(viewModel.plannedExercises.map { $0.exercise.id })
                ) { newlySelected in
                    viewModel.addExercises(newlySelected)
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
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
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("New Routine")
                    .font(.title3.bold())
                
                if !viewModel.plannedExercises.isEmpty {
                    Text("~\(viewModel.estimatedDurationMinutes) min • \(viewModel.plannedExercises.reduce(0) { $0 + $1.sets }) total sets")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.leading, 8)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }
    
    private var routineNameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Routine name")
                .font(.subheadline.bold())
                .foregroundColor(.primary)
            
            TextField("e.g. Lower Body & Glutes", text: $viewModel.routineName)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
        }
    }
    
    private var workoutTypeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Workout type")
                .font(.subheadline.bold())
                .foregroundColor(.primary)
            
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(WorkoutTypeTag.allCases) { type in
                    let isSelected = viewModel.selectedType == type
                    
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            viewModel.selectedType = type
                        }
                    } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? Color.white.opacity(0.25) : type.color.opacity(0.14))
                                    .frame(width: 32, height: 32)
                                
                                Image(systemName: type.iconName)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(isSelected ? .white : type.color)
                            }
                            
                            Text(type.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(isSelected ? .white : .primary)
                            
                            Spacer()
                            
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(isSelected ? type.color : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(isSelected ? Color.clear : type.color.opacity(0.25), lineWidth: 1)
                        )
                        .shadow(color: isSelected ? type.color.opacity(0.25) : .black.opacity(0.03), radius: 6, y: 2)
                    }
                }
            }
        }
    }
    
    private var frequencySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Weekly frequency")
                .font(.subheadline.bold())
                .foregroundColor(.primary)
            
            HStack(spacing: 8) {
                ForEach(1...6, id: \.self) { day in
                    let isSelected = viewModel.daysPerWeek == day
                    Button {
                        viewModel.daysPerWeek = day
                    } label: {
                        Text("\(day)x")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(isSelected ? .white : .primary.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(isSelected ? viewModel.selectedType.color : Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.03), radius: 4, y: 2)
                    }
                }
            }
        }
    }
    
    private var exercisesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Exercises (\(viewModel.plannedExercises.count))")
                    .font(.subheadline.bold())
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button {
                    isShowingExercisePicker = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("Add exercises")
                    }
                    .font(.caption.bold())
                    .foregroundColor(viewModel.selectedType.color)
                }
            }
            
            if viewModel.plannedExercises.isEmpty {
                Button {
                    isShowingExercisePicker = true
                } label: {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(viewModel.selectedType.color.opacity(0.12))
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: "plus")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(viewModel.selectedType.color)
                        }
                        
                        Text("Tap to browse & select exercises")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.primary)
                        
                        Text("Filter by muscle group and select multiple movements")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                            .foregroundColor(viewModel.selectedType.color.opacity(0.35))
                    )
                }
            } else {
                VStack(spacing: 12) {
                    ForEach(Array(viewModel.plannedExercises.enumerated()), id: \.element.id) { index, item in
                        RoutineExerciseSetRow(
                            index: index + 1,
                            item: item,
                            accentColor: viewModel.selectedType.color,
                            onDecrementSets: {
                                withAnimation(.easeInOut(duration: 0.12)) {
                                    viewModel.decrementSets(for: item.id)
                                }
                            },
                            onIncrementSets: {
                                withAnimation(.easeInOut(duration: 0.12)) {
                                    viewModel.incrementSets(for: item.id)
                                }
                            },
                            onRemove: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    viewModel.removeExercise(id: item.id)
                                }
                            }
                        )
                    }
                    
                    Button {
                        isShowingExercisePicker = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.caption.bold())
                            Text("Add more exercises")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundColor(viewModel.selectedType.color)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(viewModel.selectedType.color.opacity(0.3), lineWidth: 1)
                        )
                    }
                    .padding(.top, 4)
                }
            }
        }
    }
    
    private var saveRoutineButton: some View {
        Button {
            let newPlan = viewModel.buildWorkoutPlan()
            onSaveRoutine(newPlan)
            dismiss()
        } label: {
            Text("Save Routine")
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(viewModel.isFormValid ? viewModel.selectedType.color : Color.gray.opacity(0.35))
                .clipShape(Capsule())
                .shadow(color: viewModel.isFormValid ? viewModel.selectedType.color.opacity(0.3) : .clear, radius: 8, y: 4)
        }
        .disabled(!viewModel.isFormValid)
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }
}

// MARK: - Single Exercise Row with +/- Set Adjuster & Remove Button

struct RoutineExerciseSetRow: View {
    let index: Int
    let item: PlannedExercise
    let accentColor: Color
    let onDecrementSets: () -> Void
    let onIncrementSets: () -> Void
    let onRemove: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Text("\(index)")
                    .font(.caption.bold())
                    .foregroundColor(accentColor)
                    .frame(width: 26, height: 26)
                    .background(accentColor.opacity(0.12))
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.exercise.name)
                        .font(.subheadline.bold())
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Text(item.exercise.muscleGroup.capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: onRemove) {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.gray)
                        .frame(width: 32, height: 32)
                        .background(Color.appBackground)
                        .clipShape(Circle())
                }
            }
            
            Divider()
                .overlay(Color.gray.opacity(0.1))
            
            // Set count stepper (- / +)
            HStack {
                Text("Sets")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                HStack(spacing: 14) {
                    Button(action: onDecrementSets) {
                        Image(systemName: "minus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(item.sets > 1 ? .primary : .gray.opacity(0.4))
                            .frame(width: 30, height: 30)
                            .background(Color.appBackground)
                            .clipShape(Circle())
                    }
                    .disabled(item.sets <= 1)
                    
                    Text("\(item.sets)")
                        .font(.subheadline.bold())
                        .foregroundColor(.primary)
                        .frame(minWidth: 22)
                    
                    Button(action: onIncrementSets) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 30, height: 30)
                            .background(accentColor)
                            .clipShape(Circle())
                    }
                    .disabled(item.sets >= 12)
                }
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
    }
}