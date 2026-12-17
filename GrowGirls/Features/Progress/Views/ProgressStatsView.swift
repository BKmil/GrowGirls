import SwiftUI
import Charts

struct ProgressStatsView: View {
    @State private var viewModel = ProgressStatsViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 18) {
                headerBar
                timeRangePills
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 26) {
                        if let error = viewModel.errorMessage {
                            Text(error).foregroundStyle(.secondary)
                            Button("Try again") { Task { await viewModel.loadStats() } }
                        }
                        darkStatsCarouselCard
                        muscleBalanceSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 110)
                }
            }
        }
        .navigationBarHidden(true)
        .task(id: viewModel.selectedRange) {
            await viewModel.loadStats()
        }
    }
    
    private var headerBar: some View {
        HStack(spacing: 14) {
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
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Progress")
                    .font(.title2.bold())
                    .foregroundColor(.primary)
                
                Text(viewModel.dateRangeLabel)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var timeRangePills: some View {
        HStack(spacing: 10) {
            ForEach(StatsTimeRange.allCases) { range in
                let isSelected = viewModel.selectedRange == range
                
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        viewModel.selectedRange = range
                    }
                } label: {
                    Text(range.rawValue)
                        .font(.subheadline.weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : .primary.opacity(0.65))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(isSelected ? Color.brandPink : Color.white)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? Color.clear : Color.gray.opacity(0.14), lineWidth: 1)
                        )
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
    }
    
    private var darkStatsCarouselCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(viewModel.currentSlide.headerTitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.white.opacity(0.8))
                    
                    Spacer()
                    
                    Text(viewModel.dateRangeLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.white.opacity(0.65))
                }
                
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(viewModel.formattedHeroValue)
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text(viewModel.currentSlide.unitSuffix)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.white.opacity(0.85))
                }
                
                Text(viewModel.deltaCaptionText)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(viewModel.deltaPercentage >= 0 ? Color.positiveMint : Color.chartBarPink)
            }
            .padding(.horizontal, 12)
            
            HStack(spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.goToPreviousSlide()
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
                
                VStack(spacing: 6) {
                    Chart(viewModel.activeBarPoints) { point in
                        BarMark(
                            x: .value("Bucket", point.id),
                            y: .value("Value", max(point.value, 0.05)),
                            width: .fixed(4)
                        )
                        .foregroundStyle(point.id % 3 == 0 ? Color.chartBarPink.opacity(0.65) : Color.chartBarPink)
                        .clipShape(Capsule())
                    }
                    .chartXAxis(.hidden)
                    .chartYAxis(.hidden)
                    .frame(height: 118)
                    .animation(.easeInOut(duration: 0.25), value: viewModel.activeSlideIndex)
                    .animation(.easeInOut(duration: 0.25), value: viewModel.selectedRange)
                    
                    HStack {
                        Text(viewModel.startDateLabel)
                        Spacer()
                        Text(viewModel.endDateLabel)
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.55))
                }
                
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.goToNextSlide()
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }
            .gesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if value.translation.width < 0 {
                                viewModel.goToNextSlide()
                            } else {
                                viewModel.goToPreviousSlide()
                            }
                        }
                    }
            )
            
            HStack(spacing: 7) {
                ForEach(StatsCarouselSlide.allCases) { slide in
                    Circle()
                        .fill(slide.rawValue == viewModel.activeSlideIndex ? Color.white : Color.white.opacity(0.3))
                        .frame(width: 6, height: 6)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 24)
        .background(Color.darkBurgundy)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .shadow(color: Color.darkBurgundy.opacity(0.22), radius: 12, y: 5)
    }
    
    private var muscleBalanceSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Muscle balance")
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            VStack(spacing: 16) {
                ForEach(viewModel.muscleBalanceItems) { item in
                    VStack(spacing: 7) {
                        HStack {
                            Text(item.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            Text("\(item.percentage)%")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)
                        }
                        
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.brandPink.opacity(0.14))
                                    .frame(height: 8)
                                
                                Capsule()
                                    .fill(Color.brandPink)
                                    .frame(
                                        width: geometry.size.width * (CGFloat(item.percentage) / 100.0),
                                        height: 8
                                    )
                                    .animation(.easeOut(duration: 0.35), value: item.percentage)
                            }
                        }
                        .frame(height: 8)
                    }
                }
            }
        }
    }
}