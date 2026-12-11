import SwiftUI

struct WorkoutHistoryView: View {
    @State private var viewModel = WorkoutHistoryViewModel()
    @State private var selectedEntry: WorkoutHistoryEntry?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 16) {
                headerView
                
                if viewModel.isLoading {
                    ProgressView("Loading history…")
                } else if let error = viewModel.errorMessage {
                    Text(error).foregroundStyle(.secondary)
                    Button("Try again") { Task { await viewModel.loadHistory() } }
                } else if viewModel.entries.isEmpty {
                    emptyStateView
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(viewModel.entries.enumerated()), id: \.element.id) { index, entry in
                                TimelineWorkoutRow(
                                    entry: entry,
                                    isFirst: index == 0,
                                    isLast: index == viewModel.entries.count - 1
                                )
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedEntry = entry
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 110)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(item: $selectedEntry) { entry in
            WorkoutHistoryDetailView(entry: entry)
        }
        .task {
            await viewModel.loadHistory()
        }
    }
    
    private var headerView: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
            
            Text("Workout history")
                .font(.title2.bold())
                .foregroundColor(.primary)
                .padding(.leading, 8)
            
            Spacer()
            
            NavigationLink {
                ProgressStatsView()
            } label: {
                Text("Stats")
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.brandPink)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 36))
                .foregroundColor(.brandPink.opacity(0.5))
            Text("No workouts logged yet")
                .font(.headline.bold())
            Text("Completed workouts will appear chronologically on your timeline.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }
}

struct TimelineWorkoutRow: View {
    let entry: WorkoutHistoryEntry
    let isFirst: Bool
    let isLast: Bool
    
    private var relativeDateLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(entry.completedAt) {
            return "Today"
        } else if calendar.isDateInYesterday(entry.completedAt) {
            return "Yesterday"
        } else {
            return entry.completedAt.formatted(.dateTime.month(.abbreviated).day())
        }
    }
    
    private var subtitleMetricsText: String {
        if entry.totalVolumeKg > 0 {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.maximumFractionDigits = 0
            let formattedKg = formatter.string(from: NSNumber(value: entry.totalVolumeKg)) ?? "\(Int(entry.totalVolumeKg))"
            return "\(entry.durationMinutes) min · \(formattedKg) kg"
        } else {
            return "\(entry.durationMinutes) min · \(entry.totalSets) sets"
        }
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 0) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(isFirst ? Color.brandPink : Color.brandPink.opacity(0.14))
                        .frame(width: 44, height: isLast ? 36 : 26)
                    
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isFirst ? .white : .brandPink)
                }
                
                if !isLast {
                    Rectangle()
                        .fill(Color.brandPink.opacity(0.14))
                        .frame(width: 1.5, height: 52)
                        .padding(.vertical, 6)
                }
            }
            .frame(width: 44)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(relativeDateLabel)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
                
                Text(entry.planName)
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                
                Text(subtitleMetricsText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 2)
            
            Spacer()
        }
        .padding(.bottom, isLast ? 0 : 8)
    }
}

struct WorkoutHistoryDetailView: View {
    let entry: WorkoutHistoryEntry
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 0) {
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
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.planName)
                            .font(.title3.bold())
                            .lineLimit(1)
                        Text(entry.completedAt.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.leading, 8)
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 14)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 0) {
                            statColumn(value: "\(entry.durationMinutes)m", label: "Duration")
                            Divider().frame(height: 30)
                            statColumn(value: entry.formattedVolume, label: "Total Volume")
                            Divider().frame(height: 30)
                            statColumn(value: "\(entry.totalSets)", label: "Sets")
                        }
                        .padding(.vertical, 16)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
                        
                        Text("Logged Exercises")
                            .font(.headline.bold())
                            .padding(.top, 4)
                        
                        ForEach(Array(entry.exercisesSummary.enumerated()), id: \.element.id) { index, log in
                            HStack(spacing: 14) {
                                Text("\(index + 1)")
                                    .font(.caption.bold())
                                    .foregroundColor(entry.workoutType.color)
                                    .frame(width: 28, height: 28)
                                    .background(entry.workoutType.color.opacity(0.14))
                                    .clipShape(Circle())
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(log.exerciseName)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.primary)
                                    
                                    Text("\(log.setsCompleted) sets • Best: \(log.topSetSummary)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Text(log.muscleGroup.capitalized)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.appBackground)
                                    .clipShape(Capsule())
                            }
                            .padding(14)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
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
    
    private func statColumn(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.bold())
                .foregroundColor(.primary)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
