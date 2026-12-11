import SwiftUI
import PhotosUI

struct CreateExerciseView: View {
    @State private var viewModel = CreateExerciseViewModel()
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @Environment(\.dismiss) private var dismiss
    
    var onExerciseCreated: ((Exercise) -> Void)?
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerView
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        mediaUploadDropzone
                        movementMediaSection
                        exerciseNameSection
                        muscleGroupDropdownSection
                        descriptionSection
                        
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .padding(.horizontal, 4)
                        }
                        
                        createExerciseButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 36)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .navigationBarHidden(true)
        .task {
            await viewModel.loadMuscleGroups()
        }
        .task(id: selectedPhotoItem) {
            guard let item = selectedPhotoItem else { return }
            viewModel.clearSelectedMedia()
            do {
                let accepted = ["image/jpeg", "image/png", "image/webp", "image/heic", "image/gif",
                                "video/mp4", "video/quicktime", "video/webm"]
                guard let mime = item.supportedContentTypes.compactMap(\.preferredMIMEType)
                    .first(where: { accepted.contains($0) }),
                    let data = try await item.loadTransferable(type: Data.self) else {
                    if !Task.isCancelled { viewModel.errorMessage = "Choose a supported photo or video." }
                    return
                }
                guard !Task.isCancelled else { return }
                guard data.count <= 25 * 1024 * 1024 else {
                    viewModel.errorMessage = "Choose a file smaller than 25 MB."
                    return
                }
                viewModel.selectedMediaData = data
                viewModel.mediaContentType = mime
                viewModel.errorMessage = nil
            } catch {
                if !Task.isCancelled { viewModel.errorMessage = error.localizedDescription }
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
            
            Text("New exercise")
                .font(.title2.bold())
                .foregroundColor(.primary)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var mediaUploadDropzone: some View {
        PhotosPicker(
            selection: $selectedPhotoItem,
            matching: viewModel.selectedMediaType == .video ? .videos : .images
        ) {
            ZStack {
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.brandPink.opacity(0.05))
                
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(
                        style: StrokeStyle(lineWidth: 1.5, dash: [6])
                    )
                    .foregroundColor(Color.brandPink.opacity(0.35))
                
                if let data = viewModel.selectedMediaData,
                   let uiImage = UIImage(data: data) {
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 150)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        
                        Button {
                            selectedPhotoItem = nil
                            viewModel.clearSelectedMedia()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.primary)
                                .frame(width: 28, height: 28)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                        }
                        .padding(10)
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: viewModel.selectedMediaType.iconName)
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(.brandPink)
                        
                        Text(viewModel.selectedMediaType.uploadPromptLabel)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.brandPink)
                    }
                }
            }
            .frame(height: 150)
        }
        .buttonStyle(.plain)
    }
    
    private var movementMediaSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Movement media")
                .font(.caption.bold())
                .foregroundColor(.primary)
            
            HStack(spacing: 10) {
                ForEach(ExerciseMediaType.allCases) { type in
                    let isSelected = viewModel.selectedMediaType == type
                    
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            if viewModel.selectedMediaType != type {
                                selectedPhotoItem = nil
                                viewModel.clearSelectedMedia()
                            }
                            viewModel.selectedMediaType = type
                        }
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: type.iconName)
                                .font(.system(size: 17, weight: .medium))
                            
                            Text(type.rawValue)
                                .font(.caption.weight(isSelected ? .bold : .medium))
                        }
                        .foregroundColor(isSelected ? Color.brandPink : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    isSelected ? Color.brandPink : Color.gray.opacity(0.12),
                                    lineWidth: isSelected ? 1.5 : 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private var exerciseNameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Exercise name")
                .font(.caption.bold())
                .foregroundColor(.primary)
            
            TextField("e.g. Sumo squat", text: $viewModel.name)
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                )
        }
    }
    
    private var muscleGroupDropdownSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Muscle group")
                .font(.caption.bold())
                .foregroundColor(.primary)
            
            Menu {
                ForEach(viewModel.availableMuscleGroups, id: \.self) { group in
                    Button(group) {
                        viewModel.selectedMuscleGroup = group
                    }
                }
            } label: {
                HStack {
                    Text(viewModel.selectedMuscleGroup)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.primary.opacity(0.7))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                )
            }
        }
    }
    
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description")
                .font(.caption.bold())
                .foregroundColor(.primary)
            
            ZStack(alignment: .topLeading) {
                if viewModel.instructions.isEmpty {
                    Text("Technique cues and setup...")
                        .font(.subheadline)
                        .foregroundColor(.gray.opacity(0.55))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 15)
                }
                
                TextEditor(text: $viewModel.instructions)
                    .font(.subheadline)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 112)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
        }
    }
    
    private var createExerciseButton: some View {
        Button {
            Task {
                if let created = await viewModel.submit() {
                    onExerciseCreated?(created)
                    dismiss()
                }
            }
        } label: {
            Group {
                if viewModel.isSubmitting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Create exercise")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(viewModel.isFormValid ? Color.brandPink : Color.brandPink.opacity(0.45))
            .clipShape(Capsule())
            .shadow(color: viewModel.isFormValid ? Color.brandPink.opacity(0.28) : .clear, radius: 8, y: 4)
        }
        .disabled(!viewModel.isFormValid || viewModel.isSubmitting)
        .padding(.top, 4)
    }
}
