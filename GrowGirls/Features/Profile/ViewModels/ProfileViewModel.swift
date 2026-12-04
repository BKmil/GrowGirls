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
    
    private let fullNameKey = "user_full_name"
    private let weightKey = "user_weight_kg"
    private let heightKey = "user_height_cm"
    private let birthDateKey = "user_birth_date"
    
    init() {
        loadSampleProfile()
    }
    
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
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: birthDate)
    }
    
    func saveBiometricsLocally() {
        UserDefaults.standard.set(fullName, forKey: fullNameKey)
        UserDefaults.standard.set(weightKgText, forKey: weightKey)
        UserDefaults.standard.set(heightCmText, forKey: heightKey)
        UserDefaults.standard.set(birthDate.timeIntervalSince1970, forKey: birthDateKey)
        
        Task {
            await updateRemoteProfile()
        }
    }
    
    func loadSampleProfile() {
        fullName = UserDefaults.standard.string(forKey: fullNameKey) ?? "Maya Rose"
        memberSinceText = "Training since January 2025"
        avatarUrl = UserDefaults.standard.string(forKey: "user_avatar_url")
        
        totalWorkouts = 42
        activeHours = 18
        currentStreakDays = 7
        
        weightKgText = UserDefaults.standard.string(forKey: weightKey) ?? "62"
        heightCmText = UserDefaults.standard.string(forKey: heightKey) ?? "168"
        
        let savedTimestamp = UserDefaults.standard.double(forKey: birthDateKey)
        if savedTimestamp > 0 {
            birthDate = Date(timeIntervalSince1970: savedTimestamp)
        } else {
            var components = DateComponents()
            components.year = 1996
            components.month = 4
            components.day = 18
            birthDate = Calendar.current.date(from: components) ?? Date()
        }
    }
    
    @MainActor
    func loadProfile() async {
        // Placeholder ready to swap with GET /profile endpoint (user info, biometrics & overall activity stats)
    }
    
    @MainActor
    func updateRemoteProfile() async {
        // Placeholder ready to swap with PUT /profile endpoint (weight, height, birth date & avatar)
    }
}