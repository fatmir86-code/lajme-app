import Foundation

// MARK: - Feed Layout Result

struct FeedLayoutResult: Sendable {
    let heroArticle: Article?
    let consensusTopThree: [Article]
    let feedArticles: [Article]
}

// MARK: - Feed Ranking Engine

enum FeedRankingEngine {

    // MARK: - URL Normalization

    /// Strips scheme, www., query string, fragment, and trailing slash; lowercased.
    static func normalizedURLKey(_ rawUrl: String) -> String {
        var s = rawUrl.lowercased()
        // Strip scheme
        if let range = s.range(of: "https://") {
            s.removeSubrange(range)
        } else if let range = s.range(of: "http://") {
            s.removeSubrange(range)
        }
        // Strip www.
        if s.hasPrefix("www.") {
            s.removeFirst(4)
        }
        // Strip query string
        if let qi = s.firstIndex(of: "?") {
            s = String(s[s.startIndex..<qi])
        }
        // Strip fragment
        if let fi = s.firstIndex(of: "#") {
            s = String(s[s.startIndex..<fi])
        }
        // Strip trailing slash
        while s.hasSuffix("/") {
            s.removeLast()
        }
        return s
    }

    // MARK: - Title Normalization

    /// Lowercased alphanumeric tokens >= 3 chars for near-duplicate safety.
    static func normalizedTitleTokens(_ title: String) -> Set<String> {
        let lowered = title.lowercased()
        var tokens = Set<String>()
        var current = ""
        for char in lowered {
            if char.isLetter || char.isNumber {
                current.append(char)
            } else {
                if current.count >= 3 {
                    tokens.insert(current)
                }
                current = ""
            }
        }
        if current.count >= 3 {
            tokens.insert(current)
        }
        return tokens
    }

    // MARK: - Deduplication by Related Sources

    /// Groups by storyId first, then collapses articles whose URL appears in
    /// an earlier retained article's relatedSources (or exact title match).
    static func deduplicateByRelatedSources(_ articles: [Article]) -> [Article] {
        // Phase 1: standard storyId grouping
        let grouped = Article.groupedByStory(articles)

        // Phase 2: cross-reference dedup by URL and title
        var result: [Article] = []
        var retainedURLKeys: [String: Int] = [:]  // normalizedURLKey -> index in result
        var retainedRelatedURLKeys: [String: Int] = [:]  // relatedSource URL keys -> index of parent in result

        for article in grouped {
            let articleKey = normalizedURLKey(article.articleUrl)

            // Check if this article's URL already appears in a retained article's relatedSources
            if let parentIdx = retainedRelatedURLKeys[articleKey] {
                // Merge this article's source into the parent
                result[parentIdx] = mergeSourceInto(result[parentIdx], from: article)
                continue
            }

            // Check if an earlier retained article's URL appears in this article's relatedSources
            var mergedIntoExisting = false
            if let related = article.relatedSources {
                for rel in related {
                    let relKey = normalizedURLKey(rel.url)
                    if let parentIdx = retainedURLKeys[relKey] {
                        // This article references an existing retained article — merge into it
                        result[parentIdx] = mergeSourceInto(result[parentIdx], from: article)
                        mergedIntoExisting = true
                        break
                    }
                }
            }

            if mergedIntoExisting { continue }

            // Check normalized title match against existing articles
            let titleTokens = normalizedTitleTokens(article.title)
            if titleTokens.count >= 3 {
                var matchedIdx: Int? = nil
                for (idx, existing) in result.enumerated() {
                    let existingTokens = normalizedTitleTokens(existing.title)
                    if existingTokens.count >= 3 {
                        let intersection = titleTokens.intersection(existingTokens)
                        let smaller = min(titleTokens.count, existingTokens.count)
                        // If 80%+ overlap of the smaller set, consider near-duplicate
                        if Double(intersection.count) / Double(smaller) >= 0.8 {
                            matchedIdx = idx
                            break
                        }
                    }
                }
                if let idx = matchedIdx {
                    result[idx] = mergeSourceInto(result[idx], from: article)
                    continue
                }
            }

            // New unique article — retain it
            let idx = result.count
            retainedURLKeys[articleKey] = idx
            // Index all its related source URLs
            if let related = article.relatedSources {
                for rel in related {
                    retainedRelatedURLKeys[normalizedURLKey(rel.url)] = idx
                }
            }
            result.append(article)
        }

        return result
    }

