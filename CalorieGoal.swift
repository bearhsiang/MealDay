import Foundation

enum CalorieGoalMode: String, Codable, CaseIterable, Identifiable {
    case manual
    case estimatedMaintenance

    var id: String { rawValue }

    var title: String {
        switch self {
        case .manual: "Set manually"
        case .estimatedMaintenance: "Estimate from profile"
        }
    }
}

enum FormulaSex: String, Codable, CaseIterable, Identifiable {
    case female
    case male

    var id: String { rawValue }

    var title: String {
        switch self {
        case .female: "Female equation"
        case .male: "Male equation"
        }
    }
}

enum ActivityLevel: String, Codable, CaseIterable, Identifiable {
    case inactive
    case lowActive
    case active
    case veryActive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inactive: "Inactive"
        case .lowActive: "Low active"
        case .active: "Active"
        case .veryActive: "Very active"
        }
    }

    var description: String {
        switch self {
        case .inactive: "Mostly seated, with little planned activity"
        case .lowActive: "Light activity during the week"
        case .active: "Regular moderate activity"
        case .veryActive: "Frequent hard exercise or a physical job"
        }
    }
}

struct EnergyProfile: Codable, Equatable {
    var ageYears: Int?
    var formulaSex: FormulaSex?
    var heightCentimeters: Double?
    var weightKilograms: Double?
    var activityLevel: ActivityLevel?

    var estimatedMaintenanceCalories: Int? {
        guard let ageYears,
              (19...100).contains(ageYears),
              let formulaSex,
              let heightCentimeters,
              (100...250).contains(heightCentimeters),
              let weightKilograms,
              (25...300).contains(weightKilograms),
              let activityLevel else {
            return nil
        }

        let estimate: Double
        switch (formulaSex, activityLevel) {
        case (.male, .inactive):
            estimate = 753.07 - (10.83 * Double(ageYears)) + (6.50 * heightCentimeters) + (14.10 * weightKilograms)
        case (.male, .lowActive):
            estimate = 581.47 - (10.83 * Double(ageYears)) + (8.30 * heightCentimeters) + (14.94 * weightKilograms)
        case (.male, .active):
            estimate = 1_004.82 - (10.83 * Double(ageYears)) + (6.52 * heightCentimeters) + (15.91 * weightKilograms)
        case (.male, .veryActive):
            estimate = -517.88 - (10.83 * Double(ageYears)) + (15.61 * heightCentimeters) + (19.11 * weightKilograms)
        case (.female, .inactive):
            estimate = 584.90 - (7.01 * Double(ageYears)) + (5.72 * heightCentimeters) + (11.71 * weightKilograms)
        case (.female, .lowActive):
            estimate = 575.77 - (7.01 * Double(ageYears)) + (6.60 * heightCentimeters) + (12.14 * weightKilograms)
        case (.female, .active):
            estimate = 710.25 - (7.01 * Double(ageYears)) + (6.54 * heightCentimeters) + (12.34 * weightKilograms)
        case (.female, .veryActive):
            estimate = 511.83 - (7.01 * Double(ageYears)) + (9.07 * heightCentimeters) + (12.56 * weightKilograms)
        }

        guard estimate.isFinite, estimate > 0 else { return nil }
        return Int(estimate.rounded())
    }
}

struct CalorieGoalSettings: Codable, Equatable {
    var mode: CalorieGoalMode = .manual
    var manualTargetKilocalories: Int?
    var profile = EnergyProfile(
        ageYears: nil,
        formulaSex: nil,
        heightCentimeters: nil,
        weightKilograms: nil,
        activityLevel: nil
    )

    var dailyTargetKilocalories: Int? {
        switch mode {
        case .manual:
            manualTargetKilocalories
        case .estimatedMaintenance:
            profile.estimatedMaintenanceCalories
        }
    }
}
