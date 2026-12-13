import Foundation

@MainActor
@Observable
final class ArticleFeedViewModel {
    private(set) var loadedArticles: [Article] = []

    /// Computed feed layout using the ranking engine.
    var feedLayout: FeedLayoutResult {
        FeedRankingEngine.process(loadedArticles, isTopFeed: !loadedArticles.isEmpty)
    }

    /// Flat article list for compatibility (hero + consensus + feed).
    var articles: [Article] {
        let layout = feedLayout
        return [layout.heroArticle].compactMap { $0 } + layout.consensusTopThree + layout.feedArticles
    }

    var categories: [Category] = Category.defaults
    var selectedCategory: String = "aktuale"
    var selectedCountry: String? {
        didSet {
            if selectedCountry != oldValue {
                UserDefaults.standard.set(selectedCountry ?? "", forKey: "lajme.selectedCountry")
            }
        }
    }
    var isLoading = false
    var isLoadingMore = false
    var error: String?
    var hasMore = true
    var loadMoreFailed = false

    private var currentPage = 1
    private let api = APIService.shared

    init() {
        let savedCountry = UserDefaults.standard.string(forKey: "lajme.selectedCountry") ?? ""
        self.selectedCountry = savedCountry.isEmpty ? nil : savedCountry
    }

    // MARK: - Data loading

    func loadArticles() async {
        isLoading = true
        error = nil
        loadMoreFailed = false
        currentPage = 1

        let category = selectedCategory
        let country = selectedCountry
        defer { isLoading = false }
        do {
            let response = try await api.fetchArticles(
                category: category,
                country: country,
                page: 1
            )
            guard selectedCategory == category, selectedCountry == country else { return }
            loadedArticles = response.articles
            hasMore = response.hasMore ?? false
        } catch is CancellationError {
            // Ignore
        } catch {
            self.error = error.localizedDescription
        }
    }

    func loadMore() async {
        guard !isLoadingMore, !isLoading, hasMore else { return }
        isLoadingMore = true
        loadMoreFailed = false

        let nextPage = currentPage + 1
        let category = selectedCategory
        let country = selectedCountry

        do {
            let response = try await api.fetchArticles(
                category: category,
                country: country,
                page: nextPage
            )
            guard selectedCategory == category, selectedCountry == country else {
                isLoadingMore = false
                return
            }
            let existingIds = Set(loadedArticles.map(\.id))
            let newArticles = response.articles.filter { !existingIds.contains($0.id) }
            loadedArticles.append(contentsOf: newArticles)
            currentPage = nextPage
            hasMore = response.hasMore ?? false
        } catch is CancellationError {
            // Ignore
        } catch {
            loadMoreFailed = true
        }

        isLoadingMore = false
    }

    func selectCategory(_ slug: String) async {
        guard slug != selectedCategory else { return }
        selectedCategory = slug
        await loadArticles()
    }

    func selectCountry(_ code: String?) async {
        guard code != selectedCountry else { return }
        selectedCountry = code
        await loadArticles()
    }

    func loadCategories() async {
        do {
            let response = try await api.fetchCategories()
            if !response.categories.isEmpty {
                categories = response.categories
            }
        } catch {
            // Keep defaults
        }
    }

    func refresh() async {
        await loadArticles()
    }
}
