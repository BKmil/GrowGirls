import SwiftUI

struct CreateRoutineView: View {
    @State private var viewModel: RoutineBuilderViewModel
    @Environment(\.dismiss) private var dismiss
    
    let makeActive: Bool
    let onSaveRoutine: () -> Void

    init(editingPlan: WorkoutPlan? = nil, makeActive: Bool = false, onSaveRoutine: @escaping () -> Void) {
        _viewModel = State(initialValue: RoutineBuilderViewModel(editingPlan: editingPlan))
        self.makeActive = makeActive
        self.onSaveRoutine = onSaveRoutine
    }
    
    private let firstMuscleRow: [BuilderMuscleGroup] = [.glutes, .legs, .hamstrings, .core]
    private let secondMuscleRow: [BuilderMuscleGroup] = [.chest, .back, .shoulders, .arms]
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerBar
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        planNameCard
                        Picker("Workout type", selection: $viewModel.selectedType) {
                            ForEach(WorkoutTypeTag.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        if !viewModel.plannedExercises.isEmpty {
                            selectedExercisesSection
                        }
                        if let error = viewModel.errorMessage {
                            Text(error).foregroundStyle(.red)
                            Button("Reload exercises") {
                                Task { await viewModel.loadExerciseCatalog() }
                            }
                            .disabled(viewModel.isLoading)
                        }
                        if viewModel.isLoading {
                            ProgressView("Loading exercises")
                        }
                        muscleGroupSelectorSection
                        exercisesListSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .navigationBarHidden(true)
        .interactiveDismissDisabled(viewModel.isSaving)
        .task {
            await viewModel.loadExerciseCatalog()
        }
    }
    
    private var headerBar: some View {
        HStack {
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
            .disabled(viewModel.isSaving)
            
            Text(viewModel.isEditingMode ? "Edit plan" : "Build a plan")
                .font(.title2.bold())
                .foregroundColor(.primary)
                .padding(.leading, 8)
            
            Spacer()
            
            Button {
                Task {
                    guard await viewModel.savePlan(makeActive: makeActive) else { return }
                    onSaveRoutine()
                    dismiss()
                }
            } label: {
                Text("Save")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(viewModel.isFormValid ? Color.brandPink : Color.brandPink.opacity(0.4))
            }
            .disabled(!viewModel.isFormValid || viewModel.isSaving)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var planNameCard: some View {
        TextField("My sculpt plan", text: $viewModel.routineName)
            .font(.headline.bold())
            .foregroundColor(.primary)
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.gray.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.02), radius: 6, y: 2)
    }
    
    private var selectedExercisesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Selected exercises").font(.headline)
            ForEach(Array(viewModel.plannedExercises.enumerated()), id: \.element.id) { index, exercise in
                VStack(alignment: .leading, spacing: 8) {
                    Text(exercise.exercise.name).font(.subheadline.bold())
                    HStack {
                        Button { viewModel.decrementSets(for: exercise.id) } label: {
                            Image(systemName: "minus.circle")
                        }
                        .accessibilityLabel("Remove a set")
                        .disabled(exercise.sets <= 1)
                        Text("\(exercise.sets) sets")
                        Button { viewModel.incrementSets(for: exercise.id) } label: {
                            Image(systemName: "plus.circle")
                        }
                        .accessibilityLabel("Add a set")
                        .disabled(exercise.sets >= 20)
                        Spacer()
                        Button {
                            viewModel.moveExercises(from: IndexSet(integer: index), to: index - 1)
                        } label: { Image(systemName: "arrow.up") }
                        .accessibilityLabel("Move up")
                        .disabled(index == 0)
                        Button {
                            viewModel.moveExercises(from: IndexSet(integer: index), to: index + 2)
                        } label: { Image(systemName: "arrow.down") }
                        .accessibilityLabel("Move down")
                        .disabled(index + 1 == viewModel.plannedExercises.count)
                        Button(role: .destructive) {
                            viewModel.removeExercise(id: exercise.id)
                        } label: { Image(systemName: "trash") }
                        .accessibilityLabel("Remove exercise")
                    }
                    .buttonStyle(.borderless)
                }
                .padding()
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var muscleGroupSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Muscle group")
                .font(.caption.bold())
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(firstMuscleRow) { group in
                        muscleGroupPill(group)
                    }
                }
                
                HStack(spacing: 8) {
                    ForEach(secondMuscleRow) { group in
                        muscleGroupPill(group)
                    }
                }
            }
        }
    }
    
    private func muscleGroupPill(_ group: BuilderMuscleGroup) -> some View {
        let isSelected = viewModel.selectedMuscleGroup == group
        
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                viewModel.selectedMuscleGroup = group
            }
        } label: {
            Text(group.rawValue)
                .font(.caption.weight(isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : .primary.opacity(0.65))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(isSelected ? Color.brandPink : Color.white)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Color.clear : Color.gray.opacity(0.14), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
    
    private var exercisesListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.selectedMuscleGroup.sectionHeaderTitle)
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                ForEach(viewModel.filteredCatalogExercises) { exercise in
                    let isSelected = viewModel.isExerciseSelected(exercise)
                    
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            viewModel.toggleExerciseSelection(exercise)
                        }
                    } label: {
                        HStack(spacing: 14) {
                            exerciseThumbnailView(for: exercise)
                            
                            Text(exercise.name)
                                .font(.subheadline.bold())
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            ZStack {
                                Circle()
                                    .fill(isSelected ? Color.brandPink : Color.brandPink.opacity(0.12))
                                    .frame(width: 30, height: 30)
                                
                                Image(systemName: isSelected ? "checkmark" : "plus")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(isSelected ? .white : Color.brandPink)
                            }
                        }
                        .padding(12)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(isSelected ? Color.brandPink.opacity(0.28) : Color.gray.opacity(0.08), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.02), radius: 5, y: 2)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private func exerciseThumbnailView(for exercise: Exercise) -> some View {
        Group {
            if let url = exercise.resolvedMediaURL, exercise.mediaType != "video" {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    thumbnailPlaceholder
                }
            } else {
                thumbnailPlaceholder
            }
        }
        .frame(width: 48, height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var thumbnailPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.brandPink.opacity(0.12))
            
            Image(systemName: "dumbbell.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.brandPink)
        }
    }
}