    /// Merge article B's source/relatedSources into article A, deduplicating.
    private static func mergeSourceInto(_ target: Article, from donor: Article) -> Article {
        var alternatives = target.relatedSources ?? []

        // Add donor's primary source as a related source
        if let donorSource = donor.source,
           donorSource.name.lowercased() != target.source?.name.lowercased() {
            let newRel = RelatedSource(name: donorSource.name, url: donor.articleUrl)
            alternatives.append(newRel)
        }

        // Add donor's related sources
        alternatives.append(contentsOf: donor.relatedSources ?? [])

        // Deduplicate
        var seenURLs: Set<String> = [normalizedURLKey(target.articleUrl)]
        var seenNames = Set([target.source?.name.lowercased()].compactMap { $0 })
        alternatives = alternatives.filter { rel in
            let urlKey = normalizedURLKey(rel.url)
            let nameKey = rel.name.lowercased()
            guard !rel.name.isEmpty, !rel.url.isEmpty,
                  !seenURLs.contains(urlKey), !seenNames.contains(nameKey) else { return false }
            seenURLs.insert(urlKey)
            seenNames.insert(nameKey)
            return true
        }

        return Article(
            id: target.id, title: target.title,
            articleUrl: target.articleUrl, imageUrl: target.imageUrl ?? donor.imageUrl,
            publishedAt: target.publishedAt, categorySlug: target.categorySlug,
            isBreaking: target.isBreaking || donor.isBreaking, source: target.source,
            relatedSources: alternatives.isEmpty ? nil : alternatives,
            storyId: target.storyId ?? donor.storyId
        )
    }

    // MARK: - Region Coverage

    /// Known Albanian portal → display country code mapping (`KS` for Kosovo in UI).
    private static let portalCountryMap: [String: String] = [
        "koha": "KS", "koha.net": "KS", "gazeta express": "KS", "klan kosova": "KS",
        "telegrafi": "KS", "kallxo": "KS", "lajmi.net": "KS", "indeksonline": "KS",
        "botasot": "KS", "bota sot": "KS",
        "top channel": "AL", "rtsh": "AL", "euronews albania": "AL", "balkanweb": "AL",
        "shqiptarja": "AL", "panorama": "AL", "shekulli": "AL", "sport ekspres": "AL",
        "abc news": "AL", "sot news": "AL", "standard": "AL", "albeu": "AL",
        "alsat": "MK", "portalb": "MK", "tetova sot": "MK", "revista shenja": "MK",
        "albinfo": "CH",
    ]

    /// Returns ordered unique region codes for the article + its relatedSources.
    static func regionsCovered(for article: Article) -> [String] {
        var regions: [String] = []
        var seen = Set<String>()

        func addRegion(_ code: String) {
            let upper = code.uppercased()
            let normalized = upper == "XK" ? "KS" : upper
            guard !normalized.isEmpty, seen.insert(normalized).inserted else { return }
            regions.append(normalized)
        }

        // Start with the primary source's country
        if let country = article.source?.country {
            addRegion(country)
        }

        // Map source names to countries
        func mapName(_ name: String) {
            let lower = name.lowercased()
            for (portal, country) in portalCountryMap {
                if lower.contains(portal) {
                    addRegion(country)
                    return
                }
            }
        }

        if let sourceName = article.source?.name {
            mapName(sourceName)
        }

        if let related = article.relatedSources {
            for rel in related {
                mapName(rel.name)
            }
        }

        return regions
    }

    // MARK: - Scoring

    /// Composite score: source breadth * recency + breaking bonus + image bonus.
    static func score(_ article: Article, now: Date) -> Double {
        let totalSources = 1 + (article.relatedSources?.count ?? 0)
        let ageHours = max(0.0, now.timeIntervalSince(article.publishedAt) / 3600.0)
        let recencyDecay = 1.0 / (1.0 + ageHours / 4.0)
        let breakingBonus: Double = article.isBreaking ? 3.0 : 0.0
        let imageBonus: Double = (article.imageUrl?.hasPrefix("https://") == true) ? 1.0 : 0.0
        return Double(totalSources) * recencyDecay + breakingBonus + imageBonus
    }

    // MARK: - Source & Topic Diversity

    private static let topicStopWords: Set<String> = [
        "sot", "pas", "per", "nga", "me", "ne", "nje", "kjo", "por", "dhe",
        "ose", "tek", "prej", "mbi", "nen", "deri", "kur", "pse", "si", "ja",
        "video", "foto", "boks", "sport", "lajm", "zyrta", "ekskl",
        "kuven", "qever", "minis", "shqip", "kosov", "maqed", "prish", "tiran",
        "mbled", "vendi", "protes", "rapor", "thote", "jemi", "nuk", "mund",
        "shume", "shpej", "heret", "heres", "pare", "dyta", "treta", "kater",
        "grupi", "parla", "kesh", "drejt"
    ]

