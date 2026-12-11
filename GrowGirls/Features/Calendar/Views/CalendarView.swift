import SwiftUI

struct CalendarView: View {
    @State private var viewModel = CalendarViewModel()
    @State private var isShowingScheduleSheet = false
    
    private let weekdaySymbols = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    monthHeaderBar
                    calendarGridCard
                    legendRow
                    selectedDayCard
                    if let error = viewModel.errorMessage {
                        Text(error).foregroundStyle(.secondary)
                        Button("Try again") { Task { await viewModel.loadCalendarData() } }
                    }
                    cyclePhaseInsightCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 115)
            }
        }
        .navigationBarHidden(true)
        .task {
            await viewModel.loadCalendarData()
        }
        .sheet(isPresented: $isShowingScheduleSheet) {
            ScheduleWorkoutView(
                selectedDate: viewModel.selectedDate,
                onSchedulePlan: { chosenPlan in
                    viewModel.assignPlan(chosenPlan, to: viewModel.selectedDate)
                }
            )
        }
    }
    
    private var monthHeaderBar: some View {
        HStack {
            Text(viewModel.currentMonth.formatted(.dateTime.month(.wide).year()))
                .font(.title2.bold())
                .foregroundColor(.primary)
            
            Spacer()
            
            HStack(spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        viewModel.changeMonth(by: -1)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                }
                
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        viewModel.changeMonth(by: 1)
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                }
            }
        }
    }
    
    private var calendarGridCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(Array(viewModel.daysInMonth().enumerated()), id: \.offset) { _, date in
                    if let date {
                        dayCell(for: date)
                    } else {
                        Color.clear
                            .frame(height: 44)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.03), radius: 8, y: 3)
    }
    
    private func dayCell(for date: Date) -> some View {
        let isSelected = Calendar.current.isDate(date, inSameDayAs: viewModel.selectedDate)
        let isPeriod = viewModel.isPeriodDay(date)
        let isOvulation = viewModel.isOvulationWindowDay(date)
        let dayWorkouts = viewModel.workouts(on: date)
        
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                viewModel.selectedDate = date
            }
        } label: {
            VStack(spacing: 3) {
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? .white : .primary)
                
                HStack(spacing: 3) {
                    ForEach(dayWorkouts.prefix(3)) { item in
                        Circle()
                            .fill(isSelected ? Color.white : workoutDotColor(for: item.plan.workoutType))
                            .frame(width: 4.5, height: 4.5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                Circle()
                    .fill(
                        isSelected
                        ? Color.darkBurgundy
                        : (isPeriod ? Color.exploreLilac : (isOvulation ? Color.ovulationMint : Color.clear))
                    )
                    .frame(width: 40, height: 40)
            )
        }
        .buttonStyle(.plain)
    }
    
    private var legendRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                legendItem(color: Color.exploreLilac, label: "Period")
                legendItem(color: Color.ovulationMint, label: "Ovulation")
                legendItem(color: Color.brandPink, label: "Strength")
                legendItem(color: Color.typeCardioOrange, label: "Cardio")
                legendItem(color: Color.typeMobilityPurple, label: "Mobility")
                legendItem(color: Color.typeHybridBlue, label: "Hybrid")
            }
            .padding(.horizontal, 2)
        }
    }
    
    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundColor(.secondary)
        }
    }
    
    private var selectedDayCard: some View {
        let isPeriod = viewModel.isPeriodDay(viewModel.selectedDate)
        
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(viewModel.selectedDateHeadlineLabel)
                        .font(.headline.bold())
                        .foregroundColor(.primary)
                    
                    Text(viewModel.plannedWorkoutSummaryText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        viewModel.togglePeriodDay(viewModel.selectedDate)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: isPeriod ? "drop.fill" : "drop")
                            .font(.system(size: 11, weight: .bold))
                        Text("Period")
                            .font(.caption.bold())
                    }
                    .foregroundColor(isPeriod ? .white : .brandPink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isPeriod ? Color.brandPink : Color.planSoftPink)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                
                Button {
                    isShowingScheduleSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .bold))
                        Text("Schedule")
                            .font(.caption.bold())
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.brandPink)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            
            if !viewModel.workoutsForSelectedDate.isEmpty {
                VStack(spacing: 8) {
                    ForEach(viewModel.workoutsForSelectedDate) { item in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(workoutDotColor(for: item.plan.workoutType))
                                .frame(width: 9, height: 9)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.plan.name)
                                    .font(.subheadline.bold())
                                    .foregroundColor(.primary)
                                
                                Text("\(item.plan.workoutType.rawValue) · \(item.plan.estimatedMinutes) min")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Button {
                                withAnimation {
                                    viewModel.removeScheduledWorkout(id: item.id)
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(8)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.appBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.03), radius: 8, y: 3)
    }
    
    @ViewBuilder
    private var cyclePhaseInsightCard: some View {
        if let info = viewModel.cyclePhaseInfo(for: viewModel.selectedDate) {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: info.phase.iconName)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(info.phase.accentColor)
                
                Text("ESTIMATED DAY \(info.cycleDay) · \(info.phase.rawValue.uppercased())")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .foregroundColor(.primary.opacity(0.75))
            }
            
            Text(info.phase.headlineTitle)
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            Text(info.phase.trainingAdvice)
                .font(.caption)
                .foregroundColor(.primary.opacity(0.75))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(info.phase.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        } else {
            Text("Mark a period day to see an estimated cycle phase.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
    
    private func workoutDotColor(for type: WorkoutTypeTag) -> Color {
        switch type {
        case .strength: return Color.brandPink
        case .cardio:   return Color.typeCardioOrange
        case .mobility: return Color.typeMobilityPurple
        case .hybrid:   return Color.typeHybridBlue
        }
    }
}
