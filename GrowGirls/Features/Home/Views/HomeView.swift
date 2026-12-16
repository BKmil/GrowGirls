import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @State private var viewModel = HomeViewModel()
    var onStartWorkout: (WorkoutPlan?) -> Void
    var onOpenProfile: () -> Void
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    greetingHeader
                    if let error = viewModel.errorMessage {
                        Text(error).font(.footnote).foregroundStyle(.secondary)
                    }
                    todaysWorkoutHeroCard
                    weeklyGoalsSection
                    exploreSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
        }
        .navigationBarHidden(true)
        .task(id: appState.workoutRevision) {
            await viewModel.loadDashboard()
        }
        .refreshable { await viewModel.loadDashboard() }
    }
    
    private var greetingHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(viewModel.greetingPrefix)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 6) {
                    Text(viewModel.userName)
                        .font(.title.bold())
                        .foregroundColor(.primary)
                    
                    Image(systemName: "heart")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.brandPink)
                }
            }
            
            Spacer()
            
            Button(action: onOpenProfile) {
                Group {
                    if let urlString = viewModel.userAvatarUrl, let url = URL(string: urlString) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .scaledToFill()
                        } placeholder: {
                            avatarFallbackView
                        }
                    } else {
                        avatarFallbackView
                    }
                }
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Profile")
        }
    }
    
    private var avatarFallbackView: some View {
        ZStack {
            Circle()
                .fill(Color.brandPink.opacity(0.14))
            
            Text(String(viewModel.userName.prefix(1)))
                .font(.headline.bold())
                .foregroundColor(.brandPink)
        }
    }
    
    private var todaysWorkoutHeroCard: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 26)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.darkBurgundy,
                            Color.darkBurgundy.opacity(0.88),
                            Color.brandPink.opacity(0.45)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Circle()
                .fill(Color.brandPink.opacity(0.16))
                .frame(width: 190, height: 190)
                .offset(x: 150, y: -35)
            
            VStack(alignment: .leading, spacing: 18) {
                Text(viewModel.scheduledTimeLabel)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.0)
                    .foregroundColor(.white.opacity(0.8))
                
                if let workout = viewModel.todaysWorkout {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(workout.name)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)
                        
                        Text("\(workout.exercises.count) exercises · \(workout.estimatedMinutes) min")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.82))
                    }
                    
                    Button { onStartWorkout(workout) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("Start workout")
                                .font(.subheadline.bold())
                        }
                        .foregroundColor(.primary)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 13)
                        .background(Color.white)
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                    }
                    .padding(.top, 2)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Rest & Recovery")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                        
                        Text("No workout scheduled for today")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    
                    Button { onStartWorkout(nil) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("Open timer")
                                .font(.subheadline.bold())
                        }
                        .foregroundColor(.primary)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 13)
                        .background(Color.white)
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(24)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .shadow(color: Color.darkBurgundy.opacity(0.24), radius: 14, y: 6)
    }
    
    private var weeklyGoalsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Weekly goals")
                        .font(.title3.bold())
                        .foregroundColor(.primary)
                    
                    Text("You're doing great!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                NavigationLink {
                    ProgressStatsView()
                } label: {
                    Text("Details")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.brandPink)
                }
            }
            
            HStack(spacing: 12) {
                ForEach(viewModel.weeklyMetrics) { metric in
                    WeeklyGoalRingCard(metric: metric)
                }
            }
        }
    }
    
    private var exploreSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Explore")
                .font(.title3.bold())
                .foregroundColor(.primary)
            
            HStack(spacing: 14) {
                NavigationLink {
                    ExerciseListView(mode: .browsing)
                } label: {
                    ExploreTileCard(
                        title: "Exercise library",
                        iconName: "dumbbell",
                        backgroundColor: Color.exploreLilac
                    )
                }
                .buttonStyle(.plain)
                
                NavigationLink {
                    WorkoutHistoryView()
                } label: {
                    ExploreTileCard(
                        title: "Workout history",
                        iconName: "clock",
                        backgroundColor: Color.explorePeach
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct WeeklyGoalRingCard: View {
    let metric: WeeklyRingMetric
    @State private var animatedProgress: Double = 0
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(metric.color.opacity(0.14), lineWidth: 7)
                
                Circle()
                    .trim(from: 0, to: animatedProgress)
                    .stroke(
                        metric.color,
                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                
                Text(metric.displayValue)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .padding(.horizontal, 8)
            }
            .frame(width: 68, height: 68)
            
            Text(metric.title)
                .font(.caption.weight(.medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .padding(.horizontal, 8)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.03), radius: 8, y: 3)
        .onAppear {
            withAnimation(.easeOut(duration: 0.75)) {
                animatedProgress = metric.progress
            }
        }
    }
}

struct ExploreTileCard: View {
    let title: String
    let iconName: String
    let backgroundColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            Image(systemName: iconName)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.primary)
            
            Text(title)
                .font(.subheadline.bold())
                .foregroundColor(.primary)
                .lineLimit(1)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}
