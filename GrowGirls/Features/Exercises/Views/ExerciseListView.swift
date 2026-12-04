import SwiftUI

enum ExerciseListMode {
    case browsing
    case selection(onConfirm: ([Exercise]) -> Void)
}

struct ExerciseListView: View {
    @State private var viewModel = ExerciseViewModel()
    @State private var selectedDetailExercise: Exercise?
    @State private var isShowingCreateSheet = false
    @Environment(\.dismiss) private var dismiss
    
    var mode: ExerciseListMode = .browsing
    var onAddNewExercise: (() -> Void)? = nil
    
    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]
    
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
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(viewModel.exercises) { exercise in
                                ExerciseCardView(
                                    exercise: exercise,
                                    isSelectionMode: isSelectionMode,
                                    isSelected: viewModel.selectedExerciseIDs.contains(exercise.id),
                                    onFavoriteTap: {
                                        Task { await viewModel.toggleFavorite(for: exercise) }
                                    }
                                )
                                .onTapGesture {
                                    if isSelectionMode {
                                        viewModel.toggleSelection(for: exercise)
                                    } else {
                                        selectedDetailExercise = exercise
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 2)
                        .padding(.bottom, isSelectionMode ? 90 : 32)
                    }
                }
            }
            
            if case .selection(let onConfirm) = mode, !viewModel.selectedExerciseIDs.isEmpty {
                Button {
                    let chosen = viewModel.allExercises.filter { viewModel.selectedExerciseIDs.contains($0.id) }
                    onConfirm(chosen)
                    dismiss()
                } label: {
                    Text("Add \(viewModel.selectedExerciseIDs.count) \(viewModel.selectedExerciseIDs.count == 1 ? "exercise" : "exercises")")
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
        .navigationDestination(item: $selectedDetailExercise) { exercise in
            ExerciseDetailView(exercise: exercise) { newFavoriteState in
                if let allIdx = viewModel.allExercises.firstIndex(where: { $0.id == exercise.id }) {
                    viewModel.allExercises[allIdx].isFavorite = newFavoriteState
                }
                if let idx = viewModel.exercises.firstIndex(where: { $0.id == exercise.id }) {
                    viewModel.exercises[idx].isFavorite = newFavoriteState
                }
            }
        }
        .sheet(isPresented: $isShowingCreateSheet) {
            CreateExerciseView { newExercise in
                viewModel.addCreatedExercise(newExercise)
            }
        }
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
    
    private var isSelectionMode: Bool {
        if case .selection = mode { return true }
        return false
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
            
            Text(isSelectionMode ? "Select exercises" : "Exercises")
                .font(.title2.bold())
                .foregroundColor(.primary)
                .padding(.leading, 8)
            
            Spacer()
            
            if !isSelectionMode {
                Button {
                    if let onAddNewExercise {
                        onAddNewExercise()
                    } else {
                        isShowingCreateSheet = true
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.brandPink)
                        .clipShape(Circle())
                        .shadow(color: Color.brandPink.opacity(0.3), radius: 6, y: 3)
                }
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
}

struct ExerciseCardView: View {
    let exercise: Exercise
    let isSelectionMode: Bool
    let isSelected: Bool
    let onFavoriteTap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let urlString = exercise.mediaUrl, let url = URL(string: urlString) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .scaledToFill()
                        } placeholder: {
                            placeholderImage
                        }
                    } else {
                        placeholderImage
                    }
                }
                .frame(height: 132)
                .frame(maxWidth: .infinity)
                .clipped()
                
                if isSelectionMode {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(isSelected ? .brandPink : .white)
                        .background(Circle().fill(isSelected ? Color.white : Color.black.opacity(0.3)))
                        .padding(10)
                } else {
                    Button(action: onFavoriteTap) {
                        Image(systemName: (exercise.isFavorite ?? false) ? "heart.fill" : "heart")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor((exercise.isFavorite ?? false) ? .brandPink : .gray.opacity(0.75))
                            .frame(width: 30, height: 30)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    }
                    .padding(8)
                }
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name)
                    .font(.subheadline.bold())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(exercise.muscleGroup.capitalized)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(12)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(isSelected && isSelectionMode ? Color.brandPink : Color.gray.opacity(0.08), lineWidth: isSelected && isSelectionMode ? 2 : 1)
        )
        .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
    }
    
    private var placeholderImage: some View {
        ZStack {
            Color.gray.opacity(0.12)
            Image(systemName: "dumbbell.fill")
                .font(.title2)
                .foregroundColor(.gray.opacity(0.4))
        }
    }
}