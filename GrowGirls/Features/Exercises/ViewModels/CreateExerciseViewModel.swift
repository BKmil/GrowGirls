import SwiftUI

enum ExerciseMediaType: String, CaseIterable, Identifiable {
    case photo = "Photo"
    case gif = "GIF"
    case video = "Video"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .photo: return "photo"
        case .gif: return "play"
        case .video: return "video"
        }
    }
    
    var uploadPromptLabel: String {
        switch self {
        case .photo: return "Upload photo"
        case .gif: return "Upload GIF"
        case .video: return "Upload video"
        }
    }
    
    var apiValue: String {
        rawValue.lowercased()
    }
}

@Observable
final class CreateExerciseViewModel {
    var name: String = ""
    var selectedMuscleGroup = ""
    var instructions: String = ""
    var selectedMediaType: ExerciseMediaType = .photo
    var selectedMediaData: Data? = nil
    var mediaContentType: String?

    var availableMuscleGroups: [String] = []
    
    var isSubmitting: Bool = false
    var errorMessage: String?
    
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !selectedMuscleGroup.isEmpty
    }

    var hasSelectedMedia: Bool { selectedMediaData != nil }

    func clearSelectedMedia() {
        selectedMediaData = nil
        mediaContentType = nil
    }

    func loadMuscleGroups() async {
        do {
            availableMuscleGroups = try await ExerciseService.shared.fetchMuscleGroups()
            if !availableMuscleGroups.contains(selectedMuscleGroup) {
                selectedMuscleGroup = availableMuscleGroups.first ?? ""
            }
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    func submit() async -> Exercise? {
        guard isFormValid, !isSubmitting else { return nil }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        var media: ExerciseService.Media?
        if let selectedMediaData, let mediaContentType {
            media = .init(data: selectedMediaData, contentType: mediaContentType)
        }
        do {
            return try await ExerciseService.shared.createExercise(
                name: name, muscleGroup: selectedMuscleGroup, instructions: instructions, media: media
            )
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
