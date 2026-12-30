import SwiftUI

struct Meal: Identifiable, Codable {
    var id = UUID()
    var name: String
    var calories: Int
    var category: String
    var date: Date
    var photoFilename: String?
}

@MainActor
final class MealStore: ObservableObject {
    @Published private(set) var meals: [Meal] = []
    private let fileURL: URL

    init() {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = folder.appendingPathComponent("meals.json")
        load()
    }

    var todaysMeals: [Meal] {
        meals.filter { Calendar.current.isDateInToday($0.date) }.sorted { $0.date > $1.date }
    }

    var todaysCalories: Int {
        todaysMeals.reduce(0) { $0 + $1.calories }
    }

    func add(name: String, calories: Int, category: String, photoData: Data?) {
        var meal = Meal(name: name, calories: calories, category: category, date: .now, photoFilename: nil)
        meal.photoFilename = savePhoto(photoData)
        meals.append(meal)
        save()
    }

    func update(_ meal: Meal, name: String, calories: Int, category: String, photoData: Data?) {
        guard let index = meals.firstIndex(where: { $0.id == meal.id }) else { return }
        var updatedMeal = meal
        updatedMeal.name = name
        updatedMeal.calories = calories
        updatedMeal.category = category
        if let photoData {
            deletePhoto(for: meal)
            updatedMeal.photoFilename = savePhoto(photoData)
        }
        meals[index] = updatedMeal
        save()
    }

    func delete(_ meal: Meal) {
        meals.removeAll { $0.id == meal.id }
        deletePhoto(for: meal)
        save()
    }

    func photoURL(for meal: Meal) -> URL? {
        guard let filename = meal.photoFilename else { return nil }
        return fileURL.deletingLastPathComponent().appendingPathComponent(filename)
    }

    private func savePhoto(_ photoData: Data?) -> String? {
        guard let photoData,
              let image = UIImage(data: photoData),
              let compressed = image.jpegData(compressionQuality: 0.78) else { return nil }
        let imageName = "meal-\(UUID().uuidString).jpg"
        let imageURL = fileURL.deletingLastPathComponent().appendingPathComponent(imageName)
        do {
            try compressed.write(to: imageURL, options: .atomic)
            return imageName
        } catch {
            return nil
        }
    }

    private func deletePhoto(for meal: Meal) {
        guard let filename = meal.photoFilename else { return }
        try? FileManager.default.removeItem(
            at: fileURL.deletingLastPathComponent().appendingPathComponent(filename)
        )
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Meal].self, from: data) else { return }
        meals = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(meals) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
