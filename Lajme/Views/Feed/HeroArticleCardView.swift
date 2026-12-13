import SwiftUI

struct HeroArticleCardView: View {
    let article: Article
    let isBookmarked: Bool
    let onTap: () -> Void
    let onShare: () -> Void
    let onToggleBookmark: () -> Void
    let onSourcesTap: () -> Void

    private var httpsImageURL: URL? {
        guard let s = article.imageUrl, s.hasPrefix("https://") else { return nil }
        return URL(string: s)
    }

    private var sourceCount: Int {
        1 + (article.relatedSources?.count ?? 0)
    }

    var body: some View {
        Button(action: onTap) {
            Color.cardSurface
                .frame(height: 260)
                .frame(maxWidth: .infinity)
                .overlay {
                    // Hero image or gradient fallback (in .overlay so image aspect never expands card width)
                    if let imageUrl = httpsImageURL {
                        CachedAsyncImage(url: imageUrl)
                    } else {
                        LinearGradient(
                            colors: [
                                LajmeTheme.categoryColor(for: article.categorySlug ?? "aktuale").opacity(0.65),
                                Color.cardSurface
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                }
                .overlay {
                    // Dark scrim for headline readability
                    LinearGradient(
                        colors: [.black.opacity(0.25), .clear, Color.black.opacity(0.55), Color.black.opacity(0.9)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .overlay(alignment: .top) {
                    HStack {
                        if article.isBreaking {
                            breakingBadge
                        } else if let slug = article.categorySlug {
                            categoryBadge(slug)
                        }

                        Spacer()

                        if sourceCount > 1 {
                            Button {
                                onSourcesTap()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "newspaper.fill")
                                        .font(.system(size: 10))
                                    Text("\(sourceCount) BURIME")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(.ultraThinMaterial)
                                        .environment(\.colorScheme, .dark)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(article.title)
                            .font(.system(size: 18.5, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(4)
                            .multilineTextAlignment(.leading)
                            .lineSpacing(2)

                        HStack(spacing: 0) {
                            if let sourceName = article.source?.name {
                                Text(sourceName)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            Text(" · ")
                                .foregroundStyle(.white.opacity(0.55))
                            Text(article.publishedAt.timeAgoAlbanian)
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.7))

                            Spacer()

                            HStack(spacing: 8) {
                                Button {
                                    HapticManager.light()
                                    onToggleBookmark()
                                } label: {
                                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                                        .font(.system(size: 15))
                                        .foregroundStyle(.white.opacity(isBookmarked ? 1 : 0.8))
                                        .frame(width: 34, height: 34)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button(action: onShare) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white.opacity(0.8))
                                        .frame(width: 34, height: 34)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                }
                .clipShape(RoundedRectangle(cornerRadius: LajmeTheme.heroCornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: LajmeTheme.heroCornerRadius)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
    }

    // MARK: - Badges

    private var breakingBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(.white)
                .frame(width: 6, height: 6)
            Text("E FUNDIT")
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.breakingRed))
    }

    private func categoryBadge(_ slug: String) -> some View {
        Text(Category.displayName(for: slug).uppercased())
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(LajmeTheme.categoryColor(for: slug).opacity(0.85))
            )
    }
}
