import SwiftUI

struct SelectionPill: View {
    let title: String

    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)
    private let sage = Color(red: 0.84, green: 0.89, blue: 0.75)

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .lineLimit(1)
            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .bold))
        }
        .font(.system(size: 14, weight: .semibold, design: .rounded))
        .foregroundStyle(ink)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(sage.opacity(0.5), in: Capsule())
        .contentShape(Capsule())
    }
}

struct SelectionTabs<Option: CaseIterable & Identifiable & Hashable>: View where Option.AllCases: RandomAccessCollection {
    @Binding var selection: Option
    let title: (Option) -> String

    private let ink = Color(red: 0.13, green: 0.20, blue: 0.17)
    private let sage = Color(red: 0.84, green: 0.89, blue: 0.75)

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(Option.allCases), id: \.id) { option in
                let isSelected = selection == option
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .padding(.horizontal, 8)
                        .background {
                            if isSelected {
                                Capsule().fill(sage)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(.white.opacity(0.82), in: Capsule())
    }
}
