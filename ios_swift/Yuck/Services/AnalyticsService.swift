import Foundation
import PostHog
import StoreKit
import UIKit

@MainActor
final class AnalyticsService {
    static let shared = AnalyticsService()
    private var initialized = false

    func configure() {
        guard !initialized else { return }
        guard let apiKey = Bundle.main.object(forInfoDictionaryKey: "PostHogAPIKey") as? String,
              !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        let host = (Bundle.main.object(forInfoDictionaryKey: "PostHogHost") as? String) ?? "https://us.i.posthog.com"
        let config = PostHogConfig(apiKey: apiKey, host: host)
        config.captureApplicationLifecycleEvents = true
        config.captureScreenViews = false
        PostHogSDK.shared.setup(config)
        initialized = true
    }

    func track(_ event: String, props: [String: Any] = [:]) {
        guard initialized else { return }
        PostHogSDK.shared.capture(event, properties: props)
    }
}

/// Delight-gated App Store review requester:
/// Triggers native StoreKit review prompt ONLY after authentic positive user value
/// (e.g. checking off their first Better-Scans Upgrade OR a clean verdict after 2+ scans), max once per app version.
@MainActor
enum ReviewPromptManager {
    private static let lastPromptKey = "yuck_last_review_prompt_ts"
    private static let lastPromptVersionKey = "yuck_last_review_prompt_version"

    static func requestIfDelighted(completedUpgrades: Int, totalScans: Int) {
        let qualified = completedUpgrades >= 1 || totalScans >= 2
        guard qualified else { return }

        // At most once per app version (Apple also caps the system prompt at 3 per year).
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        guard UserDefaults.standard.string(forKey: lastPromptVersionKey) != version else { return }
        let now = Date().timeIntervalSince1970

        if let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
            if #available(iOS 18.0, *) {
                AppStore.requestReview(in: scene)
            } else {
                SKStoreReviewController.requestReview(in: scene)
            }
            UserDefaults.standard.set(now, forKey: lastPromptKey)
            UserDefaults.standard.set(version, forKey: lastPromptVersionKey)
            AnalyticsService.shared.track("app_review_prompted")
        }
    }
}
