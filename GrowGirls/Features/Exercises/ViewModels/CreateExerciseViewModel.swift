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
    var selectedMuscleGroup: String = "Glutes"
    var instructions: String = ""
    var selectedMediaType: ExerciseMediaType = .photo
    var selectedMediaData: Data? = nil
    var selectedMediaFileName: String? = nil
    var mediaUrl: String = ""
    
    var availableMuscleGroups: [String] = []
    
    var isSubmitting: Bool = false
    var errorMessage: String?
    
    init() {
        loadSampleMuscleGroups()
    }
    
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var hasSelectedMedia: Bool {
        selectedMediaData != nil || !mediaUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    func loadSampleMuscleGroups() {
        availableMuscleGroups = [
            "Glutes", "Legs", "Hamstrings", "Core", "Chest", "Back", "Shoulders", "Arms"
        ]
    }
    
    func clearSelectedMedia() {
        selectedMediaData = nil
        selectedMediaFileName = nil
        mediaUrl = ""
    }
    
    @MainActor
    func loadMuscleGroups() async {
        // Placeholder ready to swap with GET /exercises/muscle-groups endpoint
    }
    
    @MainActor
    func submit() async -> Exercise? {
        guard isFormValid else { return nil }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }
        
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedInstructions = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Placeholder ready to swap with multipart POST /exercises endpoint (uploading selectedMediaData + metadata)
        return Exercise(
            id: "ex_\(UUID().uuidString.prefix(8))",
            name: trimmedName,
            muscleGroup: selectedMuscleGroup.lowercased(),
            instructions: trimmedInstructions.isEmpty
                ? "Maintain controlled tempo and full range of motion."
                : trimmedInstructions,
            mediaUrl: mediaUrl.isEmpty ? nil : mediaUrl,
            mediaType: selectedMediaType.apiValue,
            isFavorite: false
        )
    }
}