import SwiftUI

struct RoutineExercisePickerView: View {
    @State private var viewModel = ExerciseViewModel()
    @Environment(\.dismiss) private var dismiss
    
    let alreadySelectedIDs: Set<String>
    let onConfirmSelection: ([Exercise]) -> Void
    
    @State private var selectedExercisesMap: [String: Exercise] = [:]
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerView
                searchBar
                muscleGroupPills
                
                if viewModel.isLoading && viewModel.exercises.isEmpty {
                    Spacer()
                    ProgressView()
                        .tint(.brandPink)
                    Spacer()
                } else if viewModel.exercises.isEmpty {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.title2)
                            .foregroundColor(.gray.opacity(0.5))
                        Text("No exercises found")
                            .font(.subheadline.bold())
                        Text("Try a different search term or muscle filter")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            ForEach(viewModel.exercises) { exercise in
                                let isAlreadyInPlan = alreadySelectedIDs.contains(exercise.id)
                                let isSelected = selectedExercisesMap[exercise.id] != nil || isAlreadyInPlan
                                
                                Button {
                                    guard !isAlreadyInPlan else { return }
                                    withAnimation(.easeInOut(duration: 0.14)) {
                                        if selectedExercisesMap[exercise.id] != nil {
                                            selectedExercisesMap.removeValue(forKey: exercise.id)
                                        } else {
                                            selectedExercisesMap[exercise.id] = exercise
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 14) {
                                        exerciseThumbnailView(for: exercise)
                                        
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(exercise.name)
                                                .font(.subheadline.bold())
                                                .foregroundColor(.primary)
                                                .lineLimit(1)
                                            
                                            HStack(spacing: 6) {
                                                Text(exercise.muscleGroup.capitalized)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                
                                                if isAlreadyInPlan {
                                                    Text("• Added")
                                                        .font(.caption2.bold())
                                                        .foregroundColor(.brandPink)
                                                }
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        ZStack {
                                            Circle()
                                                .fill(
                                                    isAlreadyInPlan
                                                    ? Color.brandPink.opacity(0.45)
                                                    : (isSelected ? Color.brandPink : Color.brandPink.opacity(0.12))
                                                )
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
                                            .stroke(
                                                isSelected && !isAlreadyInPlan
                                                ? Color.brandPink.opacity(0.3)
                                                : Color.gray.opacity(0.08),
                                                lineWidth: 1
                                            )
                                    )
                                    .shadow(color: .black.opacity(0.02), radius: 5, y: 2)
                                }
                                .buttonStyle(.plain)
                                .disabled(isAlreadyInPlan)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                    }
                }
            }
            
            if !selectedExercisesMap.isEmpty {
                Button {
                    onConfirmSelection(Array(selectedExercisesMap.values))
                    dismiss()
                } label: {
                    Text("Add \(selectedExercisesMap.count) \(selectedExercisesMap.count == 1 ? "exercise" : "exercises")")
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
        }
        .navigationBarHidden(true)
        .task {
            await viewModel.loadInitialData()
        }
        .onChange(of: viewModel.searchText) {
            Task { await viewModel.filterExercises() }
        }
        .onChange(of: viewModel.selectedMuscleGroup) {
            Task { await viewModel.filterExercises() }
        }
    }
    
    private var headerView: some View {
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
            
            Text("Add exercises")
                .font(.title2.bold())
                .foregroundColor(.primary)
                .padding(.leading, 8)
            
            Spacer()
            
            if !selectedExercisesMap.isEmpty {
                Button("Clear") {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        selectedExercisesMap.removeAll()
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.brandPink)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
            
            TextField("Search exercises", text: $viewModel.searchText)
                .font(.subheadline)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray.opacity(0.6))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }
    
    private var muscleGroupPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.muscleGroups, id: \.self) { group in
                    let isSelected = viewModel.selectedMuscleGroup == group
                    
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            viewModel.selectedMuscleGroup = group
                        }
                    } label: {
                        Text(group)
                            .font(.caption.weight(isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? .white : .primary.opacity(0.65))
                            .padding(.horizontal, 16)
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
            }
            .padding(.horizontal, 20)
        }
    }
    
    private func exerciseThumbnailView(for exercise: Exercise) -> some View {
        Group {
            if let urlString = exercise.mediaUrl, let url = URL(string: urlString) {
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