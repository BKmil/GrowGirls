import Foundation

struct AccountProfile: Decodable {
    let id: String
    let name: String?
    let heightCm: Double?
    let weightKg: Double?
    let birthDate: String?
}

struct ProfileDetails: Encodable {
    let heightCm: Double?
    let weightKg: Double?
    let birthDate: String?

    // Explicit null clears a value on the server when a field is emptied.
    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(heightCm, forKey: .heightCm)
        try values.encode(weightKg, forKey: .weightKg)
        try values.encode(birthDate, forKey: .birthDate)
    }

    private enum CodingKeys: String, CodingKey { case heightCm, weightKg, birthDate }

    static var dateFormat: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    init(height: String, weight: String, birthDate: Date?) throws {
        heightCm = try Self.number(height, range: 50...300, error: "Enter a height between 50 and 300 cm.")
        weightKg = try Self.number(weight, range: 20...500, error: "Enter a weight between 20 and 500 kg.")
        self.birthDate = birthDate.map { Self.dateFormat.string(from: $0) }
    }

    private static func number(_ text: String, range: ClosedRange<Double>, error: String) throws -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        guard let value = Double(trimmed.replacingOccurrences(of: ",", with: ".")), range.contains(value) else {
            throw ValidationError(errorDescription: error)
        }
        return value
    }

    private struct ValidationError: LocalizedError {
        let errorDescription: String?
    }
}
