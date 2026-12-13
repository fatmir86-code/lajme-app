import Foundation

struct Article: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let articleUrl: String
    let imageUrl: String?
    let publishedAt: Date
    let categorySlug: String?
    let isBreaking: Bool
    let source: ArticleSource?
    let relatedSources: [RelatedSource]?
    /// Absent on older servers. Only server-confirmed groups are collapsed.
    var storyId: String? = nil

    enum CodingKeys: String, CodingKey {
        case id, title
        case articleUrl = "article_url"
        case imageUrl = "image_url"
        case publishedAt = "published_at"
        case categorySlug = "category_slug"
        case isBreaking = "is_breaking"
        case source
        case relatedSources = "related_sources"
        case storyId = "story_id"
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Article, rhs: Article) -> Bool {
        lhs.id == rhs.id
    }
}

extension Article {
    /// Preserve API order and the first article as the readable/bookmarkable
    /// representative. Never infer a shared event from title words on-device.
    static func groupedByStory(_ articles: [Article]) -> [Article] {
        var result: [Article] = []
        var groupIndices: [String: Int] = [:]
        var seenIDs = Set<String>()
        for article in articles where seenIDs.insert(article.id).inserted {
            guard let story = article.storyId, !story.isEmpty else {
                result.append(article)
                continue
            }
            guard let index = groupIndices[story] else {
                groupIndices[story] = result.count
                result.append(article)
                continue
            }
            let representative = result[index]
            var alternatives = representative.relatedSources ?? []
            if let source = article.source, source.id != representative.source?.id {
                alternatives.append(RelatedSource(name: source.name, url: article.articleUrl))
            }
            alternatives.append(contentsOf: article.relatedSources ?? [])
            var seenURLs: Set<String> = [representative.articleUrl]
            var seenNames = Set([representative.source?.name.lowercased()].compactMap { $0 })
            alternatives = alternatives.filter {
                !$0.name.isEmpty && !$0.url.isEmpty
                    && !seenURLs.contains($0.url) && !seenNames.contains($0.name.lowercased())
                    && seenURLs.insert($0.url).inserted && seenNames.insert($0.name.lowercased()).inserted
            }
            result[index] = Article(
                id: representative.id, title: representative.title,
                articleUrl: representative.articleUrl, imageUrl: representative.imageUrl,
                publishedAt: representative.publishedAt, categorySlug: representative.categorySlug,
                isBreaking: representative.isBreaking, source: representative.source,
                relatedSources: alternatives, storyId: story
            )
        }
        return result
    }
}

struct RelatedSource: Codable, Hashable, Identifiable, Sendable {
    let name: String
    let url: String

    var id: String { name + url }
}

struct ArticleSource: Codable, Hashable, Sendable {
    let id: Int
    let name: String
    let url: String
    let logoUrl: String?
    let country: String?

    enum CodingKeys: String, CodingKey {
        case id, name, url
        case logoUrl = "logo_url"
        case country
    }
}

struct ArticlesResponse: Codable {
    let articles: [Article]
    let page: Int
    let perPage: Int?
    let hasMore: Bool?

    enum CodingKeys: String, CodingKey {
        case articles, page
        case perPage = "per_page"
        case hasMore = "has_more"
    }
}

struct SearchResponse: Codable {
    let articles: [Article]
    let page: Int
    let query: String
}
