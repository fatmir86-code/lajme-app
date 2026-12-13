import Foundation
import UserNotifications

/// Manages local daily morning-briefing reminders via UNUserNotificationCenter.
/// On first launch, silently enables iOS `.provisional` quiet notifications at 08:00 (no popup).
/// Users can upgrade to full banner/sound alerts via the in-feed card or Settings.
@MainActor
@Observable
final class MorningNotificationService {
    static let shared = MorningNotificationService()

    static let notificationID = "lajme.morning.briefing"
    static let presetHours: [Int] = [7, 8, 9, 12, 19]

    private enum Keys {
        static let enabled = "morningBriefingEnabled"
        static let hour = "morningBriefingHour"
        static let minute = "morningBriefingMinute"
        static let userDisabled = "morningBriefingUserDisabled"
    }

    var isEnabled: Bool
    var hour: Int
    var minute: Int
    var authorizationStatus: UNAuthorizationStatus = .notDetermined

    /// True when the user does not yet have full alert/banner notifications (e.g. still provisional or undetermined).
    var needsFullUpgrade: Bool {
        authorizationStatus != .authorized
    }

    private init() {
        let defaults = UserDefaults.standard
        self.isEnabled = defaults.bool(forKey: Keys.enabled)
        if defaults.object(forKey: Keys.hour) != nil {
            self.hour = defaults.integer(forKey: Keys.hour)
        } else {
            self.hour = 8
        }
        self.minute = defaults.integer(forKey: Keys.minute)
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
        if settings.authorizationStatus == .denied && isEnabled {
            isEnabled = false
            UserDefaults.standard.set(false, forKey: Keys.enabled)
        }
    }

    /// Silently enables quiet `.provisional` 08:00 morning notifications on first launch
    /// without showing a permission popup, unless the user explicitly disabled notifications.
    func setupProvisionalDefaultIfNeeded() async {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Keys.userDisabled) else {
            await refreshAuthorizationStatus()
            return
        }

        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus

        guard settings.authorizationStatus == .notDetermined else { return }

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge, .provisional])) ?? false
        let refreshed = await center.notificationSettings()
        authorizationStatus = refreshed.authorizationStatus

        guard granted else { return }

        await schedule(hour: self.hour, minute: self.minute)
    }

    /// Requests full alert/sound/badge permission (promoting from `.provisional` or `.notDetermined`)
    /// and schedules the daily recurring local notification.
    @discardableResult
    func enable(hour: Int? = nil, minute: Int = 0) async -> Bool {
        let targetHour = hour ?? self.hour
        let center = UNUserNotificationCenter.current()

        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus

        let granted: Bool
        switch settings.authorizationStatus {
        case .authorized, .ephemeral:
            granted = true
        case .notDetermined, .provisional:
            // Request full alerts (no .provisional) so iOS shows the upgrade dialog
            granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            let refreshed = await center.notificationSettings()
            authorizationStatus = refreshed.authorizationStatus
        case .denied:
            granted = false
        @unknown default:
            granted = false
        }

        guard granted else {
            isEnabled = false
            UserDefaults.standard.set(false, forKey: Keys.enabled)
            return false
        }

        UserDefaults.standard.set(false, forKey: Keys.userDisabled)
        await schedule(hour: targetHour, minute: minute)
        return true
    }

    func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        isEnabled = false
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: Keys.enabled)
        defaults.set(true, forKey: Keys.userDisabled)
    }

    private func schedule(hour targetHour: Int, minute targetMinute: Int) async {
        self.hour = targetHour
        self.minute = targetMinute
        self.isEnabled = true

        let defaults = UserDefaults.standard
        defaults.set(true, forKey: Keys.enabled)
        defaults.set(targetHour, forKey: Keys.hour)
        defaults.set(targetMinute, forKey: Keys.minute)

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])

        let content = UNMutableNotificationContent()
        content.title = "☀️ Lajmet e mëngjesit"
        content.body = "Shiko kryelajmet e ditës nga Kosova, Shqipëria dhe rajoni në 60 sekonda."
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = targetHour
        dateComponents.minute = targetMinute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger)

        try? await center.add(request)
    }

    static func formattedTime(hour: Int, minute: Int = 0) -> String {
        String(format: "%02d:%02d", hour, minute)
    }
}
