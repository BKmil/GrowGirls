import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()
    
    @Published private(set) var accessToken: String?
    @Published private(set) var workoutRevision = 0

    func workoutDidSave() {
        workoutRevision += 1
    }
    @Published private(set) var profile: AccountProfile?
    @Published private(set) var isRestoringSession = true
    @Published private(set) var sessionError: String?

    private let auth = AuthService()
    
    private init() {}

    // Check an existing token before letting the user into the app.
    func restoreSession() async {
        isRestoringSession = true
        sessionError = nil
        defer { isRestoringSession = false }

        do {
            guard let token = try SessionKeychain.read() else { return }
            do {
                profile = try await auth.loadProfile(token: token)
                accessToken = token
            } catch let error as AuthService.ServerError where error.status == 401 {
                try SessionKeychain.remove()
            }
        } catch {
            sessionError = error.localizedDescription
        }
    }

    func startSession(token: String, details: ProfileDetails? = nil) async throws {
        let account: AccountProfile
        if let details {
            account = try await auth.updateProfile(details, token: token)
        } else {
            account = try await auth.loadProfile(token: token)
        }
        try SessionKeychain.save(token)
        profile = account
        accessToken = token
    }

    func saveProfile(_ details: ProfileDetails) async throws {
        guard let accessToken else { return }
        let updated = try await auth.updateProfile(details, token: accessToken)
        if self.accessToken == accessToken {
            profile = updated
        }
    }

    func logOut() async throws {
        guard let accessToken else { return }
        do {
            try await auth.logOut(token: accessToken)
        } catch let error as AuthService.ServerError where error.status == 401 {
            // An expired or revoked token already has no access to the server.
        }
        try clearSession()
    }

    func clearSession() throws {
        try SessionKeychain.remove()
        accessToken = nil
        profile = nil
    }
}
