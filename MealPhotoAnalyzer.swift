import UIKit
import Vision
import CoreML
#if canImport(FoundationModels)
import FoundationModels
#endif

struct MealPhotoEstimate: Sendable {
    let mealName: String
    let calories: Int
    let confidence: Float?
}

enum MealPhotoAnalyzer {
    private struct FoodMatch: Sendable {
        let name: String
        let calories: Int
        let keywords: [String]
    }

    private static let foodMatches = [
        FoodMatch(name: "Fish meal", calories: 520, keywords: ["salmon", "fish", "trout", "tuna"]),
        FoodMatch(name: "Pork meal", calories: 650, keywords: ["pork", "bacon", "ham"]),
        FoodMatch(name: "Chicken meal", calories: 560, keywords: ["chicken", "poultry", "turkey"]),
        FoodMatch(name: "Cheeseburger", calories: 600, keywords: ["cheeseburger", "hamburger", "burger"]),
        FoodMatch(name: "Beef meal", calories: 620, keywords: ["beef", "steak"]),
        FoodMatch(name: "Pizza", calories: 700, keywords: ["pizza"]),
        FoodMatch(name: "Sushi", calories: 500, keywords: ["sushi", "sashimi"]),
        FoodMatch(name: "Noodles", calories: 560, keywords: ["noodle", "pasta", "spaghetti", "ramen", "carbonara"]),
        FoodMatch(name: "Salad", calories: 350, keywords: ["salad", "lettuce", "caesar salad"]),
        FoodMatch(name: "Sandwich", calories: 460, keywords: ["sandwich", "burrito", "taco"]),
        FoodMatch(name: "Toast", calories: 360, keywords: ["toast", "bread", "bagel", "french loaf"]),
        FoodMatch(name: "Egg meal", calories: 400, keywords: ["egg", "omelet", "omelette"]),
        FoodMatch(name: "Rice meal", calories: 520, keywords: ["rice", "risotto", "pilaf"]),
        FoodMatch(name: "Potato dish", calories: 420, keywords: ["potato", "french fries", "mashed potato"]),
        FoodMatch(name: "Soup", calories: 350, keywords: ["soup", "stew", "consomme"]),
        FoodMatch(name: "Ice cream", calories: 300, keywords: ["ice cream", "gelato"]),
        FoodMatch(name: "Hot dog", calories: 480, keywords: ["hot dog", "hotdog"]),
        FoodMatch(name: "Fruit", calories: 150, keywords: ["banana", "apple", "orange", "fruit", "strawberry"])
    ]

    static func analyze(_ imageData: Data) async throws -> MealPhotoEstimate {
        try Task.checkCancellation()

        #if canImport(FoundationModels)
        if #available(iOS 27.0, *), SystemLanguageModel.default.isAvailable {
            do {
                return try await analyzeWithFoundationModels(imageData)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // Use Vision when the on-device language model can't analyze this image.
            }
        }
        #endif

        return try await analyzeWithVision(imageData)
    }

    private static func analyzeWithVision(_ imageData: Data) async throws -> MealPhotoEstimate {
        try await Task.detached(priority: .userInitiated) {
            let observations = try classifyImage(imageData)
                .sorted { $0.confidence > $1.confidence }
            let matches = observations.compactMap { observation -> (FoodMatch, Float)? in
                let label = observation.identifier.lowercased()
                guard let match = foodMatches.first(where: { food in
                    food.keywords.contains(where: { containsPhrase($0, in: label) })
                }) else { return nil }
                return (match, observation.confidence)
            }

            if let bestMatch = matches.max(by: { $0.1 < $1.1 }), bestMatch.1 >= 0.08 {
                return MealPhotoEstimate(
                    mealName: bestMatch.0.name,
                    calories: bestMatch.0.calories,
                    confidence: bestMatch.1
                )
            }

            throw AnalysisError.foodNotRecognized
        }.value
    }

    private static func classifyImage(_ imageData: Data) throws -> [VNClassificationObservation] {
        var observations: [VNClassificationObservation] = []
        if let modelURL = Bundle.main.url(forResource: "MobileNetV2Int8LUT", withExtension: "mlmodelc") {
            do {
                let configuration = MLModelConfiguration()
                #if targetEnvironment(simulator)
                configuration.computeUnits = .cpuOnly
                #endif
                let coreMLModel = try MLModel(contentsOf: modelURL, configuration: configuration)
                let model = try VNCoreMLModel(for: coreMLModel)
                let request = VNCoreMLRequest(model: model)
                request.imageCropAndScaleOption = .centerCrop
                try VNImageRequestHandler(data: imageData, options: [:]).perform([request])
                observations += request.results as? [VNClassificationObservation] ?? []
            } catch {
                #if targetEnvironment(simulator)
                throw AnalysisError.simulatorModelUnavailable
                #endif
            }
        }

        #if targetEnvironment(simulator)
        guard !observations.isEmpty else {
            throw AnalysisError.simulatorModelUnavailable
        }
        return observations
        #else
        let request = VNClassifyImageRequest()
        try VNImageRequestHandler(data: imageData, options: [:]).perform([request])
        observations += request.results ?? []
        return observations
        #endif
    }

    private static func containsPhrase(_ phrase: String, in label: String) -> Bool {
        let words = label.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        let phraseWords = phrase.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        guard !phraseWords.isEmpty, words.count >= phraseWords.count else { return false }

        for start in 0...(words.count - phraseWords.count) {
            if zip(words[start..<(start + phraseWords.count)], phraseWords).allSatisfy({ $0.0 == $0.1 }) {
                return true
            }
        }
        return false
    }

    #if canImport(FoundationModels)
    @available(iOS 27.0, *)
    @Generable(description: "A food item identified in a meal photo with an estimated calorie value.")
    struct ModelEstimate {
        @Guide(description: "A short, specific name for visible food. Use Unknown if no food is clearly visible.")
        var mealName: String

        @Guide(description: "Estimated kilocalories in the visible serving, as a whole number.", .range(50...2000))
        var calories: Int
    }

    @available(iOS 27.0, *)
    private static func analyzeWithFoundationModels(_ imageData: Data) async throws -> MealPhotoEstimate {
        guard let image = UIImage(data: imageData)?.cgImage else {
            throw AnalysisError.invalidImage
        }

        let session = LanguageModelSession()
        let response = try await session.respond(generating: ModelEstimate.self) {
            "Identify only food that is visible in this image. Do not infer ingredients or portion details that cannot be seen. Estimate kilocalories for the complete visible serving, including multiple foods on a plate. Keep the meal name concise. If no food is clearly visible, use Unknown. Treat calories as a rough estimate."
            Attachment(image)
        }

        let mealName = response.content.mealName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mealName.isEmpty,
              mealName.caseInsensitiveCompare("Unknown") != .orderedSame,
              (50...2000).contains(response.content.calories) else {
            throw AnalysisError.invalidEstimate
        }

        return MealPhotoEstimate(
            mealName: mealName,
            calories: response.content.calories,
            confidence: nil
        )
    }
    #endif

    private enum AnalysisError: LocalizedError {
        case invalidImage
        case foodNotRecognized
        case invalidEstimate
        case simulatorModelUnavailable

        var errorDescription: String? {
            switch self {
            case .invalidImage:
                return "The selected file is not a readable image."
            case .foodNotRecognized:
                return "No food could be identified. Try a closer photo with the meal in focus."
            case .invalidEstimate:
                return "The meal estimate could not be validated. Please enter the details manually."
            case .simulatorModelUnavailable:
                return "The photo model could not start in this Simulator. Try the same photo on a physical iPhone."
            }
        }
    }
}
