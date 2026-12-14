import Foundation

@MainActor
final class WorkoutPlansAPI {
    static let shared = WorkoutPlansAPI()

    private let baseURL = URL(string: "http://localhost:3000")!
    private init() {}

    func loadPlans() async throws -> [PlanResponse] {
        let data = try await request("plans", query: [.init(name: "tab", value: "all")])
        return try JSONDecoder().decode(PlanListResponse.self, from: data).items
    }

    func loadWorkoutHistory() async throws -> [WorkoutHistoryEntry] {
        var entries: [WorkoutHistoryEntry] = []
        var page = 1
        while true {
            let data = try await request("workouts", query: [.init(name: "page", value: String(page))])
            let result = try Self.decode(WorkoutHistoryPage.self, from: data)
            entries.append(contentsOf: result.items)
            if result.items.isEmpty || entries.count >= result.total { return entries }
            page += 1
        }
    }

    // The backend sends ISO dates with milliseconds.
    static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions.insert(.withFractionalSeconds)
            if let date = formatter.date(from: value) { return date }
            formatter.formatOptions.remove(.withFractionalSeconds)
            if let date = formatter.date(from: value) { return date }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid server date.")
        }
        return try decoder.decode(type, from: data)
    }

    func savePlan(_ plan: WorkoutPlan, editing: Bool) async throws -> WorkoutPlan {
        let body = try JSONEncoder().encode(PlanRequest(plan: plan))
        let path = editing ? "plans/\(plan.id)" : "plans"
        let method = editing ? "PUT" : "POST"
        let data = try await request(path, method: method, body: body)
        return try JSONDecoder().decode(PlanResponse.self, from: data).plan
    }

    func setFavorite(_ isFavorite: Bool, planID: String) async throws {
        let method = isFavorite ? "PUT" : "DELETE"
        _ = try await request("plans/\(planID)/favorite", method: method)
    }

    func loadExercises() async throws -> [Exercise] {
        var exercises: [Exercise] = []
        var page = 1
        while true {
            let data = try await request("exercises", query: [
                .init(name: "page", value: String(page)),
                .init(name: "limit", value: "100")
            ])
            let result = try JSONDecoder().decode(ExerciseResponse.self, from: data)
            exercises.append(contentsOf: result.items)
            if result.items.isEmpty || exercises.count >= (result.total ?? exercises.count) {
                return exercises
            }
            page += 1
        }
    }

    func request(
        _ path: String,
        method: String = "GET",
        query: [URLQueryItem] = [],
        body: Data? = nil,
        contentType: String = "application/json"
    ) async throws -> Data {
        var url = baseURL.appending(path: path)
        if !query.isEmpty {
            url.append(queryItems: query)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        if body != nil {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        guard let token = AppState.shared.accessToken else {
            throw APIError(message: "Log in to access your account.")
        }
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw APIError(message: "The server returned an invalid response.")
        }
        guard (200..<300).contains(response.statusCode) else {
            if response.statusCode == 401, AppState.shared.accessToken == token {
                try AppState.shared.clearSession()
            }
            let error = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw APIError(message: error?.error ?? "Server error (\(response.statusCode)).")
        }
        return data
    }
}

private struct WorkoutHistoryPage: Decodable {
    let items: [WorkoutHistoryEntry]
    let total: Int
}

private struct ErrorResponse: Decodable {
    let error: String
}

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

private struct PlanListResponse: Decodable {
    let items: [PlanResponse]
}

// The server includes ownership and favorite flags alongside the plan fields.
struct PlanResponse: Decodable {
    let plan: WorkoutPlan
    let isTemplate: Bool
    let isFavorite: Bool

    private enum CodingKeys: String, CodingKey {
        case isTemplate, isFavorite
    }

    init(from decoder: Decoder) throws {
        plan = try WorkoutPlan(from: decoder)
        let flags = try decoder.container(keyedBy: CodingKeys.self)
        isTemplate = try flags.decode(Bool.self, forKey: .isTemplate)
        isFavorite = try flags.decode(Bool.self, forKey: .isFavorite)
    }
}

// For saving, the server needs exercise IDs and the prescribed sets.
private struct PlanRequest: Encodable {
    let name: String
    let description: String?
    let workoutType: String
    let daysPerWeek: Int
    let estimatedMinutes: Int
    let isActive: Bool
    let exercises: [ExerciseEntry]

    struct ExerciseEntry: Encodable {
        let exerciseId: String
        let sets: Int
        let reps: String
        let restSeconds: Int
    }

    init(plan: WorkoutPlan) {
        name = plan.name
        description = plan.description
        workoutType = plan.workoutType.rawValue.lowercased()
        daysPerWeek = plan.daysPerWeek
        estimatedMinutes = min(plan.estimatedMinutes, 300)
        isActive = plan.isActive
        exercises = plan.exercises.map {
            ExerciseEntry(exerciseId: $0.exercise.id, sets: $0.sets, reps: $0.reps, restSeconds: $0.restSeconds)
        }
    }
}
