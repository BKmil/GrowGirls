import Combine
import SwiftUI
import UIKit

enum TimerMode: CaseIterable, Identifiable {
    case stopwatch
    case restTimer

    var id: Self { self }

    var title: String {
        switch self {
        case .stopwatch:
            return "Stopwatch"
        case .restTimer:
            return "Rest timer"
        }
    }
}

struct TimerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("defaultRestDuration") private var defaultRestDuration = 90

    @State private var selectedMode: TimerMode = .stopwatch
    @State private var timeInSeconds = 0
    @State private var selectedRestDuration = 90
    @State private var isRunning = false
    @State private var hasFinished = false

    @State private var stopwatchStartDate: Date?
    @State private var restEndDate: Date?

    private let notificationManager = RestTimerNotificationManager.shared
    private let restPresets = [30, 60, 90, 120]

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                modeSelector

                if selectedMode == .restTimer {
                    restPresetButtons
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Spacer()

                timerCenterpiece

                Spacer()

                controlButtons
            }
            .padding(.bottom, 36)
        }
        .onAppear {
            loadDefaultRestDuration()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshTimerAfterReturningToApp()
            }
        }
        .onReceive(
            Timer.publish(every: 1, on: .main, in: .common).autoconnect()
        ) { _ in
            handleTimerTick()
        }
    }

    // MARK: - Actions

    private func loadDefaultRestDuration() {
        selectedRestDuration = defaultRestDuration
    }

    private func selectMode(_ newMode: TimerMode) {
        guard selectedMode != newMode else { return }
        selectedMode = newMode
        resetTimer()
    }

    private func selectRestDuration(_ duration: Int) {
        notificationManager.cancelNotification()
        isRunning = false
        hasFinished = false
        restEndDate = nil
        selectedRestDuration = duration
        timeInSeconds = duration
    }

    private func startOrPauseTimer() {
        if isRunning {
            pauseTimer()
            return
        }

        if selectedMode == .restTimer && timeInSeconds == 0 {
            timeInSeconds = selectedRestDuration
        }

        hasFinished = false
        isRunning = true

        if selectedMode == .stopwatch {
            startStopwatch()
        } else {
            startRestTimer()
        }
    }

    private func startStopwatch() {
        stopwatchStartDate = Date().addingTimeInterval(-Double(timeInSeconds))
    }

    private func startRestTimer() {
        let endDate = Date().addingTimeInterval(Double(timeInSeconds))
        restEndDate = endDate
        notificationManager.scheduleNotification(at: endDate)
    }

    private func pauseTimer() {
        updateDisplayedTime()
        isRunning = false
        stopwatchStartDate = nil
        restEndDate = nil
        notificationManager.cancelNotification()
    }

    private func resetTimer() {
        notificationManager.cancelNotification()
        isRunning = false
        hasFinished = false
        stopwatchStartDate = nil
        restEndDate = nil
        timeInSeconds = selectedMode == .stopwatch ? 0 : selectedRestDuration
    }

    private func handleTimerTick() {
        guard isRunning else { return }
        updateDisplayedTime()
    }

    private func updateDisplayedTime() {
        if selectedMode == .stopwatch {
            updateStopwatchTime()
        } else {
            updateRestTimerTime()
        }
    }

    private func updateStopwatchTime() {
        guard let stopwatchStartDate else { return }
        timeInSeconds = Int(Date().timeIntervalSince(stopwatchStartDate))
    }

    private func updateRestTimerTime() {
        guard let restEndDate else { return }
        let remainingTime = restEndDate.timeIntervalSinceNow
        timeInSeconds = max(0, Int(ceil(remainingTime)))

        if timeInSeconds == 0 {
            finishRestTimer()
        }
    }

    private func finishRestTimer() {
        isRunning = false
        hasFinished = true
        restEndDate = nil
        notificationManager.cancelNotification()

        if scenePhase == .active {
            let feedback = UINotificationFeedbackGenerator()
            feedback.notificationOccurred(.success)
        }
    }

    private func refreshTimerAfterReturningToApp() {
        guard isRunning else { return }
        updateDisplayedTime()
    }

    // MARK: - Display Values

    private var formattedTime: String {
        let minutes = timeInSeconds / 60
        let seconds = timeInSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var ringProgress: Double {
        if selectedMode == .restTimer {
            guard selectedRestDuration > 0 else { return 0 }
            return Double(timeInSeconds) / Double(selectedRestDuration)
        } else {
            return Double(timeInSeconds % 60) / 60.0
        }
    }

    private var statusText: String {
        if hasFinished {
            return "Rest complete"
        }
        if isRunning {
            return selectedMode == .stopwatch ? "Workout in progress" : "Resting..."
        }
        if timerHasStarted {
            return "Paused"
        }
        return "Ready when you are"
    }

    private var mainButtonTitle: String {
        if isRunning { return "Pause" }
        if timerHasStarted { return "Resume" }
        return "Start"
    }

    private var mainButtonIcon: String {
        isRunning ? "pause.fill" : "play.fill"
    }

    private var timerHasStarted: Bool {
        if selectedMode == .stopwatch {
            return timeInSeconds > 0
        } else {
            return timeInSeconds < selectedRestDuration && timeInSeconds > 0
        }
    }

    private func presetLabel(for duration: Int) -> String {
        switch duration {
        case 30: return "30s"
        case 60: return "1 min"
        case 90: return "1.5 min"
        case 120: return "2 min"
        default: return "\(duration)s"
        }
    }

    // MARK: - UI Sections

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
            .accessibilityLabel("Close timer")

            Spacer()

            Text("Timer")
                .font(.headline.bold())
                .foregroundStyle(.primary)

            Spacer()

            Color.clear
                .frame(width: 40, height: 40)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    private var modeSelector: some View {
        HStack(spacing: 6) {
            ForEach(TimerMode.allCases) { availableMode in
                let isSelected = selectedMode == availableMode

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectMode(availableMode)
                    }
                } label: {
                    Text(availableMode.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.secondary)
                        .padding(.horizontal, 18)
                        .frame(height: 36)
                        .background(isSelected ? Color.brandPink : Color.clear)
                        .clipShape(Capsule())
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.white)
        .clipShape(Capsule())
        .overlay {
            Capsule()
                .stroke(Color.brandPink.opacity(0.14), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
    }

    private var restPresetButtons: some View {
        HStack(spacing: 8) {
            ForEach(restPresets, id: \.self) { duration in
                let isSelected = selectedRestDuration == duration

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        selectRestDuration(duration)
                    }
                } label: {
                    Text(presetLabel(for: duration))
                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? Color.white : Color.secondary)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(isSelected ? Color.brandPink : Color.white)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule()
                                .stroke(Color.brandPink.opacity(isSelected ? 0 : 0.14), lineWidth: 1)
                        }
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.top, 16)
    }

    private var timerCenterpiece: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: 264, height: 264)
                .shadow(color: Color.brandPink.opacity(0.08), radius: 24, y: 10)

            Circle()
                .stroke(Color.planSoftPink, lineWidth: 10)
                .frame(width: 236, height: 236)

            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(
                    Color.brandPink,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 236, height: 236)
                .animation(.easeInOut(duration: 0.35), value: ringProgress)

            VStack(spacing: 8) {
                Text(selectedMode == .stopwatch ? "ELAPSED" : "REST LEFT")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(Color.brandPink)

                Text(formattedTime)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(Color.primary)
                    .accessibilityLabel("Timer")
                    .accessibilityValue(formattedTime)

                Text(statusText)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(hasFinished ? Color.positiveMint : Color.secondary)
                    .animation(.easeInOut(duration: 0.2), value: statusText)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var controlButtons: some View {
        HStack(spacing: 22) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    resetTimer()
                }
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Reset")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Color.primary)
                .frame(width: 66, height: 66)
                .background(Color.white)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(Color.brandPink.opacity(0.14), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
            }

            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    startOrPauseTimer()
                }
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: mainButtonIcon)
                        .font(.system(size: 18, weight: .bold))
                    Text(mainButtonTitle)
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(Color.white)
                .frame(width: 84, height: 84)
                .background(Color.brandPink)
                .clipShape(Circle())
                .shadow(color: Color.brandPink.opacity(0.32), radius: 14, y: 8)
            }
        }
    }
}

#Preview {
    TimerView()
}