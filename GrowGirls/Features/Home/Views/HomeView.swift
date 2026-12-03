import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()
    var onStartWorkout: () -> Void
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    greetingHeader
                    todaysWorkoutCard
                    weeklyTargetsSection
                    quickLinksSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110) // Space for CustomTabBar
            }
        }
        .navigationBarHidden(true)
    }
    
    // Subviews
    
    private var greetingHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.formattedTodayDate.uppercased())
                    .font(.caption2.bold())
                    .tracking(0.8)
                    .foregroundColor(.secondary)
                
                Text("\(viewModel.greetingTitle), \(viewModel.userName) ✨")
                    .font(.title2.bold())
                    .foregroundColor(.primary)
            }
            
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.brandPink.opacity(0.15))
                    .frame(width: 44, height: 44)
                
                Text(String(viewModel.userName.prefix(1)))
                    .font(.headline.bold())
                    .foregroundColor(.brandPink)
            }
        }
    }
    
    private var todaysWorkoutCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("TODAY'S WORKOUT")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.8)
                    .foregroundColor(.brandPink)
                
                Spacer()
                
                if let workout = viewModel.todaysWorkout {
                    Text(workout.workoutType.rawValue.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.5)
                        .foregroundColor(workout.workoutType.color)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(workout.workoutType.color.opacity(0.14))
                        .clipShape(Capsule())
                }
            }
            
            if let workout = viewModel.todaysWorkout {
                VStack(alignment: .leading, spacing: 8) {
                    Text(workout.name)
                        .font(.title3.bold())
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 14) {
                        Label(workout.exerciseCountText, systemImage: "dumbbell.fill")
                        Label("~\(workout.estimatedMinutes) min", systemImage: "clock.fill")
                        Label("\(workout.exercises.reduce(0) { $0 + $1.sets }) sets", systemImage: "repeat")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                
                // Focus area pills
                if !workout.focusAreas.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(workout.focusAreas, id: \.self) { area in
                            Text(area)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.primary.opacity(0.75))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.appBackground)
                                .clipShape(Capsule())
                        }
                    }
                }
                
                Button(action: onStartWorkout) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 13))
                        Text("Start Workout")
                            .font(.subheadline.bold())
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.brandPink)
                    .clipShape(Capsule())
                    .shadow(color: Color.brandPink.opacity(0.3), radius: 8, y: 4)
                }
                .padding(.top, 2)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rest & Recovery Day")
                        .font(.headline.bold())
                        .foregroundColor(.primary)
                    
                    Text("No routine scheduled for today. Enjoy your recovery or start a quick freestyle session.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button(action: onStartWorkout) {
                        Text("Start Quick Session")
                            .font(.subheadline.bold())
                            .foregroundColor(.brandPink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.brandPink.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
    }
    
    private var weeklyTargetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weekly Targets")
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("This week")
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 12) {
                ForEach(viewModel.weeklyMetrics) { metric in
                    CircularProgressRingCard(metric: metric)
                }
            }
        }
    }
    
    private var quickLinksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Access")
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            HStack(spacing: 14) {
                // Quick link to Exercise Library
                NavigationLink {
                    ExerciseListView(mode: .browsing)
                } label: {
                    QuickLinkCard(
                        title: "Exercise Library",
                        subtitle: "Browse & filter moves",
                        iconName: "dumbbell.fill",
                        accentColor: .brandPink
                    )
                }
                .buttonStyle(.plain)
                
                // Quick link to Workout History
                NavigationLink {
                    WorkoutHistoryView(history: viewModel.recentHistory)
                } label: {
                    QuickLinkCard(
                        title: "Workout History",
                        subtitle: "\(viewModel.recentHistory.count) completed logs",
                        iconName: "clock.arrow.circlepath",
                        accentColor: Color(red: 0.55, green: 0.42, blue: 0.92)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// Circular Progress Ring Card

struct CircularProgressRingCard: View {
    let metric: WeeklyRingMetric
    @State private var animatedProgress: Double = 0
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                // Background track
                Circle()
                    .stroke(metric.color.opacity(0.15), lineWidth: 8)
                
                // Progress arc
                Circle()
                    .trim(from: 0, to: animatedProgress)
                    .stroke(
                        metric.color,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                
                VStack(spacing: 1) {
                    Text("\(metric.currentValue)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("/\(metric.targetValue)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 68, height: 68)
            
            VStack(spacing: 2) {
                Text(metric.title)
                    .font(.caption.bold())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(metric.unit)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                animatedProgress = metric.progress
            }
        }
    }
}

// Quick Link Card

struct QuickLinkCard: View {
    let title: String
    let subtitle: String
    let iconName: String
    let accentColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.14))
                        .frame(width: 42, height: 42)
                    
                    Image(systemName: iconName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(accentColor)
                }
                
                Spacer()
                
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.gray.opacity(0.5))
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
}

// MARK: - Workout History Destination View

struct WorkoutHistoryView: View {
    let history: [WorkoutHistorySummary]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 16) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                    }
                    
                    Text("Workout History")
                        .font(.title2.bold())
                        .padding(.leading, 8)
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(history) { item in
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(item.workoutType.color.opacity(0.14))
                                        .frame(width: 48, height: 48)
                                    
                                    Image(systemName: item.workoutType.iconName)
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(item.workoutType.color)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.planName)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.primary)
                                    
                                    Text("\(item.completedAt.formatted(.dateTime.day().month(.abbreviated).year())) • \(item.durationMinutes) min • \(item.totalSets) sets")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.brandPink)
                            }
                            .padding(14)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
        }
        .navigationBarHidden(true)
    }
}