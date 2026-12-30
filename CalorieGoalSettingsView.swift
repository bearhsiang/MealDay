import SwiftUI

struct CalorieGoalSettingsView: View {
    @EnvironmentObject private var store: MealStore
    @Environment(\.dismiss) private var dismiss

    @State private var mode: CalorieGoalMode
    @State private var manualTargetText: String
    @State private var ageText: String
    @State private var heightText: String
    @State private var weightText: String
    @State private var formulaSex: FormulaSex?
    @State private var activityLevel: ActivityLevel?

    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)
    private let paper = Color(red: 0.96, green: 0.96, blue: 0.92)
    private let sage = Color(red: 0.84, green: 0.89, blue: 0.75)

    init(settings: CalorieGoalSettings) {
        _mode = State(initialValue: settings.mode)
        _manualTargetText = State(
            initialValue: settings.manualTargetKilocalories.map(String.init)
                ?? settings.dailyTargetKilocalories.map(String.init)
                ?? ""
        )
        _ageText = State(initialValue: settings.profile.ageYears.map(String.init) ?? "")
        _heightText = State(initialValue: settings.profile.heightCentimeters.map { Self.numberString($0) } ?? "")
        _weightText = State(initialValue: settings.profile.weightKilograms.map { Self.numberString($0) } ?? "")
        _formulaSex = State(initialValue: settings.profile.formulaSex)
        _activityLevel = State(initialValue: settings.profile.activityLevel)
    }

    private var profile: EnergyProfile {
        EnergyProfile(
            ageYears: Int(ageText),
            formulaSex: formulaSex,
            heightCentimeters: Double(heightText),
            weightKilograms: Double(weightText),
            activityLevel: activityLevel
        )
    }

    private var estimatedCalories: Int? {
        profile.estimatedMaintenanceCalories
    }

    private var manualTarget: Int? {
        guard let value = Int(manualTargetText), (1...20_000).contains(value) else { return nil }
        return value
    }

    private var canSave: Bool {
        switch mode {
        case .manual: manualTarget != nil
        case .estimatedMaintenance: estimatedCalories != nil
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Set your daily target")
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(ink)
                        Text("Choose a number or estimate maintenance calories from your profile.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)

                    Picker("Goal method", selection: $mode) {
                        ForEach(CalorieGoalMode.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(5)
                    .background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    if mode == .manual {
                        manualGoalCard
                    } else {
                        profileCard
                        estimateCard
                    }

                    Label(
                        "Personal details stay on this device. Calorie estimates are approximate and intended for adults 19 and older.",
                        systemImage: "lock.shield"
                    )
                    .font(.caption)
                    .foregroundStyle(ink.opacity(0.66))
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(paper.ignoresSafeArea())
            .navigationTitle("Daily calorie goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .tint(ink)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
    }

    private var manualGoalCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            Label("Daily target", systemImage: "target")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(ink)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                TextField("2000", text: $manualTargetText)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.leading)
                    .accessibilityLabel("Daily calorie target")
                Text("kcal / day")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Text("Enter the daily calorie goal you want to track.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(19)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("PERSONAL PROFILE")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(ink.opacity(0.58))
                .padding(.bottom, 8)

            HStack(spacing: 12) {
                detailIcon("calendar")
                Text("Age")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                Spacer()
                TextField("Years", text: $ageText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 74)
                    .accessibilityLabel("Age in years")
            }
            .padding(.vertical, 12)

            Divider().overlay(ink.opacity(0.06))

            HStack(spacing: 12) {
                detailIcon("person.crop.circle")
                Text("Equation category")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                Spacer(minLength: 6)
                Picker("Equation category", selection: $formulaSex) {
                    Text("Choose").tag(FormulaSex?.none)
                    ForEach(FormulaSex.allCases) { option in
                        Text(option.title).tag(Optional(option))
                    }
                }
                .pickerStyle(.menu)
                .tint(ink)
            }
            .padding(.vertical, 8)

            Divider().overlay(ink.opacity(0.06))

            HStack(spacing: 12) {
                detailIcon("ruler")
                Text("Height")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                Spacer()
                TextField("cm", text: $heightText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 74)
                    .accessibilityLabel("Height in centimeters")
            }
            .padding(.vertical, 12)

            Divider().overlay(ink.opacity(0.06))

            HStack(spacing: 12) {
                detailIcon("scalemass")
                Text("Weight")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                Spacer()
                TextField("kg", text: $weightText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 74)
                    .accessibilityLabel("Weight in kilograms")
            }
            .padding(.vertical, 12)

            Divider().overlay(ink.opacity(0.06))

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    detailIcon("figure.walk")
                    Text("Activity")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(ink)
                    Spacer()
                    Menu {
                        ForEach(ActivityLevel.allCases) { option in
                            Button {
                                activityLevel = option
                            } label: {
                                if activityLevel == option {
                                    Label(option.title, systemImage: "checkmark")
                                } else {
                                    Text(option.title)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(activityLevel?.title ?? "Choose")
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(ink)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(sage.opacity(0.5), in: Capsule())
                    }
                    .accessibilityLabel("Activity level")
                }

                if let activityLevel {
                    Text(activityLevel.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 46)
                }
            }
            .padding(.vertical, 12)
        }
        .padding(18)
        .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var estimateCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("ESTIMATED MAINTENANCE", systemImage: "sparkles")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(ink.opacity(0.64))

            if let estimatedCalories {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(estimatedCalories.formatted())
                        .font(.system(size: 35, weight: .bold, design: .rounded))
                    Text("kcal / day")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(ink.opacity(0.68))
                }
                .foregroundStyle(ink)
                Text("Estimated intake to maintain your current weight.")
                    .font(.caption)
                    .foregroundStyle(ink.opacity(0.7))
            } else if let age = Int(ageText), age < 19 {
                Text("Automatic estimates are available for adults 19+. Set a manual goal instead.")
                    .font(.subheadline)
                    .foregroundStyle(ink.opacity(0.75))
            } else {
                Text("Complete each profile field to see your estimate.")
                    .font(.subheadline)
                    .foregroundStyle(ink.opacity(0.75))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(19)
        .background(sage, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func detailIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(ink.opacity(0.8))
            .frame(width: 34, height: 34)
            .background(sage.opacity(0.42), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }

    private func save() {
        let settings = CalorieGoalSettings(
            mode: mode,
            manualTargetKilocalories: manualTarget ?? store.calorieGoalSettings.manualTargetKilocalories,
            profile: profile
        )
        store.updateCalorieGoalSettings(settings)
        dismiss()
    }

    private static func numberString(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(value)
    }
}
