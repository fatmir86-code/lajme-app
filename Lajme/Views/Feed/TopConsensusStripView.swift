import SwiftUI

struct TopConsensusStripView: View {
    let articles: [Article]
    let onArticleTap: (Article) -> Void
    let onSourcesTap: (Article) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 6) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.brandEmerald)
                Text("KONSENSUSI I DITËS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.textSecondary)
                    .tracking(1)
            }
            .padding(.horizontal, 20)

            // Numbered rows
            VStack(spacing: 0) {
                ForEach(Array(articles.prefix(3).enumerated()), id: \.element.id) { index, article in
                    if index > 0 {
                        Divider()
                            .padding(.leading, 52)
                    }

                    Button {
                        onArticleTap(article)
                    } label: {
                        consensusRow(index: index + 1, article: article)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                    .fill(Color.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                            .stroke(Color.cardBorder, lineWidth: 1)
                    )
            )
            .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
        }
    }

    @ViewBuilder
    private func consensusRow(index: Int, article: Article) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // Number badge
            Text(String(format: "%02d", index))
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.brandEmerald.opacity(0.4))
                .frame(width: 32, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                // Headline
                Text(article.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(1)

                // Region badges + source count
                HStack(spacing: 6) {
                    let regions = FeedRankingEngine.regionsCovered(for: article)
                    if !regions.isEmpty {
                        Text(regions.joined(separator: " · "))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.textSecondary)
                    }

                    let sourceCount = 1 + (article.relatedSources?.count ?? 0)
                    if sourceCount > 1 {
                        Button {
                            onSourcesTap(article)
                        } label: {
                            Text("\(sourceCount) burime")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.brandEmerald)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule().fill(Color.brandEmerald.opacity(0.12))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
