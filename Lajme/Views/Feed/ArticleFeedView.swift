import SwiftUI
import SwiftData
import StoreKit

struct ArticleFeedView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("articlesReadCount") private var articlesReadCount: Int = 0
    @AppStorage("lastReviewRequestVersion") private var lastReviewRequestVersion: String = ""
    @AppStorage("appearanceMode") private var appearanceMode: Int = 0
    @AppStorage("lastFeedSeenTimestamp") private var lastFeedSeenTimestamp: Double = 0
    @AppStorage("dismissedMorningPrompt") private var dismissedMorningPrompt: Bool = false
    @State private var viewModel = ArticleFeedViewModel()
    private let morningNotifications = MorningNotificationService.shared
    @State private var selectedArticleURL: IdentifiableURL?
    @State private var shareItem: ShareableArticle?
    @State private var sourceComparisonArticle: Article?
    @State private var readIds: Set<String> = []
    @State private var showSettings = false
    @State private var sourceCount: Int?

    @Query private var readArticles: [ReadArticle]
    @Query private var bookmarks: [BookmarkedArticle]

    private var bookmarkedIds: Set<String> { Set(bookmarks.map(\.articleId)) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Compact header
                headerBar

                // Region filter pills
                regionFilterPills

                // Category tabs
                CategoryTabView(
                    categories: viewModel.categories,
                    selectedSlug: $viewModel.selectedCategory
                ) { slug in
                    Task { await viewModel.selectCategory(slug) }
                }

                // Feed content
                feedContent
            }
            .background(Color.appBackground)
            .sheet(item: $selectedArticleURL, onDismiss: maybeRequestReview) { item in
                ArticleWebView(url: item.url)
            }
            .sheet(item: $sourceComparisonArticle) { article in
                SourceComparisonSheet(article: article) { url in
                    selectedArticleURL = IdentifiableURL(url: url)
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: item.shareItems)
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView()
                }
            }
            .task {
                readIds = Set(readArticles.map(\.articleId))
                purgeOldReadArticles()
                await morningNotifications.setupProvisionalDefaultIfNeeded()
                await viewModel.loadCategories()
                if let count = try? await APIService.shared.fetchSources().sources.count, count > 0 {
                    sourceCount = count
                }
            }
            .task(id: scenePhase) {
                if scenePhase == .background {
                    if !viewModel.articles.isEmpty {
                        lastFeedSeenTimestamp = Date().timeIntervalSince1970
                    }
                    return
                }
                guard scenePhase == .active else { return }
                AnalyticsService.shared.track("appLaunch")
                await morningNotifications.refreshAuthorizationStatus()
                await viewModel.refresh()
                if lastFeedSeenTimestamp == 0 && !viewModel.articles.isEmpty {
                    lastFeedSeenTimestamp = Date().timeIntervalSince1970
                }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(120))
                    guard !Task.isCancelled else { break }
                    await viewModel.refresh()
                }
            }
            .onChange(of: readArticles) {
                readIds = Set(readArticles.map(\.articleId))
            }
            .onOpenURL { handleIncomingURL($0) }
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                if let url = activity.webpageURL { handleIncomingURL(url) }
            }
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            // Typographic wordmark + pulse dot
            HStack(spacing: 6) {
                Text("LAJME")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(Color.textPrimary)

                // Live pulse dot
                Circle()
                    .fill(Color.brandEmerald)
                    .frame(width: 7, height: 7)

                Text("\(sourceCount.map(String.init) ?? "40") burime")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer()

            // Direct Day/Night toggle
            Button {
                HapticManager.light()
                withAnimation(.easeInOut(duration: 0.2)) {
                    appearanceMode = isDarkMode ? 1 : 2
                }
            } label: {
                Image(systemName: isDarkMode ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isDarkMode ? "Kaloni në pamjen e ditës" : "Kaloni në pamjen e natës")

            // Settings gear
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
        .padding(.vertical, 8)
    }

    private var isDarkMode: Bool {
        appearanceMode == 2 || (appearanceMode == 0 && colorScheme == .dark)
    }

    // MARK: - Region Filter Pills

    private var regionFilterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CountryFilter.options, id: \.label) { option in
                    Button {
                        AnalyticsService.shared.track("countryFiltered", params: ["country": option.code ?? "ALL"])
                        Task { await viewModel.selectCountry(option.code) }
                    } label: {
                        Text(option.label)
                            .font(.system(size: 12, weight: viewModel.selectedCountry == option.code ? .bold : .medium))
                            .foregroundStyle(
                                viewModel.selectedCountry == option.code
                                    ? Color.brandEmerald
                                    : Color.textSecondary
                            )
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(viewModel.selectedCountry == option.code
                                          ? Color.brandEmerald.opacity(0.12)
                                          : Color.secondarySurface)
                            )
                            .overlay(
                                Capsule()
                                    .stroke(viewModel.selectedCountry == option.code
                                            ? Color.brandEmerald.opacity(0.3)
                                            : Color.clear, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
            .padding(.vertical, 4)
        }
    }

    // MARK: - Feed Content

    @ViewBuilder
    private var feedContent: some View {
        if viewModel.isLoading && viewModel.articles.isEmpty {
            Spacer()
            ProgressView().tint(Color.brandEmerald)
            Spacer()
        } else if let error = viewModel.error, viewModel.articles.isEmpty {
            Spacer()
            errorView(error)
            Spacer()
        } else if viewModel.articles.isEmpty && !viewModel.isLoading {
            Spacer()
            emptyView
            Spacer()
        } else {
            ScrollView {
                LazyVStack(spacing: 12) {
                    let layout = viewModel.feedLayout

                    // Progression pill: new articles since last visit
                    if newArticlesCount > 0 {
                        newArticlesBadge
                    }

                    // 1. Hero Article
                    if let hero = layout.heroArticle {
                        HeroArticleCardView(
                            article: hero,
                            isBookmarked: bookmarkedIds.contains(hero.id),
                            onTap: {
                                markAsRead(hero)
                                openArticle(hero)
                            },
                            onShare: { shareItem = ShareableArticle(article: hero) },
                            onToggleBookmark: {
                                BookmarkService.shared.toggleBookmark(for: hero, in: modelContext)
                            },
                            onSourcesTap: { sourceComparisonArticle = hero }
                        )
                        .padding(.top, 4)
                    }

                    // Optional Morning Briefing upgrade prompt (shown after >= 2 reads until full alerts enabled)
                    if morningNotifications.needsFullUpgrade && morningNotifications.authorizationStatus != .denied && !dismissedMorningPrompt && articlesReadCount >= 2 {
                        morningBriefingPrompt
                    }

                    // 2. Feed Articles with Ecosystem card insertion
                    ForEach(Array(layout.feedArticles.enumerated()), id: \.element.id) { index, article in
                        // Insert ecosystem card after index 3
                        if index == 3 {
                            EcosystemCardView()
                        }

                        Button {
                            markAsRead(article)
                            openArticle(article)
                        } label: {
                            ArticleCardView(
                                article: article,
                                isRead: readIds.contains(article.id),
                                isBookmarked: bookmarkedIds.contains(article.id),
                                onShare: { shareItem = ShareableArticle(article: article) },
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
                        .onAppear {
                            if index == layout.feedArticles.count - 1 {
                                Task { await viewModel.loadMore() }
                            }
                        }
                    }

                    // Insert ecosystem if feed has <= 3 articles
                    if layout.feedArticles.count <= 3 {
                        EcosystemCardView()
                    }

                    // Loading more / retry
                    if viewModel.isLoadingMore {
                        ProgressView()
                            .tint(Color.brandEmerald)
                            .padding(20)
                    } else if viewModel.loadMoreFailed {
                        Button {
                            Task { await viewModel.loadMore() }
                        } label: {
                            Label("Provo përsëri", systemImage: "arrow.clockwise")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.brandEmerald)
                                .padding(16)
                        }
                        .buttonStyle(.plain)
                    } else if viewModel.hasMore {
                        Button("Shfaq më shumë") {
                            Task { await viewModel.loadMore() }
                        }
                        .font(.body)
                        .foregroundStyle(Color.brandEmerald)
                        .frame(minHeight: 44)
                        .padding()
                    }
                }
                .padding(.bottom, 20)
            }
            .refreshable {
                await viewModel.refresh()
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
        }
    }

    // MARK: - Error & Empty States

    private func errorView(_ error: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 32))
                .foregroundStyle(Color.textSecondary.opacity(0.5))
                .accessibilityHidden(true)
            Text(error)
                .font(.system(size: 14))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
            Button("Provo përsëri") {
                Task { await viewModel.refresh() }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color.brandEmerald)
        }
        .padding(.horizontal, 40)
    }

    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "newspaper")
                .font(.system(size: 28))
                .foregroundStyle(Color.textSecondary.opacity(0.5))
                .accessibilityHidden(true)
            Text("Nuk ka lajme për këtë filtër")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
            Text("Provo të ndryshosh vendin ose kategorinë.")
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 40)
    }

    // MARK: - Helpers

    private var newArticlesCount: Int {
        guard lastFeedSeenTimestamp > 0 else { return 0 }
        let since = Date(timeIntervalSince1970: lastFeedSeenTimestamp)
        return FeedRankingEngine.countNewArticles(viewModel.articles, since: since)
    }

    private var newArticlesBadge: some View {
        Button {
            HapticManager.light()
            withAnimation(.easeInOut(duration: 0.25)) {
                lastFeedSeenTimestamp = Date().timeIntervalSince1970
            }
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.brandEmerald)
                    .frame(width: 6, height: 6)
                Text("\(newArticlesCount > 12 ? "12+" : "\(newArticlesCount)") lajme të reja")
                    .font(.system(size: 12, weight: .semibold))
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(Color.brandEmerald)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.brandEmerald.opacity(0.12))
            )
            .overlay(
                Capsule()
                    .stroke(Color.brandEmerald.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.top, 2)
    }

    private var morningBriefingPrompt: some View {
        HStack(spacing: 10) {
            Text("☀️")
                .font(.system(size: 18))

            VStack(alignment: .leading, spacing: 2) {
                Text("Përmbledhja e mëngjesit në 08:00")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                Text("Kryelajmet e ditës me një njoftim çdo mëngjes")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer(minLength: 4)

            Button {
                HapticManager.light()
                Task {
                    let enabled = await morningNotifications.enable(hour: 8, minute: 0)
                    if enabled {
                        AnalyticsService.shared.track("morningBriefingEnabled", params: ["hour": "8", "source": "feedPrompt"])
                    }
                    dismissedMorningPrompt = true
                }
            } label: {
                Text("Aktivizo")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.brandEmerald))
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    dismissedMorningPrompt = true
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mbyll")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.cardBorder, lineWidth: 1)
                )
        )
        .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
    }

    private func openArticle(_ article: Article) {
        guard let url = URL(string: article.articleUrl),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else { return }
        AnalyticsService.shared.track("articleOpened", params: [
            "source": article.source?.name ?? "unknown",
            "category": article.categorySlug ?? "aktuale"
        ])
        selectedArticleURL = IdentifiableURL(url: url)
    }

    private func handleIncomingURL(_ url: URL) {
        guard url.host == "fatmir86-code.github.io" else { return }
        guard url.path == "/a" || url.path == "/a/" || url.path.hasPrefix("/a/") else { return }
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if let articleURLString = components?.queryItems?.first(where: { $0.name == "u" })?.value,
           let articleURL = URL(string: articleURLString),
           let scheme = articleURL.scheme?.lowercased(),
           ["http", "https"].contains(scheme) {
            selectedArticleURL = IdentifiableURL(url: articleURL)
        }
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
        let read = ReadArticle(articleId: article.id)
        modelContext.insert(read)
        readIds.insert(article.id)
    }

    private func purgeOldReadArticles() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let predicate = #Predicate<ReadArticle> { $0.readAt < cutoff }
        try? modelContext.delete(model: ReadArticle.self, where: predicate)
    }

    private func maybeRequestReview() {
        articlesReadCount += 1
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        guard articlesReadCount >= 3, lastReviewRequestVersion != version else { return }
        lastReviewRequestVersion = version
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            requestReview()
        }
    }
}

// MARK: - Share support

struct ShareableArticle: Identifiable {
    let id = UUID()
    let article: Article

    private var smartLink: URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "fatmir86-code.github.io"
        components.path = "/a/"
        components.queryItems = [
            URLQueryItem(name: "u", value: article.articleUrl),
            URLQueryItem(name: "t", value: article.title),
            URLQueryItem(name: "s", value: article.source?.name ?? "Lajme"),
        ]
        return components.url ?? URL(string: "https://apps.apple.com/app/id6762101297")!
    }

    var shareItems: [Any] {
        let title = "\(article.title) — \(article.source?.name ?? "Lajme")"
        return [title, smartLink]
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
