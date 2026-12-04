import SwiftUI
import Charts

struct ProgressStatsView: View {
    @State private var viewModel = ProgressStatsViewModel()
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerView
                timeRangeSegmentedPicker
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        metricSelectorPills
                        chartCard
                        muscleBalanceCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 115) // Space for CustomTabBar
                }
            }
        }
        .navigationBarHidden(true)
    }
    
    // Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Progress")
                    .font(.title2.bold())
                    .foregroundColor(.primary)
                
                Text("Volume, duration & muscle distribution")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
    
    private var timeRangeSegmentedPicker: some View {
        HStack(spacing: 6) {
            ForEach(StatsTimeRange.allCases) { range in
                let isSelected = viewModel.selectedRange == range
                
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.selectedRange = range
                    }
                } label: {
                    Text(range.rawValue)
                        .font(.subheadline.weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : .primary.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(isSelected ? Color.brandPink : Color.clear)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(5)
        .background(Color.white)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
        .padding(.horizontal, 20)
    }
    
    private var metricSelectorPills: some View {
        HStack(spacing: 10) {
            ForEach(StatsChartMetric.allCases) { metric in
                let isSelected = viewModel.selectedMetric == metric
                
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.selectedMetric = metric
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: metric.iconName)
                            .font(.system(size: 12, weight: .semibold))
                        Text(metric.rawValue)
                            .font(.caption.bold())
                    }
                    .foregroundColor(isSelected ? .white : .primary.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(isSelected ? metric.accentColor : Color.white)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(isSelected ? Color.clear : Color.gray.opacity(0.15), lineWidth: 1)
                    )
                    .shadow(color: isSelected ? metric.accentColor.opacity(0.25) : .black.opacity(0.02), radius: 5, y: 2)
                }
            }
        }
    }
    
    private var chartCard: some View {
        let accent = viewModel.selectedMetric.accentColor
        
        return VStack(alignment: .leading, spacing: 16) {
            // Top summary header inside chart card
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL \(viewModel.selectedMetric.rawValue.uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.6)
                        .foregroundColor(.secondary)
                    
                    Text(viewModel.formattedTotalForPeriod)
                        .font(.title2.bold())
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("AVG / ACTIVE")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.6)
                        .foregroundColor(.secondary)
                    
                    Text(viewModel.formattedAveragePerSession)
                        .font(.subheadline.bold())
                        .foregroundColor(accent)
                }
            }
            
            // Swift Charts Bar Chart
            Chart(viewModel.chartPoints) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value(viewModel.selectedMetric.rawValue, point.value)
                )
                .foregroundStyle(
                    point.isCurrentPeriod
                    ? AnyShapeStyle(accent.gradient)
                    : AnyShapeStyle(accent.opacity(0.45))
                )
                .cornerRadius(8)
            }
            .frame(height: 190)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.8, dash: [4]))
                        .foregroundStyle(Color.gray.opacity(0.2))
                    AxisValueLabel()
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel()
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.primary.opacity(0.75))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: viewModel.selectedRange)
            .animation(.easeInOut(duration: 0.25), value: viewModel.selectedMetric)
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
    
    // Muscle Balance Horizontal Progress Bars
    
    private var muscleBalanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Muscle Balance")
                        .font(.headline.bold())
                        .foregroundColor(.primary)
                    
                    Text("Volume distribution by muscle group")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text(viewModel.selectedRange.rawValue)
                    .font(.caption2.bold())
                    .foregroundColor(.brandPink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.brandPink.opacity(0.12))
                    .clipShape(Capsule())
            }
            
            VStack(spacing: 14) {
                ForEach(viewModel.muscleBalance) { item in
                    MuscleBalanceRow(item: item)
                }
            }
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
}

// Single Horizontal Progress Bar Row

struct MuscleBalanceRow: View {
    let item: MuscleBalanceItem
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(item.color)
                        .frame(width: 8, height: 8)
                    
                    Text(item.muscleGroup)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                Text("\(item.setsCount) sets • \(Int(item.percentage * 100))%")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(item.color.opacity(0.14))
                        .frame(height: 10)
                    
                    Capsule()
                        .fill(item.color)
                        .frame(width: max(12, geometry.size.width * item.percentage), height: 10)
                        .animation(.easeOut(duration: 0.4), value: item.percentage)
                }
            }
            .frame(height: 10)
        }
    }
}