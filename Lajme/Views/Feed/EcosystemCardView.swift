import SwiftUI

// MARK: - Ecosystem App Model

struct EcosystemApp: Identifiable {
    let id: String
    let name: String
    let tagline: String
    let description: String
    let ctaLabel: String
    let appStoreURL: String
    let accentColor: Color
    let iconSystemName: String
    let isEnabled: Bool

    static let apps: [EcosystemApp] = [
        EcosystemApp(
            id: "tingullo",
            name: "Tingullo",
            tagline: "Libra shqip audio falas",
            description: "Mbi 100 vepra klasike e moderne në gjuhën shqipe",
            ctaLabel: "Shkarko në App Store",
            appStoreURL: "https://apps.apple.com/app/tingullo/id6760734733",
            accentColor: .goldAccent,
            iconSystemName: "headphones",
            isEnabled: true
        ),
        EcosystemApp(
            id: "shqipo",
            name: "Shqipo",
            tagline: "Tastiera shqipe",
            description: "Tastiera më e mirë për gjuhën shqipe",
            ctaLabel: "Shkarko në App Store",
            appStoreURL: "https://apps.apple.com/app/shqipo/id0000000000",
            accentColor: .brandEmerald,
            iconSystemName: "keyboard",
            isEnabled: false // Flip to true when published
        ),
    ]
}

// MARK: - Ecosystem Card View

struct EcosystemCardView: View {
    @Environment(\.openURL) private var openURL

    private var enabledApps: [EcosystemApp] {
        EcosystemApp.apps.filter(\.isEnabled)
    }

    var body: some View {
        if !enabledApps.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                // Section header
                Text("EKOSISTEMI SHQIP")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.textSecondary)
                    .tracking(1)
                    .padding(.horizontal, 20)

                ForEach(enabledApps) { app in
                    appCard(app)
                }
            }
            .padding(.vertical, 16)
        }
    }

    @ViewBuilder
    private func appCard(_ app: EcosystemApp) -> some View {
        Button {
            AnalyticsService.shared.track("ecosystemTapped", params: ["app": app.id])
            if let url = URL(string: app.appStoreURL) {
                openURL(url)
            }
        } label: {
            HStack(spacing: 14) {
                // App icon
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(app.accentColor.opacity(0.12))
                        .frame(width: 56, height: 56)
                    Image(systemName: app.iconSystemName)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(app.accentColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(app.name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.textPrimary)
                    Text(app.tagline)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(app.accentColor)
                    Text(app.description)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                    .fill(Color.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                            .stroke(app.accentColor.opacity(0.2), lineWidth: 1)
                    )
            )
            .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
        }
        .buttonStyle(.plain)
    }
}
