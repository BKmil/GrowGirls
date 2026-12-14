import Foundation

@MainActor
final class ExerciseService {
    static let shared = ExerciseService()
    private let api = WorkoutPlansAPI.shared

    private init() {}

    func fetchMuscleGroups() async throws -> [String] {
        let data = try await api.request("exercises/muscle-groups")
        return try JSONDecoder().decode(MuscleGroups.self, from: data).items
    }

    func setFavorite(_ isFavorite: Bool, exerciseID: String) async throws {
        let method = isFavorite ? "PUT" : "DELETE"
        _ = try await api.request("exercises/\(exerciseID)/favorite", method: method)
    }

    func fetchDetails(id: String) async throws -> ExerciseDetails {
        let data = try await api.request("exercises/\(id)")
        return try WorkoutPlansAPI.decode(ExerciseDetails.self, from: data)
    }

    func createExercise(name: String, muscleGroup: String, instructions: String, media: Media?) async throws -> Exercise {
        let boundary = UUID().uuidString
        var body = Data()
        let fields = [("name", name), ("muscleGroup", muscleGroup), ("instructions", instructions)]
        for (key, value) in fields {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(key)\"\r\n\r\n\(value)\r\n".utf8))
        }
        if let media {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"media\"; filename=\"upload\"\r\nContent-Type: \(media.contentType)\r\n\r\n".utf8))
            body.append(media.data)
            body.append(Data("\r\n".utf8))
        }
        body.append(Data("--\(boundary)--\r\n".utf8))
        let data = try await api.request(
            "exercises", method: "POST", body: body,
            contentType: "multipart/form-data; boundary=\(boundary)"
        )
        return try JSONDecoder().decode(Exercise.self, from: data)
    }

    struct Media {
        let data: Data
        let contentType: String
    }

    private struct MuscleGroups: Decodable { let items: [String] }
}

struct ExerciseDetails: Decodable {
    let exercise: Exercise
    let personalBest: ExercisePersonalBest?
    let prHistory: [ExercisePersonalBest]

    private enum CodingKeys: String, CodingKey { case personalBest, prHistory }

    init(from decoder: Decoder) throws {
        exercise = try Exercise(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        personalBest = try values.decodeIfPresent(ExercisePersonalBest.self, forKey: .personalBest)
        prHistory = try values.decodeIfPresent([ExercisePersonalBest].self, forKey: .prHistory) ?? []
    }
}
