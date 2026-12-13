import Foundation

@main
struct FeedRankingTests {
    static func main() throws {
        testNormalizedURLKey()
        testNormalizedTitleTokens()
        testDeduplicateByRelatedSources()
        testProcessPromotesMultiSource()
        testDiversifySourcesBreaksStreak()
        testDiversifySpreadsSamePersonPressConference()
        testRegionsCovered()
        testProcessSmallFeed()
        testCountNewArticlesSince()
        print("PASS: All FeedRankingEngine tests passed")
    }

    // MARK: - Helpers

    static func makeArticle(
        _ id: String,
        title: String = "Një titull lajmi",
        url: String? = nil,
        imageUrl: String? = "https://img.example.com/photo.jpg",
        publishedAt: Date = Date(timeIntervalSinceNow: -3600),
        category: String = "aktuale",
        isBreaking: Bool = false,
        sourceName: String = "TestSource",
        sourceCountry: String = "XK",
        related: [RelatedSource]? = nil,
        storyId: String? = nil
    ) -> Article {
        Article(
            id: id, title: title,
            articleUrl: url ?? "https://example.com/\(id)",
            imageUrl: imageUrl,
            publishedAt: publishedAt,
            categorySlug: category,
            isBreaking: isBreaking,
            source: ArticleSource(id: Int(id) ?? 0, name: sourceName, url: "https://example.com",
                                  logoUrl: nil, country: sourceCountry),
            relatedSources: related,
            storyId: storyId
        )
    }

    // MARK: - normalizedURLKey

    static func testNormalizedURLKey() {
        precondition(
            FeedRankingEngine.normalizedURLKey("https://www.example.com/article?ref=tw#top") == "example.com/article",
            "Should strip scheme, www, query, fragment"
        )
        precondition(
            FeedRankingEngine.normalizedURLKey("http://Koha.Net/Post/123/") == "koha.net/post/123",
            "Should lowercase and strip trailing slash"
        )
        precondition(
            FeedRankingEngine.normalizedURLKey("example.com") == "example.com",
            "Should handle URLs without scheme"
        )
        print("  normalizedURLKey: OK")
    }

    // MARK: - normalizedTitleTokens

    static func testNormalizedTitleTokens() {
        let tokens = FeedRankingEngine.normalizedTitleTokens("Kurti takon Ramën në Tiranë!")
        precondition(tokens.contains("kurti"), "Should contain 'kurti'")
        precondition(tokens.contains("takon"), "Should contain 'takon'")
        precondition(!tokens.contains("në"), "'në' is < 3 chars, should be excluded")
        print("  normalizedTitleTokens: OK")
    }

    // MARK: - deduplicateByRelatedSources

    static func testDeduplicateByRelatedSources() {
        let a = makeArticle("1", title: "Kurti takon Ramën në Tiranë", sourceName: "Koha",
                            related: [RelatedSource(name: "Top Channel", url: "https://top.al/article1")])
        let b = makeArticle("2", title: "Kurti takon Ramën në Tiranë", url: "https://top.al/article1",
                            sourceName: "Top Channel")
        let c = makeArticle("3", title: "Completely different story", sourceName: "Telegrafi")

        let result = FeedRankingEngine.deduplicateByRelatedSources([a, b, c])
        precondition(result.count == 2, "Should collapse a and b into one, keep c separate. Got \(result.count)")
        precondition(result[0].id == "1", "Should keep first article as representative")
        // After merge, article 1 should still have Top Channel in related
        let relatedNames = Set(result[0].relatedSources?.map(\.name) ?? [])
        precondition(relatedNames.contains("Top Channel"), "Should preserve Top Channel in related sources")
        print("  deduplicateByRelatedSources: OK")
    }

    // MARK: - process promotes multi-source hero

    static func testProcessPromotesMultiSource() {
        let now = Date()
        // A single-source article posted 10 min ago (very fresh)
        let fresh = makeArticle("1", title: "Fresh single source",
                                publishedAt: now.addingTimeInterval(-600),
                                sourceName: "Telegrafi")
        // A multi-source article posted 1 hour ago with 3 related sources
        let multiSource = makeArticle("2", title: "Multi source consensus story",
                                      publishedAt: now.addingTimeInterval(-3600),
                                      sourceName: "Koha",
                                      related: [
                                          RelatedSource(name: "Top Channel", url: "https://top.al/x"),
                                          RelatedSource(name: "Telegrafi", url: "https://telegrafi.com/x"),
                                          RelatedSource(name: "Kallxo", url: "https://kallxo.com/x"),
                                      ])
        // Fill up to 5+ articles
        let filler1 = makeArticle("3", title: "Filler one", publishedAt: now.addingTimeInterval(-7200),
                                  sourceName: "Albeu")
        let filler2 = makeArticle("4", title: "Filler two", publishedAt: now.addingTimeInterval(-7200),
                                  sourceName: "RTSh")
        let filler3 = makeArticle("5", title: "Filler three", publishedAt: now.addingTimeInterval(-7200),
                                  sourceName: "Panorama")

        let layout = FeedRankingEngine.process([fresh, multiSource, filler1, filler2, filler3],
                                               isTopFeed: true, now: now)
        precondition(layout.heroArticle != nil, "Should have a hero article")
        // Multi-source (4 total sources * recency) should outscore fresh single
        precondition(layout.heroArticle?.id == "2",
                     "Hero should be the multi-source story, got \(layout.heroArticle?.id ?? "nil")")
        precondition(layout.consensusTopThree.isEmpty, "Consensus strip should be disabled")
        precondition(layout.feedArticles.count == 4, "Remaining 4 articles should flow into feedArticles")
        print("  process promotes multi-source hero: OK")
    }

