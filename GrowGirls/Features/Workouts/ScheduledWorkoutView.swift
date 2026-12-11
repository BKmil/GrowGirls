import SwiftUI

struct ScheduleWorkoutView: View {
    let selectedDate: Date
    let onSchedulePlan: (WorkoutPlan) -> Void
    
    @State private var plansViewModel = PlansViewModel()
    @State private var chosenPlan: WorkoutPlan?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBackground.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 18) {
                headerBar
                selectedDateBanner
                
                Text("Choose a workout plan")
                    .font(.headline.bold())
                    .foregroundColor(.primary)
                    .padding(.horizontal, 20)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(plansViewModel.plans) { plan in
                            let isSelected = chosenPlan?.id == plan.id
                            
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    chosenPlan = plan
                                }
                            } label: {
                                HStack(spacing: 14) {
                                    Circle()
                                        .fill(dotColor(for: plan.workoutType))
                                        .frame(width: 10, height: 10)
                                    
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(plan.name)
                                            .font(.subheadline.bold())
                                            .foregroundColor(.primary)
                                        
                                        Text("\(plan.workoutType.rawValue) · \(plan.estimatedMinutes) min")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    ZStack {
                                        Circle()
                                            .fill(isSelected ? Color.brandPink : Color.brandPink.opacity(0.12))
                                            .frame(width: 28, height: 28)
                                        
                                        if isSelected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                    }
                                }
                                .padding(16)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18)
                                        .stroke(isSelected ? Color.brandPink : Color.gray.opacity(0.08), lineWidth: isSelected ? 1.5 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 100)
                }
            }
            
            Button {
                if let chosenPlan {
                    onSchedulePlan(chosenPlan)
                    dismiss()
                }
            } label: {
                Text("Add to calendar")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(chosenPlan != nil ? Color.brandPink : Color.brandPink.opacity(0.4))
                    .clipShape(Capsule())
                    .shadow(color: chosenPlan != nil ? Color.brandPink.opacity(0.3) : .clear, radius: 8, y: 4)
            }
            .disabled(chosenPlan == nil)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .task {
            await plansViewModel.loadPlans()
            if !plansViewModel.plans.contains(where: { $0.id == chosenPlan?.id }) {
                chosenPlan = plansViewModel.plans.first
            }
        }
    }
    
    private var headerBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                    .frame(width: 38, height: 38)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
            
            Text("Schedule workout")
                .font(.title2.bold())
                .foregroundColor(.primary)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }
    
    private var selectedDateBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("SELECTED DATE")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundColor(.brandPink)
                
                Text(selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(.headline.bold())
                    .foregroundColor(.primary)
            }
            
            Spacer()
            
            Image(systemName: "calendar")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.brandPink)
        }
        .padding(16)
        .background(Color.planSoftPink)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 20)
    }
    
    private func dotColor(for type: WorkoutTypeTag) -> Color {
        switch type {
        case .strength: return Color.brandPink
        case .cardio:   return Color.typeCardioOrange
        case .mobility: return Color.typeMobilityPurple
        case .hybrid:   return Color.typeHybridBlue
        }
    }
}
