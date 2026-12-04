import SwiftUI

struct WorkoutHistoryView: View {
    @State private var viewModel = WorkoutHistoryViewModel()
    @State private var selectedEntry: WorkoutHistoryEntry?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerView
                summaryMetricsCard
                typeFilterPills
                
                if viewModel.filteredEntries.isEmpty {
                    emptyStateView
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 20) {
                            ForEach(viewModel.groupedByMonth) { section in
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(section.title.uppercased())
                                        .font(.caption.bold())
                                        .tracking(0.8)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 4)
                                    
                                    VStack(spacing: 0) {
                                        ForEach(Array(section.entries.enumerated()), id: \.element.id) { index, entry in
                                            TimelineWorkoutRow(
                                                entry: entry,
                                                isFirst: index == 0,
                                                isLast: index == section.entries.count - 1
                                            )
                                            .onTapGesture {
                                                selectedEntry = entry
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(item: $selectedEntry) { entry in
            WorkoutHistoryDetailView(entry: entry)
        }
    }
    
    // Subviews
    
    private var headerView: some View {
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
                .foregroundColor(.primary)
                .padding(.leading, 8)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var summaryMetricsCard: some View {
        HStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("\(viewModel.totalWorkoutsCount)")
                    .font(.title3.bold())
                    .foregroundColor(.primary)
                Text("Workouts")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            
            Divider()
                .frame(height: 32)
            
            VStack(spacing: 4) {
                Text(viewModel.formattedTotalVolume)
                    .font(.title3.bold())
                    .foregroundColor(.brandPink)
                Text("Total Volume")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        .padding(.horizontal, 20)
    }
    
    private var typeFilterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // "All" pill
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        viewModel.selectedTypeFilter = nil
                    }
                } label: {
                    let isSelected = viewModel.selectedTypeFilter == nil
                    Text("All")
                        .font(.caption.weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : .primary.opacity(0.75))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(isSelected ? Color.brandPink : Color.white)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? Color.clear : Color.gray.opacity(0.15), lineWidth: 1)
                        )
                }
                
                ForEach(WorkoutTypeTag.allCases) { type in
                    let isSelected = viewModel.selectedTypeFilter == type
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            viewModel.selectedTypeFilter = type
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(isSelected ? Color.white : type.color)
                                .frame(width: 6, height: 6)
                            Text(type.rawValue)
                        }
                        .font(.caption.weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : .primary.opacity(0.75))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(isSelected ? type.color : Color.white)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? Color.clear : Color.gray.opacity(0.15), lineWidth: 1)
                        )
                    }
                }
            }
            .padding(.horizontal, 20)
        }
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

// MARK: - Single Chronological Timeline Row

struct TimelineWorkoutRow: View {
    let entry: WorkoutHistoryEntry
    let isFirst: Bool
    let isLast: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // Left vertical timeline rail + colored node
            VStack(spacing: 0) {
                Rectangle()
                    .fill(isFirst ? Color.clear : Color.gray.opacity(0.22))
                    .frame(width: 2, height: 18)
                
                ZStack {
                    Circle()
                        .fill(entry.workoutType.color.opacity(0.2))
                        .frame(width: 22, height: 22)
                    
                    Circle()
                        .fill(entry.workoutType.color)
                        .frame(width: 10, height: 10)
                }
                
                Rectangle()
                    .fill(isLast ? Color.clear : Color.gray.opacity(0.22))
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
            .frame(width: 22)
            
            // Right workout card
            VStack(alignment: .leading, spacing: 12) {
                // Top row: Date + Workout type badge
                HStack {
                    Text(entry.completedAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(entry.workoutType.rawValue.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .tracking(0.5)
                        .foregroundColor(entry.workoutType.color)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(entry.workoutType.color.opacity(0.14))
                        .clipShape(Capsule())
                }
                
                // Workout title
                Text(entry.planName)
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Divider()
                    .overlay(Color.gray.opacity(0.1))
                
                // Bottom metrics: Duration and Total Weight Volume
                HStack(spacing: 16) {
                    Label("\(entry.durationMinutes) min", systemImage: "clock.fill")
                        .font(.caption.weight(.medium))
                        .foregroundColor(.secondary)
                    
                    Label(entry.formattedVolume, systemImage: "scalemass.fill")
                        .font(.caption.bold())
                        .foregroundColor(.primary.opacity(0.85))
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.gray.opacity(0.5))
                }
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
            .padding(.bottom, isLast ? 0 : 14)
        }
    }
}

// MARK: - Completed Workout Detail View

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
                        // Summary card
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