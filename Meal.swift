import SwiftUI

struct Meal: Identifiable, Codable {
    var id = UUID()
    var name: String
    var calories: Int
    var category: String
    var date: Date
    var photoFilename: String?
}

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

    var todaysCalories: Int { todaysMeals.reduce(0) { $0 + $1.calories } }

    func add(name: String, calories: Int, category: String, photoData: Data?) {
        var filename: String?
        if let photoData, let image = UIImage(data: photoData), let compressed = image.jpegData(compressionQuality: 0.78) {
            let imageName = "meal-\(UUID().uuidString).jpg"
            let imageURL = fileURL.deletingLastPathComponent().appendingPathComponent(imageName)
            try? compressed.write(to: imageURL, options: .atomic)
            filename = imageName
        }
        meals.append(Meal(name: name, calories: calories, category: category, date: .now, photoFilename: filename))
        save()
    }

    func delete(_ meal: Meal) {
        meals.removeAll { $0.id == meal.id }
        if let filename = meal.photoFilename {
            try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent().appendingPathComponent(filename))
        }
        save()
    }

    func photoURL(for meal: Meal) -> URL? {
        guard let filename = meal.photoFilename else { return nil }
        return fileURL.deletingLastPathComponent().appendingPathComponent(filename)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL), let decoded = try? JSONDecoder().decode([Meal].self, from: data) else { return }
        meals = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(meals) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
