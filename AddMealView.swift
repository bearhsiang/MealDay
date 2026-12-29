import PhotosUI
import SwiftUI

struct AddMealView: View {
    @EnvironmentObject private var store: MealStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var calories = ""
    @State private var category = "Breakfast"
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingCamera = false
    @State private var showingSourceChoice = false
    @State private var showingCameraUnavailable = false

    private let categories = ["Breakfast", "Lunch", "Dinner", "Snack", "Drink"]
    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        photoPreview
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Add a meal photo").font(.system(size: 16, weight: .semibold, design: .rounded))
                            Text("Keep a visual record with your entry").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Button { showingSourceChoice = true } label: {
                            Image(systemName: "camera.fill").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 40, height: 40).background(ink, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 5)
                    .contentShape(Rectangle())
                    .onTapGesture { showingSourceChoice = true }
                } header: { Text("PHOTO") }

                Section("MEAL DETAILS") {
                    TextField("What did you eat?", text: $name)
                        .textInputAutocapitalization(.sentences)
                    Picker("Meal", selection: $category) { ForEach(categories, id: \.self) { Text($0) } }
                    HStack {
                        Text("Calories")
                        Spacer()
                        TextField("e.g. 450", text: $calories).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 100)
                        Text("kcal").foregroundStyle(.secondary)
                    }
                }
                Section {
                    Label("Add a calorie estimate from the label, recipe, or your best guess. You can update it any time.", systemImage: "info.circle")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.add(name: name.trimmingCharacters(in: .whitespacesAndNewlines), calories: Int(calories) ?? 0, category: category, photoData: photoData)
                        dismiss()
                    }
                    .fontWeight(.semibold).disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || Int(calories) == nil)
                }
            }
            .confirmationDialog("Add a photo", isPresented: $showingSourceChoice, titleVisibility: .visible) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) { Button("Take Photo") { showingCamera = true } }
                else { Button("Camera unavailable") { showingCameraUnavailable = true } }
                PhotosPicker(selection: $selectedPhoto, matching: .images) { Text("Choose from Photos") }
                Button("Cancel", role: .cancel) { }
            }
            .sheet(isPresented: $showingCamera) {
                CameraPicker { image in photoData = image.jpegData(compressionQuality: 0.8) }
                    .ignoresSafeArea()
            }
            .alert("Camera unavailable", isPresented: $showingCameraUnavailable) {
                Button("OK", role: .cancel) { }
            } message: { Text("Use the photo library on this device or choose a photo instead.") }
            .onChange(of: selectedPhoto) { _, item in
                Task { photoData = try? await item?.loadTransferable(type: Data.self) }
            }
        }
    }

    @ViewBuilder private var photoPreview: some View {
        if let photoData, let image = UIImage(data: photoData) {
            Image(uiImage: image).resizable().scaledToFill().frame(width: 62, height: 62).clipShape(RoundedRectangle(cornerRadius: 17))
        } else {
            Image(systemName: "photo").font(.system(size: 21, weight: .medium)).foregroundStyle(ink.opacity(0.72))
                .frame(width: 62, height: 62).background(Color(red: 0.89, green: 0.92, blue: 0.85), in: RoundedRectangle(cornerRadius: 17))
        }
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
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
