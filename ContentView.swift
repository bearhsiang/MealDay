import SwiftUI
import UIKit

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
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    calorieCard
                    Text("Today’s meals")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(ink)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)

                ScrollView {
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
                }
                .scrollIndicators(.hidden)
                .accessibilityIdentifier("meal-list")
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Spacer()
                    Button { showingAdd = true } label: {
                        Label("Add a meal", systemImage: "plus")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(ink, in: Capsule())
                            .shadow(color: ink.opacity(0.22), radius: 14, x: 0, y: 6)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(.top, 10)
                .padding(.bottom, 8)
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
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(ink.opacity(0.72))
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
                Label("Today’s intake", systemImage: "sparkle")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(ink.opacity(0.75))
            }
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(store.todaysCalories.formatted())
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                    .accessibilityIdentifier("daily-calorie-total")
                Text("kcal")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(ink.opacity(0.7))
            }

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
                .font(.subheadline)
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

    @State private var horizontalOffset: CGFloat = 0
    @State private var dragStartOffset: CGFloat?

    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)
    private let actionsWidth: CGFloat = 112
    private let firstActionOffset: CGFloat = 64

    private var editRevealed: Bool {
        horizontalOffset <= -28
    }

    private var deleteRevealed: Bool {
        horizontalOffset <= -104
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            mealCard
                .offset(x: horizontalOffset)
                .overlay {
                    HorizontalPanGesture(
                        onChanged: { translation in
                            if dragStartOffset == nil {
                                dragStartOffset = horizontalOffset
                            }
                            horizontalOffset = min(0, max(-actionsWidth, (dragStartOffset ?? 0) + translation))
                        },
                        onEnded: {
                            defer { dragStartOffset = nil }
                            let restingOffset: CGFloat
                            if horizontalOffset <= -(firstActionOffset + actionsWidth) / 2 {
                                restingOffset = -actionsWidth
                            } else if horizontalOffset <= -firstActionOffset / 2 {
                                restingOffset = -firstActionOffset
                            } else {
                                restingOffset = 0
                            }
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                horizontalOffset = restingOffset
                            }
                        }
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
                .accessibilityIdentifier("meal-card-\(meal.id.uuidString)")
                .accessibilityAction(named: Text("Edit meal"), onEdit)
                .accessibilityAction(named: Text("Delete meal"), onDelete)

            HStack(spacing: 8) {
                actionButton(
                    title: "Delete",
                    symbol: "trash",
                    foreground: Color(red: 0.68, green: 0.24, blue: 0.20),
                    background: Color(red: 0.97, green: 0.88, blue: 0.84),
                    isRevealed: deleteRevealed,
                    action: onDelete
                )
                actionButton(
                    title: "Edit",
                    symbol: "pencil",
                    foreground: Color(red: 0.18, green: 0.43, blue: 0.34),
                    background: Color(red: 0.87, green: 0.92, blue: 0.83),
                    isRevealed: editRevealed,
                    action: onEdit
                )
            }
            .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity)
    }

    private var mealCard: some View {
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
                    .font(.subheadline)
                    .foregroundStyle(ink.opacity(0.72))
            }
            Spacer(minLength: 4)
            Text("\(meal.calories.formatted()) kcal")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(ink)
        }
        .padding(12)
        .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 21, style: .continuous))
    }

    private func actionButton(
        title: String,
        symbol: String,
        foreground: Color,
        background: Color,
        isRevealed: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            closeActions()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(foreground)
                .frame(width: 44, height: 44)
                .background(background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .opacity(isRevealed ? 1 : 0)
                .scaleEffect(isRevealed ? 1 : 0.72)
                .offset(x: isRevealed ? 0 : 8)
                .animation(.spring(response: 0.3, dampingFraction: 0.68), value: isRevealed)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) \(meal.name)")
        .accessibilityIdentifier("meal-action-\(title.lowercased())-\(meal.id.uuidString)")
        .accessibilityHidden(!isRevealed)
        .allowsHitTesting(isRevealed)
    }

    private func closeActions() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            horizontalOffset = 0
        }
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

private struct HorizontalPanGesture: UIViewRepresentable {
    let onChanged: (CGFloat) -> Void
    let onEnded: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onChanged: onChanged, onEnded: onEnded)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isAccessibilityElement = false

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.delegate = context.coordinator
        pan.cancelsTouchesInView = false
        pan.delaysTouchesBegan = false
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onChanged = onChanged
        context.coordinator.onEnded = onEnded
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onChanged: (CGFloat) -> Void
        var onEnded: () -> Void

        init(onChanged: @escaping (CGFloat) -> Void, onEnded: @escaping () -> Void) {
            self.onChanged = onChanged
            self.onEnded = onEnded
        }

        @objc func handlePan(_ recognizer: UIPanGestureRecognizer) {
            switch recognizer.state {
            case .changed:
                onChanged(recognizer.translation(in: recognizer.view).x)
            case .ended:
                onEnded()
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