    // MARK: - diversifySources breaks streak

    static func testDiversifySourcesBreaksStreak() {
        let articles = [
            makeArticle("1", sourceName: "Telegrafi"),
            makeArticle("2", sourceName: "Telegrafi"),
            makeArticle("3", sourceName: "Telegrafi"),
            makeArticle("4", sourceName: "Telegrafi"),
            makeArticle("5", sourceName: "Telegrafi"),
            makeArticle("6", sourceName: "Koha"),
            makeArticle("7", sourceName: "Top Channel"),
        ]

        let result = FeedRankingEngine.diversifySources(articles)
        precondition(result.count == 7, "Should keep all articles")

        // Check that no two consecutive articles share the same source
        // (except when it's unavoidable — 5 Telegrafi and only 2 others)
        var maxConsecutiveTelegrafi = 0
        var current = 0
        for article in result {
            if article.source?.name == "Telegrafi" {
                current += 1
                maxConsecutiveTelegrafi = max(maxConsecutiveTelegrafi, current)
            } else {
                current = 0
            }
        }
        // With 5 Telegrafi and 2 others, best possible is T,other,T,other,T,T,T = max 3
        precondition(maxConsecutiveTelegrafi < 5,
                     "Should break 5-in-a-row streak. Max consecutive Telegrafi: \(maxConsecutiveTelegrafi)")
        // Verify the first 2 non-Telegrafi are interleaved early
        precondition(result[0].source?.name == "Telegrafi", "First should be Telegrafi")
        precondition(result[1].source?.name != "Telegrafi", "Second should break the streak")
        print("  diversifySources breaks streak: OK")
    }

    // MARK: - regionsCovered

    static func testRegionsCovered() {
        let article = makeArticle("1", sourceName: "Koha", sourceCountry: "XK",
                                  related: [
                                      RelatedSource(name: "Top Channel", url: "https://top.al/x"),
                                      RelatedSource(name: "Portalb", url: "https://portalb.mk/x"),
                                  ])
        let regions = FeedRankingEngine.regionsCovered(for: article)
        precondition(regions.contains("KS"), "Should map XK to KS")
        precondition(!regions.contains("XK"), "Should not emit XK in display regions")
        precondition(regions.contains("AL"), "Should contain AL (Top Channel)")
        precondition(regions.contains("MK"), "Should contain MK (Portalb)")
        precondition(regions.count == 3, "Should have exactly 3 regions, got \(regions.count)")
        precondition(regions[0] == "KS", "KS should be first (from primary source)")
        print("  regionsCovered: OK")
    }

    // MARK: - process with small feed

    static func testProcessSmallFeed() {
        let articles = [
            makeArticle("1", title: "First distinct article", sourceName: "Koha"),
            makeArticle("2", title: "Second distinct article", sourceName: "Telegrafi"),
        ]
        let layout = FeedRankingEngine.process(articles, isTopFeed: true)
        precondition(layout.heroArticle == nil, "Small feed should have no hero")
        precondition(layout.consensusTopThree.isEmpty, "Small feed should have no consensus")
        precondition(layout.feedArticles.count == 2, "Small feed should pass through all articles")
        print("  process small feed: OK")
    }

    // MARK: - diversify spreads same person press conference + respects hero source

    static func testDiversifySpreadsSamePersonPressConference() {
        let articles = [
            makeArticle("1", title: "Protestat, Rama: Fushate agresive kunder nesh", sourceName: "RTSH"),
            makeArticle("2", title: "Vendimi per Ballukun, Rama: Jemi vendosmerisht", sourceName: "Balkanweb"),
            makeArticle("3", title: "Populli na zgjodhi, Rama: Si mundet te hyje", sourceName: "Euronews Albania"),
            makeArticle("4", title: "Mucunski: Maqedonia ofron ndihme per qytetaret", sourceName: "Telegrafi"),
            makeArticle("5", title: "Anthony Joshua shpallet kampion bote ne WBA", sourceName: "Top Channel"),
            makeArticle("6", title: "Maqedonci: Kosova behet me sistem raketor", sourceName: "Kallxo"),
        ]

        // Hero was RTSH with Rama in headline — card 1 must avoid both RTSH and Rama!
        let result = FeedRankingEngine.diversifySources(
            articles,
            initialLastSource: "RTSH",
            initialTopicKeys: FeedRankingEngine.dominantTopicKeys(for: "Mbledhja e PS, Rama: Tur takimesh")
        )
        precondition(result.count == 6, "Should keep all 6 articles")
        precondition(result[0].source?.name != "RTSH", "Card 1 must not repeat Hero source RTSH")
        precondition(!result[0].title.contains("Rama"), "Card 1 must avoid immediate Rama topic after Rama Hero")
        precondition(!result[1].title.contains("Rama"), "Window of 2 should push second non-Rama story up")
        print("  diversifySpreadsSamePersonPressConference: OK")
    }

    // MARK: - countNewArticles

    static func testCountNewArticlesSince() {
        let now = Date()
        let old = makeArticle("1", publishedAt: now.addingTimeInterval(-3600))
        let newer1 = makeArticle("2", publishedAt: now.addingTimeInterval(-300))
        let newer2 = makeArticle("3", publishedAt: now.addingTimeInterval(-60))

        precondition(FeedRankingEngine.countNewArticles([old, newer1, newer2], since: nil) == 0,
                     "nil lastSeen should return 0")
        let cutoff = now.addingTimeInterval(-600)
        precondition(FeedRankingEngine.countNewArticles([old, newer1, newer2], since: cutoff) == 2,
                     "Should count strictly newer articles")
        print("  countNewArticlesSince: OK")
    }
}
