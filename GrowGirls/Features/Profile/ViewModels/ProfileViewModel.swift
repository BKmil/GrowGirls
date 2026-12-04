import SwiftUI

struct BMICategoryInfo {
    let valueText: String
    let label: String
    let badgeColor: Color
}

@Observable
final class ProfileViewModel {
    var fullName: String = ""
    var memberSinceText: String = ""
    var avatarUrl: String? = nil
    
    var totalWorkouts: Int = 0
    var activeHours: Int = 0
    var currentStreak: Int = 0
    
    var weightKgText: String = ""
    var heightCmText: String = ""
    var birthDate: Date = Date()
    
    init() {
        loadSampleProfile()
    }
    
    var bmiInfo: BMICategoryInfo {
        let normalizedWeight = weightKgText.replacingOccurrences(of: ",", with: ".")
        let normalizedHeight = heightCmText.replacingOccurrences(of: ",", with: ".")
        
        guard let weight = Double(normalizedWeight),
              let heightCm = Double(normalizedHeight),
              weight > 20, heightCm > 80 else {
            return BMICategoryInfo(
                valueText: "--",
                label: "Enter biometrics",
                badgeColor: .white.opacity(0.75)
            )
        }
        
        let heightMeters = heightCm / 100.0
        let bmi = weight / (heightMeters * heightMeters)
        let formattedBMI = String(format: "%.1f", bmi)
        
        switch bmi {
        case ..<18.5:
            return BMICategoryInfo(
                valueText: formattedBMI,
                label: "Underweight",
                badgeColor: Color(red: 0.98, green: 0.78, blue: 0.35)
            )
        case 18.5..<25.0:
            return BMICategoryInfo(
                valueText: formattedBMI,
                label: "Healthy range",
                badgeColor: Color(red: 0.45, green: 0.88, blue: 0.65)
            )
        case 25.0..<30.0:
            return BMICategoryInfo(
                valueText: formattedBMI,
                label: "Overweight",
                badgeColor: Color(red: 0.98, green: 0.65, blue: 0.38)
            )
        default:
            return BMICategoryInfo(
                valueText: formattedBMI,
                label: "Obese range",
                badgeColor: Color(red: 0.96, green: 0.54, blue: 0.62)
            )
        }
    }
    
    func loadSampleProfile() {
        fullName = "Maya Rose"
        memberSinceText = "Training since January 2025"
        avatarUrl = nil
        
        totalWorkouts = 42
        activeHours = 18
        currentStreak = 7
        
        weightKgText = "62"
        heightCmText = "168"
        
        var components = DateComponents()
        components.year = 1996
        components.month = 4
        components.day = 18
        birthDate = Calendar.current.date(from: components) ?? Date()
    }
    
    @MainActor
    func loadProfile() async {
        // Placeholder ready to swap with API call later
    }
    
    func scheduleBiometricsSave() {
        // Placeholder ready to swap with PUT /profile API call later
    }
}