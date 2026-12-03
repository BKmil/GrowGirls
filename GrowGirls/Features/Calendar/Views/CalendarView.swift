import SwiftUI

struct CalendarView: View {
    @State private var viewModel = CalendarViewModel()
    @State private var plansViewModel = PlansViewModel()
    @State private var isShowingScheduleSheet = false
    
    var onStartWorkout: ((WorkoutPlan) -> Void)? = nil
    
    private let weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
    private let periodColor = Color(red: 0.90, green: 0.28, blue: 0.38)
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerView
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        calendarCard
                        selectedDayHeaderAndActions
                        scheduledWorkoutsList
                        phaseAdviceCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 115) // Space for CustomTabBar
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $isShowingScheduleSheet) {
            ScheduleWorkoutView(
                selectedDate: viewModel.selectedDate,
                savedPlans: plansViewModel.plans
            ) { chosenPlan, date in
                withAnimation {
                    viewModel.assignPlan(chosenPlan, to: date)
                }
            }
        }
    }
    
    // Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Calendar")
                    .font(.title2.bold())
                    .foregroundColor(.primary)
                
                Text("Track workouts & cycle phases")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    viewModel.selectedDate = Date()
                    viewModel.currentMonth = Date()
                }
            } label: {
                Text("Today")
                    .font(.caption.bold())
                    .foregroundColor(.brandPink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.brandPink.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
    
    private var calendarCard: some View {
        VStack(spacing: 14) {
            // Month switcher
            HStack {
                Text(viewModel.currentMonth.formatted(.dateTime.month(.wide).year()))
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                
                Spacer()
                
                HStack(spacing: 8) {
                    Button {
                        withAnimation { viewModel.changeMonth(by: -1) }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 32, height: 32)
                            .background(Color.appBackground)
                            .clipShape(Circle())
                    }
                    
                    Button {
                        withAnimation { viewModel.changeMonth(by: 1) }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 32, height: 32)
                            .background(Color.appBackground)
                            .clipShape(Circle())
                    }
                }
            }
            
            // Day grid
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.caption2.bold())
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 2)
                }
                
                ForEach(Array(viewModel.daysInMonth().enumerated()), id: \.offset) { _, date in
                    if let date {
                        dayCell(for: date)
                    } else {
                        Color.clear
                            .frame(height: 44)
                    }
                }
            }
            
            Divider()
                .overlay(Color.gray.opacity(0.12))
            
            // Color dot legend
            HStack(spacing: 12) {
                ForEach(WorkoutTypeTag.allCases) { type in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(type.color)
                            .frame(width: 6, height: 6)
                        Text(type.rawValue)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 8))
                        .foregroundColor(periodColor)
                    Text("Period")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
    
    private func dayCell(for date: Date) -> some View {
        let isSelected = Calendar.current.isDate(date, inSameDayAs: viewModel.selectedDate)
        let isToday = Calendar.current.isDateInToday(date)
        let isPeriod = viewModel.isPeriodDay(date)
        let dayWorkouts = viewModel.workouts(on: date)
        
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                viewModel.selectedDate = date
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 4) {
                    Text("\(Calendar.current.component(.day, from: date))")
                        .font(.subheadline.weight(isSelected || isToday ? .bold : .regular))
                        .foregroundColor(
                            isSelected ? .white : (isPeriod ? periodColor : (isToday ? .brandPink : .primary))
                        )
                    
                    // Workout type color dots
                    HStack(spacing: 3) {
                        ForEach(dayWorkouts.prefix(3)) { item in
                            Circle()
                                .fill(isSelected ? Color.white : item.plan.workoutType.color)
                                .frame(width: 5, height: 5)
                        }
                    }
                    .frame(height: 5)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    isSelected
                    ? Color.brandPink
                    : (isPeriod ? periodColor.opacity(0.12) : (isToday ? Color.brandPink.opacity(0.08) : Color.clear))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                // Period marker droplet in top-right corner
                if isPeriod {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 7))
                        .foregroundColor(isSelected ? .white : periodColor)
                        .padding(4)
                }
            }
        }
    }
    
    // Selected Date & Action Buttons
    
    private var selectedDayHeaderAndActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(viewModel.selectedDate.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                
                Spacer()
                
                if viewModel.isPeriodDay(viewModel.selectedDate) {
                    HStack(spacing: 4) {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 10))
                        Text("Period day")
                            .font(.caption2.bold())
                    }
                    .foregroundColor(periodColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(periodColor.opacity(0.12))
                    .clipShape(Capsule())
                }
            }
            
            // Two primary action buttons: Choose workout plan & Mark period day
            HStack(spacing: 10) {
                Button {
                    isShowingScheduleSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "dumbbell.fill")
                            .font(.system(size: 12))
                        Text("Choose workout plan")
                            .font(.caption.bold())
                            .lineLimit(1)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.brandPink)
                    .clipShape(Capsule())
                    .shadow(color: Color.brandPink.opacity(0.25), radius: 6, y: 3)
                }
                
                let isMarkedPeriod = viewModel.isPeriodDay(viewModel.selectedDate)
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.togglePeriodDay(viewModel.selectedDate)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isMarkedPeriod ? "drop.fill" : "drop")
                            .font(.system(size: 12))
                        Text(isMarkedPeriod ? "Unmark period" : "Mark period day")
                            .font(.caption.bold())
                            .lineLimit(1)
                    }
                    .foregroundColor(isMarkedPeriod ? .white : periodColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(isMarkedPeriod ? periodColor : Color.white)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(periodColor.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.03), radius: 4, y: 2)
                }
            }
        }
    }
    
    // Scheduled Workouts for Selected Day
    
    @ViewBuilder
    private var scheduledWorkoutsList: some View {
        let dayWorkouts = viewModel.workoutsForSelectedDate
        
        if !dayWorkouts.isEmpty {
            VStack(spacing: 10) {
                ForEach(dayWorkouts) { scheduled in
                    HStack(spacing: 14) {
                        Button {
                            withAnimation {
                                viewModel.toggleCompletion(for: scheduled.id)
                            }
                        } label: {
                            Image(systemName: scheduled.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22))
                                .foregroundColor(scheduled.isCompleted ? .brandPink : .gray.opacity(0.4))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(scheduled.plan.workoutType.rawValue.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(scheduled.plan.workoutType.color)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(scheduled.plan.workoutType.color.opacity(0.14))
                                .clipShape(Capsule())
                            
                            Text(scheduled.plan.name)
                                .font(.subheadline.bold())
                                .strikethrough(scheduled.isCompleted)
                                .foregroundColor(scheduled.isCompleted ? .secondary : .primary)
                            
                            Text("\(scheduled.plan.exerciseCountText) • ~\(scheduled.plan.estimatedMinutes) min")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button {
                            onStartWorkout?(scheduled.plan)
                        } label: {
                            Image(systemName: "play.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                                .frame(width: 34, height: 34)
                                .background(Color.brandPink)
                                .clipShape(Circle())
                        }
                    }
                    .padding(14)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
                    .contextMenu {
                        Button(role: .destructive) {
                            withAnimation {
                                viewModel.removeScheduledWorkout(id: scheduled.id)
                            }
                        } label: {
                            Label("Remove workout", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }
    
    // Dynamic Phase Advice Card (Bottom)
    
    private var phaseAdviceCard: some View {
        let info = viewModel.cyclePhaseInfo(for: viewModel.selectedDate)
        let phase = info.phase
        
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(phase.accentColor.opacity(0.15))
                        .frame(width: 42, height: 42)
                    
                    Image(systemName: phase.iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(phase.accentColor)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("CYCLE DAY \(info.cycleDay)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.6)
                        .foregroundColor(phase.accentColor)
                    
                    Text(phase.rawValue)
                        .font(.headline.bold())
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                // Recommended workout focus badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(phase.recommendedWorkoutType.color)
                        .frame(width: 6, height: 6)
                    Text("Best: \(phase.recommendedWorkoutType.rawValue)")
                        .font(.caption2.bold())
                        .foregroundColor(.primary.opacity(0.8))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.appBackground)
                .clipShape(Capsule())
            }
            
            Text(phase.trainingAdvice)
                .font(.subheadline)
                .foregroundColor(.primary.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(phase.accentColor.opacity(0.25), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
}