import Foundation

@main
struct StoryGroupingTests {
    static func main() throws {
        func article(_ id: String, story: String? = nil, related: [RelatedSource]? = nil) -> Article {
            Article(id: id, title: "Një titull lajmi për provë", articleUrl: "https://example.org/\(id)",
                    imageUrl: nil, publishedAt: Date(timeIntervalSince1970: 0), categorySlug: "politike",
                    isBreaking: false, source: ArticleSource(id: Int(id) ?? 0, name: "Burimi \(id)",
                    url: "https://example.org", logoUrl: nil, country: "XK"),
                    relatedSources: related, storyId: story)
        }
        let a = article("1", story: "same-story")
        let b = article("2", story: "same-story", related: [
            RelatedSource(name: "Burimi 1", url: a.articleUrl),
            RelatedSource(name: "Burimi 2", url: "https://example.org/2"),
            RelatedSource(name: "Burimi 3", url: "https://example.org/3")
        ])
        let distinct = article("4", story: "another-story")
        let legacy = article("5")
        let groups = Article.groupedByStory([a, distinct, b, legacy, b])
        precondition(groups.map(\.id) == ["1", "4", "5"], "Preserve first representative and API order")
        precondition(groups[0].relatedSources?.map(\.url) == ["https://example.org/2", "https://example.org/3"],
                     "Every alternate remains reachable, without self-links or duplicate URLs")
        precondition(groups[0].storyId == "same-story", "Keep group identity across pagination")
        precondition(Article.groupedByStory([article("1"), article("2")]).count == 2,
                     "Identical titles alone must not collapse legacy articles")
        precondition(Article.groupedByStory([article("1", story: ""), article("2", story: "")]).count == 2,
                     "Empty identifiers must not group unrelated stories")
        precondition(Article.groupedByStory(groups + [b]).first?.relatedSources?.count == 2,
                     "A later page must not duplicate alternate sources")
        let sameSource = Article(id: "6", title: a.title, articleUrl: "https://example.org/6",
                                 imageUrl: nil, publishedAt: a.publishedAt, categorySlug: a.categorySlug,
                                 isBreaking: false, source: a.source, relatedSources: nil, storyId: a.storyId)
        let sourceGroups = Article.groupedByStory([a, sameSource, b])
        precondition(sourceGroups[0].relatedSources?.contains(where: { $0.name == a.source?.name }) == false,
                     "The representative publisher must not appear as another source")
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let data = try encoder.encode(a)
        precondition(tryDecode(data, decoder: decoder)?.storyId == "same-story", "Decode new API field")
        var oldPayload = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        oldPayload.removeValue(forKey: "story_id")
        let oldData = try JSONSerialization.data(withJSONObject: oldPayload)
        precondition(tryDecode(oldData, decoder: decoder)?.storyId == nil, "Old API remains compatible")
        print("PASS: 9 story grouping and API compatibility checks")
    }

    static func tryDecode(_ data: Data, decoder: JSONDecoder) -> Article? {
        try? decoder.decode(Article.self, from: data)
    }
}
