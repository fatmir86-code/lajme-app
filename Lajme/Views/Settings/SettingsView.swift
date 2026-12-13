import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @AppStorage("appearanceMode") private var appearanceMode: Int = 0
    @State private var sourceCount: Int?
    private let morningNotifications = MorningNotificationService.shared

    private var isDarkSelected: Bool {
        appearanceMode == 2 || (appearanceMode == 0 && colorScheme == .dark)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // PAMJA section — clean Day / Night selector
                    sectionHeader("PAMJA")
                        .padding(.top, 20)

                    VStack(spacing: 0) {
                        appearanceRow(
                            title: "E ndritshme",
                            subtitle: "Pamja e ditës · KRONIKA",
                            selected: !isDarkSelected,
                            icon: "sun.max.fill"
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                appearanceMode = 1
                            }
                        }

                        Divider().padding(.leading, 50)

                        appearanceRow(
                            title: "E errët",
                            subtitle: "Pamja e natës · PULS",
                            selected: isDarkSelected,
                            icon: "moon.fill"
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                appearanceMode = 2
                            }
                        }
                    }
                    .cardContainer()

                    // NJOFTIMET section — Daily 08:00 Morning Briefing
                    sectionHeader("NJOFTIMET")
                        .padding(.top, 24)

                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { morningNotifications.isEnabled },
                            set: { newValue in
                                HapticManager.light()
                                if newValue {
                                    Task {
                                        let ok = await morningNotifications.enable(hour: morningNotifications.hour, minute: 0)
                                        if ok {
                                            AnalyticsService.shared.track("morningBriefingEnabled", params: [
                                                "hour": "\(morningNotifications.hour)",
                                                "source": "settings"
                                            ])
                                        }
                                    }
                                } else {
                                    morningNotifications.disable()
                                }
                            }
                        )) {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.badge.fill")
                                    .font(.system(size: 17))
                                    .foregroundStyle(Color.brandEmerald)
                                    .frame(width: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Përmbledhja e mëngjesit")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(Color.textPrimary)
                                    Text("Kujtesë ditore me kryelajmet kryesore")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.textSecondary)
                                }
                            }
                        }
                        .tint(Color.brandEmerald)

                        if morningNotifications.isEnabled {
                            Divider()
                            VStack(alignment: .leading, spacing: 8) {
                                Text("ORA E NJOFTIMIT")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color.textSecondary)
                                    .tracking(0.6)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(MorningNotificationService.presetHours, id: \.self) { h in
                                            let selected = morningNotifications.hour == h
                                            Button {
                                                HapticManager.light()
                                                Task {
                                                    await morningNotifications.enable(hour: h, minute: 0)
                                                }
                                            } label: {
                                                Text(MorningNotificationService.formattedTime(hour: h))
                                                    .font(.system(size: 13, weight: .bold))
                                                    .foregroundStyle(selected ? .white : Color.textSecondary)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(
                                                        Capsule()
                                                            .fill(selected ? Color.brandEmerald : Color.secondarySurface)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        if morningNotifications.isEnabled && morningNotifications.authorizationStatus == .provisional {
                            Divider()
                            HStack(spacing: 10) {
                                Text("Aktualisht dërgohen pa zë (të heshtura).")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.textSecondary)
                                Spacer()
                                Button("Aktivizo me baner") {
                                    HapticManager.light()
                                    Task {
                                        await morningNotifications.enable(hour: morningNotifications.hour, minute: 0)
                                    }
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color.brandEmerald)
                            }
                        }

                        if morningNotifications.authorizationStatus == .denied {
                            Divider()
                            HStack(spacing: 10) {
                                Text("Njoftimet janë të bllokuara në sistem.")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.breakingRed)
                                Spacer()
                                Button("Hap Cilësimet") {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        openURL(url)
                                    }
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color.brandEmerald)
                            }
                        }
                    }
                    .padding(16)
                    .cardContainer()

                    // WIDGET section — Surface existing LajmeWidget
                    sectionHeader("WIDGET NË EKRANIN KRYESOR")
                        .padding(.top, 24)

                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.brandEmerald.opacity(0.12))
                                .frame(width: 48, height: 48)
                            Image(systemName: "rectangle.grid.2x2.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.brandEmerald)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Shto Lajme Widget në iPhone")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.textPrimary)
                            Text("Mbaj shtypur ekranin kryesor → trokit + → zgjidh Lajme për kryelajme të drejtpërdrejta.")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.textSecondary)
                                .lineSpacing(2)
                        }
                    }
                    .padding(16)
                    .cardContainer()

                    // TË TJERA section
                    sectionHeader("TË TJERA")
                        .padding(.top, 24)

                    VStack(spacing: 0) {
                        Button {
                            if let url = URL(string: "mailto:fatmirmaloku1986@icloud.com?subject=Lajme%20App%20-%20Feedback") {
                                openURL(url)
                            }
                        } label: {
                            settingsRow(title: "Na kontaktoni", icon: "envelope")
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 16)

                        NavigationLink {
                            PrivacyPolicyView()
                        } label: {
                            settingsRow(title: "Politika e Privatësisë", icon: "chevron.right")
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 16)

                        NavigationLink {
                            TermsView()
                        } label: {
                            settingsRow(title: "Kushtet e Përdorimit", icon: "chevron.right")
                        }
                        .buttonStyle(.plain)
                    }
                    .cardContainer()

                    // Source count + analytics status
                    HStack(spacing: 8) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.brandEmerald)
                        Text("\(sourceCount.map(String.init) ?? "40") burime aktive")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.textSecondary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)

                    // Footer
                    VStack(spacing: 4) {
                        Text("VERSIONI \(Bundle.main.marketingVersion) (BUILD \(Bundle.main.buildNumber))")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.textSecondary.opacity(0.6))
                            .tracking(0.5)

                        Text("© 2026 Lajme Digital. Të gjitha të drejtat e rezervuara.")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.textSecondary.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .padding(.bottom, 28)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
            .toolbarBackground(Color.appBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Cilësimet")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.textPrimary)
                }
            }
            .task {
                await morningNotifications.refreshAuthorizationStatus()
                sourceCount = try? await APIService.shared.fetchSources().sources.count
            }
        }
    }

    // MARK: - Section & Rows

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(Color.textSecondary)
            .tracking(0.8)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
    }

    @ViewBuilder
    private func appearanceRow(
        title: String,
        subtitle: String,
        selected: Bool,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(selected ? Color.brandEmerald : Color.textSecondary)
                    .frame(width: 26)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.textSecondary)
                }

                Spacer()

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(selected ? Color.brandEmerald : Color.textSecondary.opacity(0.4))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func settingsRow(title: String, icon: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 16))
                .foregroundStyle(Color.textPrimary)
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

private extension View {
    func cardContainer() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                    .fill(Color.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: LajmeTheme.cardCornerRadius)
                            .stroke(Color.cardBorder, lineWidth: 1)
                    )
            )
            .padding(.horizontal, LajmeTheme.feedHorizontalPadding)
    }
}

// MARK: - Bundle version helpers

extension Bundle {
    var marketingVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    var buildNumber: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}
