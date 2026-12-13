import SwiftUI
import UIKit

// MARK: - KRONIKA Alabaster (Light) + PULS Obsidian (Dark) Design Tokens

extension Color {

    // MARK: - Canvas & Surfaces

    /// Canvas background: KRONIKA #F4F5F7 / PULS #07090E
    static let appBackground = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x07/255, green: 0x09/255, blue: 0x0E/255, alpha: 1)
            : UIColor(red: 0xF4/255, green: 0xF5/255, blue: 0xF7/255, alpha: 1)
    })

    /// Card surface: #FFFFFF / #11151E
    static let cardSurface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x11/255, green: 0x15/255, blue: 0x1E/255, alpha: 1)
            : .white
    })

    /// Secondary surface / pill background: #ECEEF2 / #19202D
    static let secondarySurface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x19/255, green: 0x20/255, blue: 0x2D/255, alpha: 1)
            : UIColor(red: 0xEC/255, green: 0xEE/255, blue: 0xF2/255, alpha: 1)
    })

    /// Card hairline border
    static let cardBorder = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.09)
            : UIColor(red: 0xE5/255, green: 0xE7/255, blue: 0xEB/255, alpha: 1)
    })

    // MARK: - Text

    /// Primary text: #0F1115 / #F8FAFC
    static let textPrimary = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0xF8/255, green: 0xFA/255, blue: 0xFC/255, alpha: 1)
            : UIColor(red: 0x0F/255, green: 0x11/255, blue: 0x15/255, alpha: 1)
    })

    /// Secondary text: #5B6472 / #94A3B8
    static let textSecondary = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x94/255, green: 0xA3/255, blue: 0xB8/255, alpha: 1)
            : UIColor(red: 0x5B/255, green: 0x64/255, blue: 0x72/255, alpha: 1)
    })

    // MARK: - Brand Accents

    /// Brand emerald: #10B981
    static let brandEmerald = Color(red: 0x10/255, green: 0xB9/255, blue: 0x81/255)

    /// Breaking red: #DC2626
    static let breakingRed = Color(red: 0xDC/255, green: 0x26/255, blue: 0x26/255)

    /// Gold accent (Tingullo): light #D97706 / dark #F59E0B
    static let goldAccent = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0xF5/255, green: 0x9E/255, blue: 0x0B/255, alpha: 1)
            : UIColor(red: 0xD9/255, green: 0x77/255, blue: 0x06/255, alpha: 1)
    })

    // MARK: - Category Badge Colors

    /// Politike cobalt: #3B82F6
    static let categoryPolitike = Color(red: 0x3B/255, green: 0x82/255, blue: 0xF6/255)
    /// Ekonomi emerald: #10B981
    static let categoryEkonomi = Color(red: 0x10/255, green: 0xB9/255, blue: 0x81/255)
    /// Sport amber: #F59E0B
    static let categorySport = Color(red: 0xF5/255, green: 0x9E/255, blue: 0x0B/255)
    /// Kulture rose: #F43F5E
    static let categoryKulture = Color(red: 0xF4/255, green: 0x3F/255, blue: 0x5E/255)
    /// Bote cyan: #06B6D4
    static let categoryBote = Color(red: 0x06/255, green: 0xB6/255, blue: 0xD4/255)
    /// Teknologji indigo: #6366F1
    static let categoryTeknologji = Color(red: 0x63/255, green: 0x66/255, blue: 0xF1/255)
}
