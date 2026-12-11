import Foundation

struct AuthService {
    // The simulator can reach the development server running on the Mac.
    private let baseURL = URL(string: "http://localhost:3000")!

    func signIn(email: String, password: String, name: String? = nil) async throws -> String {
        let data = try JSONEncoder().encode(Credentials(email: email, password: password, name: name))
        let endpoint = name == nil ? "auth/login" : "auth/register"
        let response = try await request(endpoint, method: "POST", body: data)
        return try JSONDecoder().decode(TokenResponse.self, from: response).token
    }

    func loadProfile(token: String) async throws -> AccountProfile {
        let data = try await request("profile", token: token)
        return try JSONDecoder().decode(AccountProfile.self, from: data)
    }

    func updateProfile(_ details: ProfileDetails, token: String) async throws -> AccountProfile {
        let body = try JSONEncoder().encode(details)
        let data = try await request("profile", method: "PATCH", body: body, token: token)
        return try JSONDecoder().decode(AccountProfile.self, from: data)
    }

    func logOut(token: String) async throws {
        _ = try await request("auth/logout", method: "POST", token: token)
    }

    private func request(
        _ endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        token: String? = nil
    ) async throws -> Data {
        var request = URLRequest(url: baseURL.appending(path: endpoint), timeoutInterval: 10)
        request.httpMethod = method
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw ServerError(status: 0, message: "The server returned an invalid response.")
        }
        guard (200..<300).contains(response.statusCode) else {
            let details = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw ServerError(status: response.statusCode, message: details?.error ?? "The server couldn’t complete the request.")
        }
        return data
    }

    struct ServerError: LocalizedError {
        let status: Int
        let message: String
        var errorDescription: String? { message }
    }

    private struct Credentials: Encodable {
        let email: String
        let password: String
        let name: String?
    }

    private struct TokenResponse: Decodable {
        let token: String
    }

    private struct ErrorResponse: Decodable {
        let error: String
    }
}
