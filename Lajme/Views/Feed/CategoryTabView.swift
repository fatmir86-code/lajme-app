import SwiftUI

struct CategoryTabView: View {
    let categories: [Category]
    @Binding var selectedSlug: String
    let onSelect: (String) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories) { category in
                        Button {
                            onSelect(category.slug)
                        } label: {
                            Text(category.name)
                                .font(.system(size: 13, weight: selectedSlug == category.slug ? .bold : .medium))
                                .foregroundStyle(
                                    selectedSlug == category.slug
                                        ? Color.appBackground
                                        : Color.textSecondary
                                )
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(selectedSlug == category.slug
                                              ? Color.textPrimary
                                              : Color.secondarySurface)
                                )
                                .animation(.easeInOut(duration: 0.2), value: selectedSlug)
                        }
                        .id(category.slug)
                        .accessibilityValue(selectedSlug == category.slug ? "I zgjedhur" : "")
                        .accessibilityHint("Trokit për të filtruar lajmet")
                    }
                }
                .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
                .padding(.vertical, 4)
            }
            .onChange(of: selectedSlug) { _, newValue in
                withAnimation {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }
}
