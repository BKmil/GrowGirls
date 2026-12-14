import SwiftUI
import AVKit

struct ExerciseDetailView: View {
    @State private var viewModel: ExerciseDetailViewModel
    @Environment(\.dismiss) private var dismiss
    
    var onFavoriteChanged: ((Bool) -> Void)?
    
    init(
        exercise: Exercise,
        personalBest: ExercisePersonalBest? = nil,
        onFavoriteChanged: ((Bool) -> Void)? = nil
    ) {
        _viewModel = State(initialValue: ExerciseDetailViewModel(
            exercise: exercise,
            personalBest: personalBest
        ))
        self.onFavoriteChanged = onFavoriteChanged
    }
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 14) {
                headerBar
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        mediaCardSection
                        tagsRowSection
                        howToPerformSection
                        lastPerformanceCard
                        if let error = viewModel.errorMessage {
                            Text(error).foregroundStyle(.secondary)
                        }
                        if !viewModel.records.isEmpty {
                            Text("Personal records").font(.headline)
                            ForEach(Array(viewModel.records.enumerated()), id: \.offset) { _, record in
                                LabeledContent(record.formattedSummary, value: record.achievedAt?.formatted(date: .abbreviated, time: .omitted) ?? "")
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 32)
                }
            }
        }
        .navigationBarHidden(true)
        .task {
            await viewModel.refreshDetail()
        }
    }
    
    private var headerBar: some View {
        HStack(spacing: 12) {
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
            
            Text(viewModel.exercise.name)
                .font(.title2.bold())
                .foregroundColor(.primary)
                .lineLimit(1)
            
            Spacer()
            
            Button {
                Task {
                    await viewModel.toggleFavorite()
                    onFavoriteChanged?(viewModel.isFavorite)
                }
            } label: {
                Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(viewModel.isFavorite ? Color.brandPink : .gray.opacity(0.75))
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
    
    private var mediaCardSection: some View {
        Group {
            if let url = viewModel.exercise.resolvedMediaURL, viewModel.exercise.mediaType == "video" {
                VideoPlayer(player: AVPlayer(url: url))
            } else if let url = viewModel.exercise.resolvedMediaURL {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    mediaPlaceholder
                }
            } else {
                mediaPlaceholder
            }
        }
        .frame(height: 220)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
    
    private var mediaPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white)
            
            VStack(spacing: 10) {
                Image(systemName: viewModel.exercise.mediaType == "video" ? "play.circle.fill" : "dumbbell.fill")
                    .font(.system(size: 38))
                    .foregroundColor(Color.brandPink.opacity(0.45))
                
                Text("Exercise media preview")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private var tagsRowSection: some View {
        HStack(spacing: 10) {
            Text(viewModel.muscleTagLabel)
                .font(.caption.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Color.brandPink)
                .clipShape(Capsule())
            
            Text(viewModel.secondaryTagLabel)
                .font(.caption.weight(.medium))
                .foregroundColor(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Color.white)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.gray.opacity(0.14), lineWidth: 1)
                )
            
            Spacer()
        }
    }
    
    private var howToPerformSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How to perform")
                .font(.headline.bold())
                .foregroundColor(.primary)
            
            Text(viewModel.exercise.instructions)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 2)
    }
    
    private var lastPerformanceCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("LAST PERFORMANCE")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.6)
                .foregroundColor(.secondary)
            
            Text(viewModel.formattedLastPerformance)
                .font(.title3.bold())
                .foregroundColor(.primary)
            
            if viewModel.hasPersonalBestBadge {
                Text("Personal best")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(Color.positiveMint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.gray.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.02), radius: 6, y: 2)
        .padding(.top, 4)
    }
}
