import SwiftUI
import UIKit
import AudioToolbox

struct ActiveWorkoutView: View {
    let plan: WorkoutPlan?

    var body: some View {
        if let plan {
            WorkoutSessionView(plan: plan)
        } else {
            TimerView()
        }
    }
}

private struct WorkoutSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("defaultRestDuration") private var defaultRestDuration = 90
    @State private var exercises: [ExerciseLog]
    @State private var startedAt = Date()
    @State private var restEndsAt: Date?
    @State private var restTask: Task<Void, Never>?
    @State private var isSaving = false
    @State private var confirmDiscard = false
    @State private var error: String?
    @State private var previousIdleTimerSetting = false

    let plan: WorkoutPlan

    init(plan: WorkoutPlan) {
        self.plan = plan
        _exercises = State(initialValue: plan.exercises.map { item in
            ExerciseLog(id: item.id, exercise: item.exercise, sets: (0..<item.sets).map { _ in SetLog() })
        })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    clocks
                    ProgressView(value: Double(completedSets), total: Double(max(1, totalSets)))
                        .tint(.brandPink)
                    Text("\(completedSets) of \(totalSets) sets complete")
                        .foregroundStyle(.secondary)
                    ForEach($exercises) { $entry in
                        DisclosureGroup(entry.exercise.name) {
                            ForEach($entry.sets) { $set in
                                HStack {
                                    TextField("kg", text: $set.weight).keyboardType(.decimalPad)
                                        .accessibilityLabel("Weight in kilograms")
                                    TextField("Reps", text: $set.reps).keyboardType(.numberPad)
                                        .accessibilityLabel("Repetitions")
                                    Button {
                                        if set.done {
                                            set.done = false
                                        } else if set.input != nil {
                                            set.done = true
                                            startRest()
                                        }
                                    } label: {
                                        Image(systemName: set.done ? "checkmark.circle.fill" : "circle")
                                            .font(.title2)
                                    }
                                    .accessibilityLabel(set.done ? "Undo completed set" : "Complete set")
                                    .disabled(!set.done && set.input == nil)
                                }
                                .textFieldStyle(.roundedBorder)
                                .padding(.top, 8)
                            }
                        }
                        .padding()
                        .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    }
                    if let error {
                        Text(error).foregroundStyle(.red)
                    }
                    Button(isSaving ? "Saving…" : "Finish & save workout") {
                        Task { await saveWorkout() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.brandPink)
                    .disabled(completedSets == 0)
                }
                .disabled(isSaving)
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle(plan.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Close") {
                    confirmDiscard = true
                }
                .disabled(isSaving)
            }
            .confirmationDialog("Discard this workout?", isPresented: $confirmDiscard) {
                Button("Discard workout", role: .destructive) { dismiss() }
            }
        }
        .onAppear {
            previousIdleTimerSetting = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = previousIdleTimerSetting
            restTask?.cancel()
            RestTimerNotificationManager.shared.cancelNotification()
        }
    }

    private var clocks: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .leading, spacing: 8) {
                Text("Elapsed  \(clock(Int(context.date.timeIntervalSince(startedAt))))")
                if let restEndsAt {
                    let remaining = max(0, Int(ceil(restEndsAt.timeIntervalSince(context.date))))
                    Text(remaining == 0 ? "Rest complete" : "Rest  \(clock(remaining))")
                }
            }
            .font(.title3.monospacedDigit().bold())
        }
    }

    private var totalSets: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    private var completedSets: Int { exercises.reduce(0) { $0 + $1.sets.filter(\.done).count } }

    private func clock(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
    }

    private func startRest() {
        let seconds = max(1, defaultRestDuration)
        let end = Date().addingTimeInterval(Double(seconds))
        restEndsAt = end
        RestTimerNotificationManager.shared.scheduleNotification(at: end)
        restTask?.cancel()
        restTask = Task {
            do {
                try await Task.sleep(for: .seconds(seconds))
                if UIApplication.shared.applicationState == .active {
                    AudioServicesPlaySystemSound(1057)
                }
            } catch { }
        }
    }

    private func saveWorkout() async {
        guard !isSaving else { return }
        let logs = exercises.compactMap { exercise -> WorkoutSubmission.Exercise? in
            let sets = exercise.sets.filter(\.done).compactMap(\.input)
            return sets.isEmpty ? nil : .init(exerciseId: exercise.exercise.id, sets: sets)
        }
        guard !logs.isEmpty, logs.reduce(0, { $0 + $1.sets.count }) == completedSets else {
            error = "Check the weight and repetitions in each completed set."
            return
        }
        isSaving = true
        defer { isSaving = false }
        error = nil
        do {
            let duration = min(600, max(1, Int(ceil(Date().timeIntervalSince(startedAt) / 60))))
            let submission = WorkoutSubmission(planId: plan.id, durationMinutes: duration, exercises: logs)
            let body = try JSONEncoder().encode(submission)
            _ = try await WorkoutPlansAPI.shared.request("workouts", method: "POST", body: body)
            AppState.shared.workoutDidSave()
            if UserDefaults.standard.bool(forKey: "appleHealthEnabled") {
                await HealthKitManager().saveWorkout(from: startedAt, to: Date(), type: plan.workoutType)
            }
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private struct ExerciseLog: Identifiable {
        let id: String
        let exercise: Exercise
        var sets: [SetLog]
    }

    private struct SetLog: Identifiable {
        let id = UUID()
        var weight = ""
        var reps = ""
        var done = false

        var input: WorkoutSubmission.Set? {
            let kg = weight.isEmpty ? 0 : Double(weight.replacingOccurrences(of: ",", with: "."))
            guard let kg, (0...1000).contains(kg), let count = Int(reps), (1...1000).contains(count) else {
                return nil
            }
            return .init(weightKg: kg, reps: count)
        }
    }
}

private struct WorkoutSubmission: Encodable {
    let planId: String
    let durationMinutes: Int
    let exercises: [Exercise]

    struct Exercise: Encodable {
        let exerciseId: String
        let sets: [Set]
    }

    struct Set: Encodable {
        let weightKg: Double
        let reps: Int
    }
}
