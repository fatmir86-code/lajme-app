import SwiftUI

struct SourceComparisonSheet: View {
    let article: Article
    let onOpenURL: (URL) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Headline
                    Text(article.title)
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(Color.textPrimary)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    // Primary source
                    if let source = article.source {
                        sourceRow(
                            name: source.name,
                            url: article.articleUrl,
                            country: source.country,
                            isPrimary: true
                        )
                    }

                    // Related sources
                    if let related = article.relatedSources, !related.isEmpty {
                        ForEach(related) { rel in
                            sourceRow(
                                name: rel.name,
                                url: rel.url,
                                country: nil,
                                isPrimary: false
                            )
                        }
                    }
                }
                .padding(.bottom, 20)
            }
            .background(Color.appBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("\(1 + (article.relatedSources?.count ?? 0)) burime")
                        .font(.system(size: 16, weight: .semibold))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private func sourceRow(name: String, url: String, country: String?, isPrimary: Bool) -> some View {
        Button {
            if let u = URL(string: url) {
                onOpenURL(u)
                dismiss()
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(name)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.textPrimary)
                        if isPrimary {
                            Text("KRYESOR")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.brandEmerald))
                        }
                    }
                    if let country, !country.isEmpty {
                        Text(regionLabel(country))
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSecondary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.cardSurface)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func regionLabel(_ code: String) -> String {
        switch code.uppercased() {
        case "XK": return "Kosovë"
        case "AL": return "Shqipëri"
        case "MK": return "Maqedoni"
        case "CH": return "Diasporë"
        default: return code
        }
    }
}
