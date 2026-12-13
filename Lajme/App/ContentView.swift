import SwiftUI
import SwiftData

// MARK: - Tab Enum

enum LajmeTab: String, CaseIterable {
    case feed, search, bookmarks

    var label: String {
        switch self {
        case .feed: return "Lajme"
        case .search: return "Kërko"
        case .bookmarks: return "Të ruajtura"
        }
    }

    var icon: String {
        switch self {
        case .feed: return "newspaper"
        case .search: return "magnifyingglass"
        case .bookmarks: return "bookmark"
        }
    }

    var activeIcon: String {
        switch self {
        case .feed: return "newspaper.fill"
        case .search: return "magnifyingglass"
        case .bookmarks: return "bookmark.fill"
        }
    }
}

// MARK: - Root Content View

struct ContentView: View {
    @AppStorage("appearanceMode") private var appearanceMode: Int = 0
    @State private var selectedTab: LajmeTab = .feed
    @Query private var bookmarks: [BookmarkedArticle]

    private var colorScheme: ColorScheme? {
        switch appearanceMode {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Tab content
            Group {
                switch selectedTab {
                case .feed:
                    ArticleFeedView()
                case .search:
                    SearchTabView()
                case .bookmarks:
                    NavigationStack {
                        BookmarksView()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 60)
            }

            // PULS Liquid Glass floating capsule dock
            floatingDock
        }
        .preferredColorScheme(colorScheme)
        .task {
            await ContentBlocker.shared.precompile()
        }
    }

    // MARK: - Floating Capsule Dock

    private var floatingDock: some View {
        HStack(spacing: 0) {
            ForEach(LajmeTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: selectedTab == tab ? tab.activeIcon : tab.icon)
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(selectedTab == tab ? Color.brandEmerald : Color.textSecondary)

                            // Live bookmark badge
                            if tab == .bookmarks, !bookmarks.isEmpty {
                                Text("\(min(bookmarks.count, 99))")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(Color.brandEmerald))
                                    .offset(x: 10, y: -6)
                            }
                        }

                        Text(tab.label)
                            .font(.system(size: 10, weight: selectedTab == tab ? .semibold : .regular))
                            .foregroundStyle(selectedTab == tab ? Color.brandEmerald : Color.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        selectedTab == tab
                            ? Capsule().fill(Color.brandEmerald.opacity(0.12))
                            : nil
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .stroke(Color.cardBorder, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.12), radius: 20, y: 8)
        )
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [BookmarkedArticle.self, ReadArticle.self], inMemory: true)
}
