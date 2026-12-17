import SwiftUI
import UIKit
import AudioToolbox

struct ActiveWorkoutView: View {
    var plan: WorkoutPlan? = nil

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
    @State private var isShowingFullTimer = false
    @State private var isShowingExercisePicker = false
    @State private var selectedExerciseDetail: Exercise?
    @State private var error: String?
    @State private var previousIdleTimerSetting = false

    let plan: WorkoutPlan

    init(plan: WorkoutPlan) {
        self.plan = plan
        _exercises = State(initialValue: plan.exercises.enumerated().map { index, item in
            let defaultReps = item.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).first ?? ""
            let initialSets = (0..<item.sets).map { _ in
                SetLog(weight: "", reps: defaultReps, done: false)
            }
            return ExerciseLog(
                id: item.id,
                exercise: item.exercise,
                sets: initialSets,
                isExpanded: index == 0
            )
        })
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                darkBurgundyHeader

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        if let restEndsAt {
                            restTimerBanner(endsAt: restEndsAt)
                        }

                        if exercises.isEmpty {
                            emptyWorkoutCard
                        } else {
                            ForEach($exercises) { $entry in
                                exerciseLogCard(entry: $entry)
                            }
                        }

                        addExerciseButton

                        if let error {
                            Text(error)
                                .font(.caption.weight(.medium))
                                .foregroundColor(.red)
                                .padding(.horizontal, 4)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 110)
                    .disabled(isSaving)
                }
                .scrollDismissesKeyboard(.interactively)
            }

            finishWorkoutButton
        }
        .ignoresSafeArea(edges: .top)
        .sheet(isPresented: $isShowingFullTimer) {
            TimerView()
        }
        .sheet(isPresented: $isShowingExercisePicker) {
            NavigationStack {
                ExerciseListView(mode: .selection(onConfirm: { selectedExercises in
                    let newEntries = selectedExercises.map { chosenExercise in
                        ExerciseLog(
                            id: "log_\(UUID().uuidString.prefix(8))",
                            exercise: chosenExercise,
                            sets: [SetLog(weight: "", reps: "10", done: false)],
                            isExpanded: true
                        )
                    }
                    exercises.append(contentsOf: newEntries)
                }))
            }
        }
        .sheet(item: $selectedExerciseDetail) { exercise in
            ExerciseDetailView(exercise: exercise)
        }
        .confirmationDialog("Discard this workout?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard workout", role: .destructive) { dismiss() }
            Button("Keep training", role: .cancel) { }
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

    private var darkBurgundyHeader: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = Int(context.date.timeIntervalSince(startedAt))
            let progress = Double(completedSets) / Double(max(1, totalSets))

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center, spacing: 10) {
                    Button {
                        confirmDiscard = true
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .disabled(isSaving)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("ACTIVE WORKOUT")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.8)
                            .foregroundColor(.white.opacity(0.65))

                        Text(plan.name)
                            .font(.headline.bold())
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        isShowingFullTimer = true
                    } label: {
                        Image(systemName: "timer")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(clock(elapsed))
                            .font(.system(size: 22, weight: .bold).monospacedDigit())
                            .foregroundColor(.white)

                        Text("\(completedSets)/\(totalSets) sets")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.16))
                            .frame(height: 6)

                        Capsule()
                            .fill(Color.brandPink)
                            .frame(width: geo.size.width * progress, height: 6)
                            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: progress)
                    }
                }
                .frame(height: 6)
            }
            .padding(.horizontal, 20)
            .padding(.top, 56)
            .padding(.bottom, 22)
            .background(Color.darkBurgundy)
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 28,
                    bottomTrailingRadius: 28,
                    topTrailingRadius: 0
                )
            )
            .shadow(color: Color.darkBurgundy.opacity(0.24), radius: 12, y: 5)
        }
    }

    private var emptyWorkoutCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.planSoftPink)
                    .frame(width: 56, height: 56)

                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.brandPink)
            }

            Text("Empty workout")
                .font(.headline.bold())
                .foregroundColor(.primary)

            Text("Add exercises from your library as you train.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.02), radius: 6, y: 2)
    }

    private var addExerciseButton: some View {
        Button {
            isShowingExercisePicker = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 16, weight: .bold))
                Text("Add exercise")
                    .font(.subheadline.bold())
            }
            .foregroundColor(.brandPink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.planSoftPink)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private func restTimerBanner(endsAt: Date) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, Int(ceil(endsAt.timeIntervalSince(context.date))))

            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.brandPink.opacity(0.14))
                        .frame(width: 36, height: 36)

                    Image(systemName: "timer")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.brandPink)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(remaining == 0 ? "REST COMPLETE" : "REST TIMER")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.6)
                        .foregroundColor(.brandPink)

                    Text(remaining == 0 ? "Ready for your next set" : clock(remaining))
                        .font(.headline.monospacedDigit().bold())
                        .foregroundColor(.primary)
                }

                Spacer()

                Button {
                    skipRest()
                } label: {
                    Text("Skip")
                        .font(.caption.bold())
                        .foregroundColor(.brandPink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.planSoftPink)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.brandPink.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
        }
    }

    private func exerciseLogCard(entry: Binding<ExerciseLog>) -> some View {
        let doneCount = entry.wrappedValue.sets.filter(\.done).count
        let totalCount = entry.wrappedValue.sets.count
        let isAllDone = totalCount > 0 && doneCount == totalCount

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Button {
                    selectedExerciseDetail = entry.wrappedValue.exercise
                } label: {
                    exerciseThumbnail(for: entry.wrappedValue.exercise)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        entry.wrappedValue.isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.wrappedValue.exercise.name)
                                .font(.subheadline.bold())
                                .foregroundColor(.primary)
                                .lineLimit(1)

                            Text("\(doneCount)/\(totalCount) sets")
                                .font(.caption.weight(.medium))
                                .foregroundColor(isAllDone ? Color.positiveMint : .secondary)
                        }

                        Spacer()

                        Image(systemName: entry.wrappedValue.isExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        exercises.removeAll { $0.id == entry.wrappedValue.id }
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red.opacity(0.75))
                        .frame(width: 30, height: 30)
                        .background(Color.red.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove exercise")
            }

            if entry.wrappedValue.isExpanded {
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Text("SET")
                            .frame(width: 32, alignment: .center)
                        Text("KG")
                            .frame(maxWidth: .infinity)
                        Text("REPS")
                            .frame(maxWidth: .infinity)
                        Text("")
                            .frame(width: 34)
                        Text("")
                            .frame(width: 28)
                    }
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .foregroundColor(.secondary)

                    ForEach(Array(entry.sets.enumerated()), id: \.element.id) { index, $set in
                        HStack(spacing: 8) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundColor(set.done ? .white : .brandPink)
                                .frame(width: 32, height: 32)
                                .background(set.done ? Color.brandPink : Color.planSoftPink)
                                .clipShape(Circle())

                            TextField("0", text: $set.weight)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.center)
                                .font(.subheadline.bold())
                                .foregroundColor(.primary)
                                .padding(.vertical, 10)
                                .background(Color.planSoftPink.opacity(0.65))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .accessibilityLabel("Weight in kilograms")

                            TextField("10", text: $set.reps)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.center)
                                .font(.subheadline.bold())
                                .foregroundColor(.primary)
                                .padding(.vertical, 10)
                                .background(Color.planSoftPink.opacity(0.65))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .accessibilityLabel("Repetitions")

                            Button {
                                withAnimation(.easeInOut(duration: 0.14)) {
                                    if set.done {
                                        set.done = false
                                    } else if set.input != nil {
                                        set.done = true
                                        startRest()
                                    }
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(set.done ? Color.brandPink : Color.planSoftPink)
                                        .frame(width: 34, height: 34)

                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(set.done ? .white : .brandPink.opacity(set.input != nil ? 0.85 : 0.35))
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(set.done ? "Undo completed set" : "Complete set")
                            .disabled(!set.done && set.input == nil)

                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    entry.wrappedValue.sets.removeAll { $0.id == set.id }
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.secondary.opacity(0.7))
                                    .frame(width: 28, height: 34)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Delete set")
                        }
                    }

                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            let lastSet = entry.wrappedValue.sets.last
                            entry.wrappedValue.sets.append(
                                SetLog(weight: lastSet?.weight ?? "", reps: lastSet?.reps ?? "10", done: false)
                            )
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                            Text("Add set")
                                .font(.caption.bold())
                        }
                        .foregroundColor(.brandPink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.planSoftPink.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(isAllDone ? Color.positiveMint.opacity(0.45) : Color.gray.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.02), radius: 6, y: 2)
    }

    private func exerciseThumbnail(for exercise: Exercise) -> some View {
        Group {
            if let urlString = exercise.mediaUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    thumbnailPlaceholder
                }
            } else {
                thumbnailPlaceholder
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var thumbnailPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.planSoftPink)

            Image(systemName: "dumbbell.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.brandPink)
        }
    }

    private var finishWorkoutButton: some View {
        Button {
            Task { await saveWorkout() }
        } label: {
            HStack(spacing: 8) {
                if isSaving {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                    Text("Finish workout")
                        .font(.headline)
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(completedSets > 0 ? Color.brandPink : Color.brandPink.opacity(0.45))
            .clipShape(Capsule())
            .shadow(color: completedSets > 0 ? Color.brandPink.opacity(0.3) : .clear, radius: 8, y: 4)
        }
        .disabled(completedSets == 0 || isSaving)
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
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

    private func skipRest() {
        restTask?.cancel()
        restEndsAt = nil
        RestTimerNotificationManager.shared.cancelNotification()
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
            let isQuickWorkout = plan.id.hasPrefix("quick_")
            let submission = WorkoutSubmission(
                planId: isQuickWorkout ? nil : plan.id,
                durationMinutes: duration,
                exercises: logs
            )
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
        var isExpanded: Bool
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
    let planId: String?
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