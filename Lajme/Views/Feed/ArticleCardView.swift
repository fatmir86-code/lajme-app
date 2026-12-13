import SwiftUI

struct ArticleCardView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let article: Article
    var isRead: Bool = false
    var isBookmarked: Bool = false
    let onShare: () -> Void
    var onToggleBookmark: (() -> Void)? = nil
    var onOpenRelated: ((RelatedSource) -> Void)? = nil

    @State private var showRelatedDrawer = false

    private var httpsImageURL: URL? {
        guard let s = article.imageUrl, s.hasPrefix("https://") else { return nil }
        return URL(string: s)
    }

    private var sourceCount: Int {
        1 + (article.relatedSources?.count ?? 0)
    }

    private var regions: [String] {
        FeedRankingEngine.regionsCovered(for: article)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            let mainLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 14))

            mainLayout {
                // Left column: single clean meta row + headline + bottom actions
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        if article.isBreaking {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.breakingRed)
                                    .frame(width: 5, height: 5)
                                Text("E FUNDIT")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(Color.breakingRed)
                            }
                            .fixedSize()
                            Text("·")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.textSecondary)
                        } else if let slug = article.categorySlug, slug != "aktuale" {
                            Text(Category.displayName(for: slug).uppercased())
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(LajmeTheme.categoryColor(for: slug))
                                .fixedSize()
                            Text("·")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.textSecondary)
                        }

                        if let sourceName = article.source?.name, !sourceName.isEmpty {
                            Text(sourceName.uppercased())
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }

                        Text("·")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSecondary)

                        Text(article.publishedAt.timeAgoCompact)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSecondary)
                            .fixedSize()
                    }
                    .lineLimit(1)

                    Text(article.title)
                        .font(.system(size: 15.5, weight: isRead ? .regular : .bold))
                        .foregroundStyle(Color.textPrimary)
                        .opacity(isRead ? 0.62 : 1.0)
                        .lineLimit(nil)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer(minLength: 4)

                    // Bottom-left action row: N burime + subtle region codes + Bookmark + Share
                    HStack(spacing: 6) {
                        if let related = article.relatedSources, !related.isEmpty {
                            Button {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showRelatedDrawer.toggle()
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text("\(sourceCount) burime")
                                        .font(.system(size: 12, weight: .semibold))
                                        .lineLimit(1)
                                    Image(systemName: showRelatedDrawer ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 9, weight: .bold))
                                }
                                .fixedSize()
                                .foregroundStyle(Color.brandEmerald)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule().fill(Color.brandEmerald.opacity(0.1))
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        if !regions.isEmpty {
                            Text(regions.joined(separator: " · "))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color.textSecondary.opacity(0.85))
                                .lineLimit(1)
                                .fixedSize()
                        }

                        Spacer(minLength: 4)

                        if let onToggleBookmark {
                            Button {
                                HapticManager.light()
                                onToggleBookmark()
                            } label: {
                                Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                                    .font(.system(size: 14))
                                    .foregroundStyle(isBookmarked ? Color.brandEmerald : Color.textSecondary)
                                    .frame(width: 30, height: 30)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(isBookmarked ? "Hiq nga të ruajturat" : "Ruaj lajmin")
                        }

                        Button(action: onShare) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.textSecondary)
                                .frame(width: 30, height: 30)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Ndaj lajmin")
                    }
                }
                .frame(
                    maxWidth: .infinity,
                    minHeight: (httpsImageURL != nil && !dynamicTypeSize.isAccessibilitySize) ? 112 : nil,
                    alignment: .topLeading
                )

                // Right column: larger 112x112 thumbnail aligned from card top to bottom actions
                if let imageUrl = httpsImageURL {
                    Color.secondarySurface
                        .frame(
                            width: dynamicTypeSize.isAccessibilitySize ? nil : 112,
                            height: dynamicTypeSize.isAccessibilitySize ? 180 : 112
                        )
                        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 112)
                        .overlay {
                            CachedAsyncImage(url: imageUrl)
                        }
                        .opacity(isRead ? 0.72 : 1.0)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
                }
            }

            // Full-width inline related sources drawer
            if let related = article.relatedSources, !related.isEmpty, showRelatedDrawer {
                VStack(spacing: 0) {
                    ForEach(related) { source in
                        Button {
                            onOpenRelated?(source)
                        } label: {
                            HStack(spacing: 8) {
                                Text(source.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.textSecondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Hap artikullin nga \(source.name)")

                        if source.id != related.last?.id {
                            Divider().padding(.leading, 12)
                        }
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.secondarySurface)
                )
                .padding(.top, 10)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                .fill(Color.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                        .stroke(Color.cardBorder, lineWidth: 1)
                )
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityHint("Trokit për të lexuar lajmin")
    }

    // MARK: - Badges

    private func categoryPill(_ slug: String) -> some View {
        Text(Category.displayName(for: slug))
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(LajmeTheme.categoryColor(for: slug))
            )
    }

    private var breakingPill: some View {
        HStack(spacing: 3) {
            Circle()
                .fill(.white)
                .frame(width: 5, height: 5)
            Text("E FUNDIT")
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill(Color.breakingRed))
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth.isFinite ? maxWidth : nil, height: nil))
            if x > 0 && x + size.width > maxWidth {
                totalWidth = max(totalWidth, x - spacing)
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        totalWidth = max(totalWidth, x - spacing)
        return CGSize(width: totalWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x: CGFloat = bounds.minX
        var y: CGFloat = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth.isFinite ? maxWidth : nil, height: nil))
            if x > bounds.minX && x + size.width > bounds.minX + maxWidth {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Shared utilities

enum HapticManager {
    private static let lightGenerator: UIImpactFeedbackGenerator = {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.prepare()
        return g
    }()

    static func light() {
        lightGenerator.impactOccurred()
    }
}
