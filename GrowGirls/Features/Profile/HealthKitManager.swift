import HealthKit

// This small helper contains all Apple Health code.
// SettingsView only needs to ask it for permission.
final class HealthKitManager {
    private let healthStore = HKHealthStore()

    func saveWorkout(from start: Date, to end: Date, type: WorkoutTypeTag) async {
        guard HKHealthStore.isHealthDataAvailable(),
              healthStore.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized else { return }
        let activity: HKWorkoutActivityType
        switch type {
        case .strength: activity = .traditionalStrengthTraining
        case .cardio: activity = .mixedCardio
        case .mobility: activity = .flexibility
        case .hybrid: activity = .crossTraining
        }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activity
        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: configuration, device: .local())
        do {
            try await builder.beginCollection(at: start)
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
        } catch {
            builder.discardWorkout()
        }
    }

    func requestAuthorization() async -> Bool {
        // Health data is not available on every Apple device.
        guard HKHealthStore.isHealthDataAvailable() else {
            return false
        }

        // GrowGirls wants to save completed workouts to Apple Health.
        let workoutType = HKObjectType.workoutType()
        let dataToWrite: Set<HKSampleType> = [workoutType]

        // GrowGirls wants to read workouts and activity energy.
        let activeEnergyType = HKObjectType.quantityType(
            forIdentifier: .activeEnergyBurned
        )

        var dataToRead: Set<HKObjectType> = [workoutType]

        if let activeEnergyType {
            dataToRead.insert(activeEnergyType)
        }

        do {
            try await healthStore.requestAuthorization(
                toShare: dataToWrite,
                read: dataToRead
            )
            return true
        } catch {
            return false
        }
    }
}
