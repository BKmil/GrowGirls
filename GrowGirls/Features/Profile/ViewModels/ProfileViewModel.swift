import SwiftUI

enum BMICategory {
    case underweight
    case healthy
    case overweight
    case obese
    
    var label: String {
        switch self {
        case .underweight: return "Underweight"
        case .healthy:     return "Healthy range"
        case .overweight:  return "Overweight"
        case .obese:       return "High range"
        }
    }
}

@Observable
final class ProfileViewModel {
    var fullName: String = ""
    var memberSinceText: String = ""
    var avatarUrl: String? = nil
    var avatarImageData: Data? = nil
    
    var totalWorkouts: Int = 0
    var activeHours: Int = 0
    var currentStreakDays: Int = 0
    
    var weightKgText: String = ""
    var heightCmText: String = ""
    var birthDate: Date = Date()
    
    var isLoading: Bool = false
    
    var hasBirthDate = false
    var isSaving = false
    var errorMessage: String?

    var parsedWeightKg: Double {
        let normalized = weightKgText.replacingOccurrences(of: ",", with: ".")
        return Double(normalized) ?? 0
    }
    
    var parsedHeightCm: Double {
        let normalized = heightCmText.replacingOccurrences(of: ",", with: ".")
        return Double(normalized) ?? 0
    }
    
    var bmiValue: Double {
        let heightMeters = parsedHeightCm / 100.0
        guard parsedWeightKg > 0, heightMeters > 0 else { return 0 }
        return parsedWeightKg / (heightMeters * heightMeters)
    }
    
    var formattedBMI: String {
        guard bmiValue > 0 else { return "--" }
        return String(format: "%.1f", bmiValue)
    }
    
    var bmiCategory: BMICategory {
        switch bmiValue {
        case ..<18.5:    return .underweight
        case 18.5..<25:  return .healthy
        case 25..<30:    return .overweight
        default:         return .obese
        }
    }
    
    var formattedBirthDate: String {
        guard hasBirthDate else { return "Add birth date" }
        return birthDate.formatted(.dateTime.day().month().year())
    }

    func loadProfile() {
        guard let profile = AppState.shared.profile else { return }
        fullName = profile.name ?? "Your profile"
        weightKgText = profile.weightKg.map { $0.formatted(.number.grouping(.never)) } ?? ""
        heightCmText = profile.heightCm.map { $0.formatted(.number.grouping(.never)) } ?? ""
        let date = profile.birthDate.flatMap { ProfileDetails.dateFormat.date(from: $0) }
        hasBirthDate = date != nil
        birthDate = date ?? Date()
    }

    func loadActivity() async {
        do {
            let entries = try await WorkoutPlansAPI.shared.loadWorkoutHistory()
            totalWorkouts = entries.count
            activeHours = entries.reduce(0) { $0 + $1.durationMinutes } / 60
            let calendar = Calendar.current
            let days = Set(entries.map { calendar.startOfDay(for: $0.completedAt) })
            var day = calendar.startOfDay(for: .now)
            if !days.contains(day) {
                day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
            }
            currentStreakDays = 0
            while days.contains(day) {
                currentStreakDays += 1
                guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
                day = previous
            }
        } catch {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        }
    }

    func saveBiometrics() async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            let details = try ProfileDetails(
                height: heightCmText, weight: weightKgText, birthDate: hasBirthDate ? birthDate : nil
            )
            try await AppState.shared.saveProfile(details)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