    /// Extracts dominant normalized proper-noun / entity topic stems from a headline
    /// so multiple quotes from the same press conference don't cluster together.
    static func dominantTopicKeys(for title: String) -> Set<String> {
        var keys = Set<String>()
        let rawTokens = title.components(separatedBy: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "/|,;:!?\"“”‘’()[]")))

        for raw in rawTokens {
            let cleaned = raw.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
            guard cleaned.count >= 4, let firstScalar = cleaned.unicodeScalars.first,
                  CharacterSet.uppercaseLetters.contains(firstScalar) else {
                continue
            }
            let folded = cleaned
                .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
                .lowercased()
            let stem = String(folded.prefix(5))
            guard stem.count >= 4, !topicStopWords.contains(stem), !topicStopWords.contains(folded) else {
                continue
            }
            keys.insert(stem)
        }
        return keys
    }

    /// Greedily avoids back-to-back articles from the same source AND spreads out
    /// overlapping dominant topics/entities within a 2-article sliding window.
    static func diversifySources(
        _ articles: [Article],
        initialLastSource: String? = nil,
        initialTopicKeys: Set<String> = []
    ) -> [Article] {
        guard !articles.isEmpty else { return articles }

        var remaining = articles
        var result: [Article] = []
        var lastSource = initialLastSource?.lowercased()
        var recentTopics: [Set<String>] = initialTopicKeys.isEmpty ? [] : [initialTopicKeys]

        while !remaining.isEmpty {
            let prevTopics = recentTopics.last ?? []
            let windowTopics = recentTopics.reduce(into: Set<String>()) { $0.formUnion($1) }

            var pickedIdx: Int? = nil

            // Priority 1: different source AND no topic overlap with last 2 articles
            for (i, article) in remaining.enumerated() {
                let src = article.source?.name.lowercased()
                let topics = dominantTopicKeys(for: article.title)
                if src != lastSource && (topics.isEmpty || topics.isDisjoint(with: windowTopics)) {
                    pickedIdx = i
                    break
                }
            }

            // Priority 2: no topic overlap with immediate previous article (prefer different source)
            if pickedIdx == nil {
                for (i, article) in remaining.enumerated() {
                    let topics = dominantTopicKeys(for: article.title)
                    if topics.isEmpty || topics.isDisjoint(with: prevTopics) {
                        pickedIdx = i
                        break
                    }
                }
            }

            // Priority 3: at least a different source
            if pickedIdx == nil, let last = lastSource {
                for (i, article) in remaining.enumerated() {
                    if article.source?.name.lowercased() != last {
                        pickedIdx = i
                        break
                    }
                }
            }

            let idx = pickedIdx ?? 0
            let chosen = remaining.remove(at: idx)
            result.append(chosen)
            lastSource = chosen.source?.name.lowercased()

            let chosenTopics = dominantTopicKeys(for: chosen.title)
            if !chosenTopics.isEmpty {
                recentTopics.append(chosenTopics)
                if recentTopics.count > 2 {
                    recentTopics.removeFirst()
                }
            }
        }

        return result
    }

    // MARK: - Main Processing Pipeline

    static func process(_ articles: [Article], isTopFeed: Bool, now: Date = Date()) -> FeedLayoutResult {
        let deduplicated = deduplicateByRelatedSources(articles)

        guard isTopFeed, deduplicated.count >= 5 else {
            return FeedLayoutResult(
                heroArticle: nil,
                consensusTopThree: [],
                feedArticles: diversifySources(deduplicated)
            )
        }

        let scored = deduplicated.map { ($0, score($0, now: now)) }

        // Hero: highest-scored with an https:// image (fallback to highest overall)
        let sortedByScore = scored.sorted { $0.1 > $1.1 }
        let heroArticle: Article
        if let withImage = sortedByScore.first(where: { $0.0.imageUrl?.hasPrefix("https://") == true }) {
            heroArticle = withImage.0
        } else {
            heroArticle = sortedByScore[0].0
        }

        // Remaining after hero go directly into diversified feed cards (no consensus box)
        let afterHero = deduplicated.filter { $0.id != heroArticle.id }
        let feedArticles = diversifySources(
            afterHero,
            initialLastSource: heroArticle.source?.name,
            initialTopicKeys: dominantTopicKeys(for: heroArticle.title)
        )

        return FeedLayoutResult(
            heroArticle: heroArticle,
            consensusTopThree: [],
            feedArticles: feedArticles
        )
    }

    // MARK: - Progression

    /// Counts unique articles published strictly after `lastSeen`.
    /// Returns 0 when `lastSeen` is nil (first app open) to avoid showing a false unread badge.
    static func countNewArticles(_ articles: [Article], since lastSeen: Date?) -> Int {
        guard let lastSeen else { return 0 }
        return articles.reduce(0) { count, article in
            article.publishedAt > lastSeen ? count + 1 : count
        }
    }
}
