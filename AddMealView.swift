import PhotosUI
import SwiftUI

struct AddMealView: View {
    @EnvironmentObject private var store: MealStore
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var calories: String
    @State private var category: String
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingPhotoPicker = false
    @State private var showingPhotoLoadError = false
    @State private var isAnalyzingPhoto = false
    @State private var photoAnalysisMessage: String?
    @State private var photoAnalysisID: UUID?
    @State private var photoAnalysisTask: Task<Void, Never>?
    @State private var showingCamera = false
    @State private var showingSourceChoice = false
    @State private var showingCameraUnavailable = false

    private let meal: Meal?
    private let categories = ["Breakfast", "Lunch", "Dinner", "Snack", "Drink"]
    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)
    private let paper = Color(red: 0.96, green: 0.96, blue: 0.92)
    private let sage = Color(red: 0.84, green: 0.89, blue: 0.75)

    init(meal: Meal? = nil) {
        self.meal = meal
        _name = State(initialValue: meal?.name ?? "")
        _calories = State(initialValue: meal.map { String($0.calories) } ?? "")
        _category = State(initialValue: meal?.category ?? "Breakfast")
    }

    private var parsedCalories: Int? {
        guard let value = Int(calories), value >= 0 else { return nil }
        return value
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedCalories != nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(meal == nil ? "Make room for a good meal." : "Update your meal.")
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(ink)
                        Text("Log a meal with details. A photo is optional.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)

                    photoCard

                    if isAnalyzingPhoto {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(ink)
                            Text("Looking at your meal…")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(ink)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(sage.opacity(0.48), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    } else if let photoAnalysisMessage {
                        Label(photoAnalysisMessage, systemImage: "sparkles")
                            .font(.subheadline)
                            .foregroundStyle(ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(sage.opacity(0.48), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    }

                    mealDetailsCard

                    Label(
                        "Photo calorie estimates are approximate. Check the portion and adjust before saving.",
                        systemImage: "info.circle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(ink.opacity(0.68))
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(paper.ignoresSafeArea())
            .navigationTitle(meal == nil ? "New meal" : "Edit meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .tint(ink)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveMeal)
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .confirmationDialog("Add a photo", isPresented: $showingSourceChoice, titleVisibility: .visible) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take Photo") { showingCamera = true }
                } else {
                    Button("Camera unavailable") { showingCameraUnavailable = true }
                }
                Button("Choose from Photos", systemImage: "photo") {
                    showingPhotoPicker = true
                }
                Button("Cancel") { showingSourceChoice = false }
            }
            .photosPicker(isPresented: $showingPhotoPicker, selection: $selectedPhoto, matching: .images)
            .sheet(isPresented: $showingCamera) {
                CameraPicker { image in
                    guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
                    beginPhotoAnalysis(imageData)
                }
                .ignoresSafeArea()
            }
            .alert("Camera unavailable", isPresented: $showingCameraUnavailable) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Use the photo library on this device or choose a photo instead.")
            }
            .alert("Could not load photo", isPresented: $showingPhotoLoadError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Please choose another photo and try again.")
            }
            .onChange(of: selectedPhoto) { _, item in
                guard let item else { return }
                loadAndAnalyzePhoto(item)
            }
            .onDisappear {
                photoAnalysisTask?.cancel()
                photoAnalysisTask = nil
                photoAnalysisID = nil
                isAnalyzingPhoto = false
            }
        }
    }

    private var photoCard: some View {
        Button { showingSourceChoice = true } label: {
            Group {
                if let image = currentPhotoImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 192)
                        .clipped()
                        .overlay {
                            LinearGradient(
                                colors: [.clear, .black.opacity(0.56)],
                                startPoint: .center,
                                endPoint: .bottom
                            )
                        }
                        .overlay(alignment: .bottomLeading) {
                            Label("Change meal photo", systemImage: "camera.fill")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(16)
                        }
                } else {
                    VStack(spacing: 11) {
                        Image(systemName: categoryIcon)
                            .font(.system(size: 27, weight: .medium))
                            .foregroundStyle(ink)
                            .frame(width: 58, height: 58)
                            .background(.white.opacity(0.72), in: Circle())
                        Text("Photo is optional")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundStyle(ink)
                        Text("Your meal will use a category icon unless you add a photo")
                            .font(.caption)
                            .foregroundStyle(ink.opacity(0.68))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 192)
                    .background(
                        LinearGradient(
                            colors: [sage, Color(red: 0.93, green: 0.94, blue: 0.87)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(ink.opacity(0.06), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(currentPhotoImage == nil ? "Add a meal photo" : "Change meal photo")
        .accessibilityHint("Choose a photo from your library or take a new one")
    }

    private var categoryIcon: String {
        switch category {
        case "Breakfast": "sunrise.fill"
        case "Lunch": "sun.max.fill"
        case "Dinner": "moon.stars.fill"
        default: "cup.and.saucer.fill"
        }
    }

    private var mealDetailsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("MEAL DETAILS")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(ink.opacity(0.58))
                .padding(.bottom, 8)

            HStack(spacing: 12) {
                detailIcon("fork.knife")
                TextField("What did you eat?", text: $name)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .textInputAutocapitalization(.sentences)
                    .autocorrectionDisabled(false)
                    .accessibilityLabel("Meal name")
            }
            .padding(.vertical, 13)

            Divider().overlay(ink.opacity(0.06))

            HStack(spacing: 12) {
                detailIcon("tag")
                Text("Category")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                Spacer()
                Menu {
                    ForEach(categories, id: \.self) { option in
                        Button {
                            category = option
                        } label: {
                            if category == option {
                                Label(option, systemImage: "checkmark")
                            } else {
                                Text(option)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(category)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(sage.opacity(0.5), in: Capsule())
                }
                .accessibilityLabel("Category, \(category)")
            }
            .padding(.vertical, 11)

            Divider().overlay(ink.opacity(0.06))

            HStack(spacing: 12) {
                detailIcon("flame")
                Text("Calories")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                Spacer()
                TextField("450", text: $calories)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 76)
                    .accessibilityLabel("Calories")
                Text("kcal")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 13)
        }
        .padding(18)
        .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 23, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .strokeBorder(ink.opacity(0.05), lineWidth: 1)
        }
    }

    private func detailIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(ink.opacity(0.8))
            .frame(width: 34, height: 34)
            .background(sage.opacity(0.42), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }

    private var currentPhotoImage: UIImage? {
        if let photoData, let image = UIImage(data: photoData) {
            return image
        }
        if let meal,
           let url = store.photoURL(for: meal),
           let image = UIImage(contentsOfFile: url.path) {
            return image
        }
        return nil
    }

    private func loadAndAnalyzePhoto(_ item: PhotosPickerItem) {
        let requestID = UUID()
        let originalName = name
        let originalCalories = calories
        photoAnalysisTask?.cancel()
        photoAnalysisID = requestID
        isAnalyzingPhoto = true
        photoAnalysisMessage = nil

        photoAnalysisTask = Task {
            do {
                guard let imageData = try await item.loadTransferable(type: Data.self) else {
                    throw PhotoInputError.couldNotLoad
                }
                guard photoAnalysisID == requestID else { return }
                photoData = imageData
                await analyzePhoto(
                    imageData,
                    requestID: requestID,
                    originalName: originalName,
                    originalCalories: originalCalories
                )
            } catch {
                guard photoAnalysisID == requestID else { return }
                if error is PhotoInputError {
                    showingPhotoLoadError = true
                } else {
                    photoAnalysisMessage = error.localizedDescription
                }
                isAnalyzingPhoto = false
                photoAnalysisID = nil
                photoAnalysisTask = nil
            }
        }
    }

    private func beginPhotoAnalysis(_ imageData: Data) {
        let requestID = UUID()
        let originalName = name
        let originalCalories = calories
        photoAnalysisTask?.cancel()
        photoAnalysisID = requestID
        photoData = imageData
        isAnalyzingPhoto = true
        photoAnalysisMessage = nil

        photoAnalysisTask = Task {
            await analyzePhoto(
                imageData,
                requestID: requestID,
                originalName: originalName,
                originalCalories: originalCalories
            )
        }
    }

    private func analyzePhoto(
        _ imageData: Data,
        requestID: UUID,
        originalName: String,
        originalCalories: String
    ) async {

        do {
            let estimate = try await MealPhotoAnalyzer.analyze(imageData)
            guard photoAnalysisID == requestID, !Task.isCancelled else { return }
            if name == originalName {
                name = estimate.mealName
            }
            if calories == originalCalories {
                calories = String(estimate.calories)
            }
            photoAnalysisMessage = "Photo estimate only. Review the meal and portion before saving."
        } catch {
            guard photoAnalysisID == requestID else { return }
            photoAnalysisMessage = "Photo analysis failed: \(error.localizedDescription)"
        }

        guard photoAnalysisID == requestID else { return }
        isAnalyzingPhoto = false
        photoAnalysisID = nil
        photoAnalysisTask = nil
    }

    private enum PhotoInputError: Error {
        case couldNotLoad
    }

    private func saveMeal() {
        guard let parsedCalories else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let meal {
            store.update(meal, name: trimmedName, calories: parsedCalories, category: category, photoData: photoData)
        } else {
            store.add(name: trimmedName, calories: parsedCalories, category: category, photoData: photoData)
        }
        dismiss()
    }

}

private struct CameraPicker: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPicker

        init(_ parent: CameraPicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
