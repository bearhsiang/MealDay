import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: MealStore
    @State private var showingAdd = false
    @State private var showingCalorieGoalSettings = false
    @State private var editingMeal: Meal?
    @State private var mealToDelete: Meal?

    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)
    private let paper = Color(red: 0.96, green: 0.96, blue: 0.92)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    calorieCard
                    HStack(alignment: .firstTextBaseline) {
                        Text("Today’s meals")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundStyle(ink)
                        Spacer()
                        Text("\(store.todaysMeals.count) logged")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if store.todaysMeals.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(store.todaysMeals) { meal in
                                MealRow(
                                    meal: meal,
                                    photoURL: store.photoURL(for: meal),
                                    onEdit: { editingMeal = meal },
                                    onDelete: { mealToDelete = meal }
                                )
                            }
                        }
                    }
                    Text("Calorie values are estimates. Edit them to match your portion or recipe.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
                .padding(20)
            }
            .background(paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                Button { showingAdd = true } label: {
                    Label("Add a meal", systemImage: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundStyle(.white)
                        .background(ink, in: Capsule())
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
            .sheet(isPresented: $showingAdd) {
                AddMealView().environmentObject(store)
            }
            .sheet(isPresented: $showingCalorieGoalSettings) {
                CalorieGoalSettingsView(settings: store.calorieGoalSettings)
                    .environmentObject(store)
            }
            .sheet(item: $editingMeal) { meal in
                AddMealView(meal: meal).environmentObject(store)
            }
            .alert("Delete this meal?", isPresented: deleteAlertPresented) {
                Button("Delete", role: .destructive) {
                    if let mealToDelete {
                        store.delete(mealToDelete)
                    }
                    mealToDelete = nil
                }
                Button("Cancel", role: .cancel) {
                    mealToDelete = nil
                }
            } message: {
                Text("This meal and its saved photo will be removed.")
            }
        }
    }

    private var deleteAlertPresented: Binding<Bool> {
        Binding(
            get: { mealToDelete != nil },
            set: { if !$0 { mealToDelete = nil } }
        )
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).localizedUppercase)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                Text("Your food day")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
            }
            Spacer()
            Button { showingCalorieGoalSettings = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ink)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.8), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Calorie goal settings")
        }
        .padding(.top, 12)
    }

    private var calorieCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("TODAY’S INTAKE", systemImage: "sparkle")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(ink.opacity(0.68))
                Spacer()
                Text("CALORIES")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(ink.opacity(0.48))
            }
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(store.todaysCalories.formatted())
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                Text("kcal")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(ink.opacity(0.7))
            }
            Text(store.todaysMeals.isEmpty ? "Start with your first meal" : "From the meals you’ve logged today")
                .font(.subheadline)
                .foregroundStyle(ink.opacity(0.7))

            if let target = store.calorieGoalSettings.dailyTargetKilocalories, target > 0 {
                ProgressView(value: min(Double(store.todaysCalories) / Double(target), 1))
                    .tint(ink)
                    .scaleEffect(x: 1, y: 1.4, anchor: .center)
                    .padding(.top, 3)
                HStack {
                    Text("Daily goal · \(target.formatted()) kcal")
                    Spacer()
                    let remaining = target - store.todaysCalories
                    Text(remaining >= 0 ? "\(remaining.formatted()) left" : "\((-remaining).formatted()) over")
                        .fontWeight(.semibold)
                }
                .font(.caption)
                .foregroundStyle(ink.opacity(0.74))
            } else {
                Button { showingCalorieGoalSettings = true } label: {
                    Label("Set a daily goal", systemImage: "target")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(ink)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(.white.opacity(0.65), in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.84, green: 0.89, blue: 0.75), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 36))
                .foregroundStyle(ink.opacity(0.48))
                .accessibilityHidden(true)
            Text("Nothing logged yet")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(ink)
            Text("Log a meal by hand. Add a photo if you like.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct MealRow: View {
    let meal: Meal
    let photoURL: URL?
    let onEdit: () -> Void
    let onDelete: () -> Void

    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)

    var body: some View {
        HStack(spacing: 13) {
            Group {
                if let photoURL, let image = UIImage(contentsOfFile: photoURL.path) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Color(red: 0.18, green: 0.43, blue: 0.34))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(red: 0.89, green: 0.92, blue: 0.85))
                }
            }
            .frame(width: 54, height: 54)
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(meal.name)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                Text("\(meal.category) · \(meal.date.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text(meal.calories.formatted())
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text("kcal")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Menu {
                Button("Edit meal", systemImage: "pencil", action: onEdit)
                Button("Delete meal", systemImage: "trash", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ink.opacity(0.7))
                    .frame(width: 32, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Meal options for \(meal.name)")
        }
        .padding(12)
        .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 21, style: .continuous))
    }

    private var icon: String {
        switch meal.category {
        case "Breakfast": "sunrise.fill"
        case "Lunch": "sun.max.fill"
        case "Dinner": "moon.stars.fill"
        default: "cup.and.saucer.fill"
        }
    }
}
