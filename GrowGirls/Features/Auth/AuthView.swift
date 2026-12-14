import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var appState: AppState
    @FocusState private var focusedField: Field?

    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var height = ""
    @State private var weight = ""
    @State private var birthDate = Date()
    @State private var includeBirthDate = false
    @State private var pendingToken: String?
    @State private var registering = false
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    private enum Field { case email, password }

    // MARK: - Layout

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    welcomeHeader
                    form
                        .disabled(isSubmitting)
                    Spacer(minLength: 20)
                    modeSwitcher
                        .disabled(isSubmitting)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .frame(maxWidth: 480)
                .frame(minHeight: geometry.size.height, alignment: .top)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .background {
            LinearGradient(
                colors: [.planSoftPink.opacity(0.55), .appBackground],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
    }

    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "dumbbell.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color.brandPink, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: .brandPink.opacity(0.23), radius: 8, y: 4)
                .accessibilityHidden(true)
                .padding(.bottom, 12)

            Text(registering ? "Let’s get stronger together" : "Welcome back,\ngorgeous")
                .font(.largeTitle.bold())
                .foregroundStyle(Color.darkBurgundy)
                .accessibilityAddTraits(.isHeader)

            Text(registering ? "Create your GrowGirls account to get started." : "Your next feel-good workout is waiting.")
                .font(.subheadline)
                .foregroundStyle(Color.darkBurgundy.opacity(0.75))
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            if registering {
                profileFields
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Email").font(.subheadline.weight(.semibold))
                TextField("maya@example.com", text: $email)
                    .accessibilityLabel("Email")
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .password }
                    .padding(14)
                    .background(fieldBackground)
                    .disabled(pendingToken != nil)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Password").font(.subheadline.weight(.semibold))
                SecureField("At least 8 characters", text: $password)
                    .accessibilityLabel("Password")
                    .textContentType(registering ? .newPassword : .password)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.go)
                    .onSubmit { Task { await submit() } }
                    .padding(14)
                    .background(fieldBackground)
                    .disabled(pendingToken != nil)
            }

            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Color.darkBurgundy)
                    .accessibilityAddTraits(.updatesFrequently)
            }

            Button {
                Task { await submit() }
            } label: {
                Group {
                    if isSubmitting {
                        ProgressView().tint(.white).accessibilityLabel("Submitting")
                    } else {
                        Text(registering ? "Create account" : "Log in")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(.white)
                .background(Color.brandPink, in: Capsule())
                .shadow(color: .brandPink.opacity(0.22), radius: 8, y: 4)
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(Color.darkBurgundy)
    }

    private var profileFields: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Full name", text: $name)
                .textContentType(.name)
                .accessibilityLabel("Full name")
                .padding(14)
                .background(fieldBackground)
                .disabled(pendingToken != nil)

            Text("Profile details (optional)")
                .font(.subheadline.weight(.semibold))
            TextField("Height (cm)", text: $height)
                .accessibilityLabel("Height in centimeters")
                .keyboardType(.decimalPad)
                .padding(14)
                .background(fieldBackground)
            TextField("Weight (kg)", text: $weight)
                .accessibilityLabel("Weight in kilograms")
                .keyboardType(.decimalPad)
                .padding(14)
                .background(fieldBackground)
            Toggle("Add birth date", isOn: $includeBirthDate)
                .tint(.brandPink)
            if includeBirthDate {
                DatePicker("Birth date", selection: $birthDate, in: ...Date(), displayedComponents: .date)
            }
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.white)
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.brandPink.opacity(0.12))
            }
    }

    private var modeSwitcher: some View {
        HStack(spacing: 5) {
            Text(registering ? "Already have an account?" : "New to GrowGirls?")
                .foregroundStyle(Color.darkBurgundy.opacity(0.75))
            Button(registering ? "Log in" : "Create account") {
                registering.toggle()
                errorMessage = nil
                password = ""
                pendingToken = nil
            }
            .fontWeight(.semibold)
            .foregroundStyle(Color.brandPink)
            .frame(minHeight: 44)
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Validation and submission

    private func submit() async {
        guard !isSubmitting else { return }
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedEmail.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil else {
            errorMessage = "Enter a valid email address."
            focusedField = .email
            return
        }
        guard password.count >= 8 else {
            errorMessage = "Use at least 8 characters for your password."
            focusedField = .password
            return
        }

        focusedField = nil
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if registering && !(1...50).contains(trimmedName.count) {
                errorMessage = "Enter your name using 1 to 50 characters."
                return
            }
            let details = registering ? try ProfileDetails(
                height: height, weight: weight, birthDate: includeBirthDate ? birthDate : nil
            ) : nil
            let token: String
            if let pendingToken {
                token = pendingToken
            } else {
                token = try await AuthService().signIn(
                    email: trimmedEmail, password: password, name: registering ? trimmedName : nil
                )
                // Keep the new session if saving details fails, so Retry can reuse it.
                pendingToken = token
            }
            try await appState.startSession(token: token, details: details)
        } catch let error as URLError where error.code == .cannotConnectToHost || error.code == .timedOut {
            errorMessage = "Couldn’t reach GrowGirls. Make sure the development server is running."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    AuthView().environmentObject(AppState.shared)
}
