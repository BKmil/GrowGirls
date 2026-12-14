import SwiftUI
import PhotosUI

struct ProfileView: View {
    @State private var viewModel = ProfileViewModel()
    @State private var selectedAvatarItem: PhotosPickerItem? = nil
    @State private var isShowingBirthDatePicker = false
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.appBackground.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    avatarHeaderSection
                    statsSummaryRow
                    viewWorkoutStatsButton
                    biometricsFormSection
                    bmiCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 115)
            }
            .scrollDismissesKeyboard(.interactively)
            
            NavigationLink {
                SettingsView()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            }
            .padding(.trailing, 20)
            .padding(.top, 10)
        }
        .navigationBarHidden(true)
        .task {
            viewModel.loadProfile()
            await viewModel.loadActivity()
        }
        .onChange(of: selectedAvatarItem) {
            Task {
                if let item = selectedAvatarItem,
                   let data = try? await item.loadTransferable(type: Data.self) {
                    viewModel.avatarImageData = data
                }
            }
        }
        .sheet(isPresented: $isShowingBirthDatePicker) {
            birthDatePickerSheet
                .presentationDetents([.height(340)])
                .presentationDragIndicator(.visible)
        }
    }
    
    private var avatarHeaderSection: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let data = viewModel.avatarImageData,
                       let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    } else if let urlString = viewModel.avatarUrl,
                              let url = URL(string: urlString) {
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
                .frame(width: 88, height: 88)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                )
                .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
                
                PhotosPicker(selection: $selectedAvatarItem, matching: .images) {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.brandPink)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                        )
                }
                .buttonStyle(.plain)
            }
            
            VStack(spacing: 3) {
                Text(viewModel.fullName)
                    .font(.title3.bold())
                    .foregroundColor(.primary)
                
                Text(viewModel.memberSinceText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }
    
    private var avatarFallbackView: some View {
        ZStack {
            Circle()
                .fill(Color.brandPink.opacity(0.14))
            
            Text(
                viewModel.fullName
                    .split(separator: " ")
                    .prefix(2)
                    .compactMap { $0.first }
                    .map(String.init)
                    .joined()
            )
            .font(.title2.bold())
            .foregroundColor(.brandPink)
        }
    }
    
    private var statsSummaryRow: some View {
        HStack(spacing: 12) {
            statBox(value: "\(viewModel.totalWorkouts)", label: "Workouts")
            statBox(value: "\(viewModel.activeHours)h", label: "Active")
            statBox(value: "\(viewModel.currentStreakDays)", label: "Streak")
        }
    }
    
    private func statBox(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
                .foregroundColor(.primary)
            
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.gray.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.02), radius: 5, y: 2)
    }
    
    private var viewWorkoutStatsButton: some View {
        NavigationLink {
            ProgressStatsView()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 13, weight: .semibold))
                
                Text("View workout stats")
                    .font(.subheadline.bold())
            }
            .foregroundColor(.brandPink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.planSoftPink)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
    
    private var biometricsFormSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Weight (kg)")
                    .font(.caption.bold())
                    .foregroundColor(.primary)
                
                TextField("Enter weight", text: $viewModel.weightKgText)
                    .keyboardType(.decimalPad)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 15)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                    )
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Height (cm)")
                    .font(.caption.bold())
                    .foregroundColor(.primary)
                
                TextField("Enter height", text: $viewModel.heightCmText)
                    .keyboardType(.decimalPad)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 15)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                    )
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Birth date")
                    .font(.caption.bold())
                    .foregroundColor(.primary)
                
                Button {
                    isShowingBirthDatePicker = true
                } label: {
                    HStack {
                        Text(viewModel.formattedBirthDate)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Image(systemName: "calendar")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.primary.opacity(0.75))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 15)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            if let error = viewModel.errorMessage {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
            Button(viewModel.isSaving ? "Saving…" : "Save profile") {
                Task { await viewModel.saveBiometrics() }
            }
            .buttonStyle(.borderedProminent)
            .tint(.brandPink)
            .disabled(viewModel.isSaving)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
    
    private var bmiCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("YOUR BMI")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundColor(.white.opacity(0.75))
                
                Text(viewModel.formattedBMI)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Text(viewModel.bmiValue > 0 ? viewModel.bmiCategory.label : "Add height and weight")
                .font(.caption.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.14))
                .clipShape(Capsule())
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
        .background(Color.darkBurgundy)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.darkBurgundy.opacity(0.22), radius: 10, y: 4)
    }
    
    private var birthDatePickerSheet: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Birth date")
                    .font(.headline.bold())
                
                Spacer()
                
                Button("Done") {
                    viewModel.hasBirthDate = true
                    isShowingBirthDatePicker = false
                }
                .font(.subheadline.bold())
                .foregroundColor(.brandPink)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            
            DatePicker(
                "",
                selection: $viewModel.birthDate,
                in: ...Date(),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .tint(.brandPink)
            .padding(.horizontal, 12)
        }
        .background(Color.appBackground.ignoresSafeArea())
    }
}
