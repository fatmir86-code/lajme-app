import SwiftUI
import SwiftData

struct SearchTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var searchVM = SearchViewModel()
    @State private var selectedArticleURL: IdentifiableURL?
    @State private var shareItem: ShareableArticle?
    @State private var readIds: Set<String> = []

    @Query private var readArticles: [ReadArticle]
    @Query private var bookmarks: [BookmarkedArticle]

    private var bookmarkedIds: Set<String> { Set(bookmarks.map(\.articleId)) }

    private let topicPills = [
        "Kosovë", "Shqipëri", "BE", "Ekonomi",
        "Sport", "Prishtinë", "Tiranë", "Teknologji"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                searchBar
                    .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                // Content
                if searchVM.query.isEmpty && !searchVM.hasSearched {
                    emptySearchState
                } else if searchVM.isSearching {
                    Spacer()
                    ProgressView().tint(Color.brandEmerald)
                    Spacer()
                } else if searchVM.hasSearched && searchVM.results.isEmpty {
                    Spacer()
                    noResultsView
                    Spacer()
                } else {
                    searchResults
                }
            }
            .background(Color.appBackground)
            .sheet(item: $selectedArticleURL) { item in
                ArticleWebView(url: item.url)
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: item.shareItems)
            }
            .task {
                readIds = Set(readArticles.map(\.articleId))
            }
            .onChange(of: readArticles) {
                readIds = Set(readArticles.map(\.articleId))
            }
            .onChange(of: searchVM.query) { searchVM.search() }
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundStyle(Color.textSecondary)

            TextField("Kërko lajme...", text: $searchVM.query)
                .font(.system(size: 15))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit { searchVM.search() }

            if !searchVM.query.isEmpty {
                Button {
                    searchVM.clear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.secondarySurface)
        )
    }

    // MARK: - Empty State with Topic Pills

    private var emptySearchState: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 32))
                        .foregroundStyle(Color.textSecondary.opacity(0.4))
                    Text("Shkruaj për të kërkuar lajme")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(.top, 40)

                // Topic pills
                VStack(alignment: .leading, spacing: 8) {
                    Text("TEMA TË SUGJERUARA")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.textSecondary)
                        .tracking(1)

                    FlowLayout(spacing: 8) {
                        ForEach(topicPills, id: \.self) { topic in
                            Button {
                                searchVM.query = topic
                                searchVM.search()
                            } label: {
                                Text(topic)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.textPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule().fill(Color.secondarySurface)
                                    )
                                    .overlay(
                                        Capsule().stroke(Color.cardBorder, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
            }
        }
    }

    // MARK: - No Results

    private var noResultsView: some View {
        VStack(spacing: 8) {
            Text("Asnjë rezultat")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
            Text("Nuk u gjetën lajme për \"\(searchVM.query)\"")
                .font(.system(size: 14))
                .foregroundStyle(Color.textSecondary)
        }
    }

    // MARK: - Search Results

    private var searchResults: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(searchVM.results) { article in
                    Button {
                        markAsRead(article)
                        openArticle(article)
                    } label: {
                        ArticleCardView(
                            article: article,
                            isRead: readIds.contains(article.id),
                            isBookmarked: bookmarkedIds.contains(article.id),
                            onShare: {
                                shareItem = ShareableArticle(article: article)
                            },
                            onToggleBookmark: {
                                BookmarkService.shared.toggleBookmark(for: article, in: modelContext)
                            },
                            onOpenRelated: { related in
                                openRelated(related, parentArticle: article)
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

    private func openRelated(_ related: RelatedSource, parentArticle: Article) {
        guard let url = URL(string: related.url),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else { return }
        markAsRead(parentArticle)
        selectedArticleURL = IdentifiableURL(url: url)
    }

    private func markAsRead(_ article: Article) {
        guard !readIds.contains(article.id) else { return }
        modelContext.insert(ReadArticle(articleId: article.id))
        readIds.insert(article.id)
    }
}
