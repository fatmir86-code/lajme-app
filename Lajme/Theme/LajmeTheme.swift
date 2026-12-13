import SwiftUI

// MARK: - KRONIKA 80% + PULS 20% Design System

enum LajmeTheme {

    // MARK: - Typography

    static func headline(_ size: CGFloat = 17, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func serifHeadline(_ size: CGFloat = 20, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func caption(_ weight: Font.Weight = .medium) -> Font {
        .system(size: 12, weight: weight)
    }

    // MARK: - Spacing

    static let cardCornerRadius: CGFloat = 16
    static let heroCornerRadius: CGFloat = 20
    static let pillCornerRadius: CGFloat = 20
    static let feedHorizontalPadding: CGFloat = 16

    // MARK: - Category Colors

    static func categoryColor(for slug: String) -> Color {
        switch slug {
        case "politike":    return .categoryPolitike
        case "ekonomi":     return .categoryEkonomi
        case "sport":       return .categorySport
        case "kulture":     return .categoryKulture
        case "bote":        return .categoryBote
        case "teknologji":  return .categoryTeknologji
        default:            return .brandEmerald
        }
    }
}
