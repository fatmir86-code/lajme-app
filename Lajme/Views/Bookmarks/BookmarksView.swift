import SwiftUI
import SwiftData

struct BookmarksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BookmarkedArticle.bookmarkedAt, order: .reverse)
    private var bookmarks: [BookmarkedArticle]

    @State private var selectedArticleURL: IdentifiableURL?
    @State private var shareItem: ShareableArticle?

    var body: some View {
        Group {
            if bookmarks.isEmpty {
                emptyState
            } else {
                bookmarksList
            }
        }
        .background(Color.appBackground)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Të ruajtura")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.textPrimary)
            }
        }
        .sheet(item: $selectedArticleURL) { item in
            ArticleWebView(url: item.url)
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: item.shareItems)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bookmark.slash")
                .font(.system(size: 36))
                .foregroundStyle(Color.textSecondary.opacity(0.4))
                .accessibilityHidden(true)
            Text("Asnjë lajm i ruajtur")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.textPrimary)
            Text("Trokit \(Image(systemName: "bookmark")) te një lajm për ta ruajtur këtu.")
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Bookmarks List

    private var bookmarksList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(bookmarks) { bookmark in
                    let article = bookmark.asArticle
                    Button {
                        openArticle(article)
                    } label: {
                        ArticleCardView(
                            article: article,
                            isBookmarked: true,
                            onShare: {
                                shareItem = ShareableArticle(article: article)
                            },
                            onToggleBookmark: {
                                withAnimation {
                                    modelContext.delete(bookmark)
                                }
                            }
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
                }
            }
            .padding(.vertical, 8)
        }
        .scrollContentBackground(.hidden)
        .background(Color.appBackground)
    }

    // MARK: - Helpers

    private func openArticle(_ article: Article) {
        guard let url = URL(string: article.articleUrl),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else { return }
        selectedArticleURL = IdentifiableURL(url: url)
    }
}
