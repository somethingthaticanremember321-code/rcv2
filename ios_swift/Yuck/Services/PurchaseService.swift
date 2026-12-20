import Foundation
import RevenueCat
import Observation

@MainActor
@Observable
final class PurchaseService: NSObject, PurchasesDelegate {
    static let shared = PurchaseService()
    static let entitlementID = "pro"
    static let annualProductID = "yuck_pro_annual"
    static let monthlyProductID = "yuck_pro_monthly"

    private(set) var isPro: Bool = false
    private(set) var currentOffering: Offering?
    private(set) var isLoading: Bool = false
    private(set) var lastError: String?

    private var isConfigured = false

    func configureIfNeeded() {
        guard !isConfigured else { return }
        guard let apiKey = Bundle.main.object(forInfoDictionaryKey: "YuckRevenueCatAPIKey") as? String else {
            return
        }
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("appl_") else { return }

        #if DEBUG
        Purchases.logLevel = .debug
        #else
        Purchases.logLevel = .warn
        #endif

        Purchases.configure(withAPIKey: trimmed)
        Purchases.shared.delegate = self
        // Send the Apple Ads (AdServices) attribution token so RevenueCat can tie
        // revenue back to the Apple Ads campaign and keyword that drove the install.
        Purchases.shared.attribution.enableAdServicesAttributionTokenCollection()
        isConfigured = true

        Task {
            await refreshCustomerAndOfferings()
        }
    }

    func refreshCustomerAndOfferings() async {
        guard isConfigured else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let info = try await Purchases.shared.customerInfo()
            isPro = info.entitlements.active.isEmpty == false || info.entitlements[Self.entitlementID]?.isActive == true
            let offerings = try await Purchases.shared.offerings()
            currentOffering = offerings.current
        } catch {
            lastError = error.localizedDescription
        }
    }

    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        let active = !customerInfo.entitlements.active.isEmpty || customerInfo.entitlements[Self.entitlementID]?.isActive == true
        Task { @MainActor in
            self.isPro = active
        }
    }

    func purchase(package: Package) async -> Bool {
        guard isConfigured else {
            lastError = "Subscriptions are unavailable in offline preview."
            return false
        }
        isLoading = true
        lastError = nil
        defer { isLoading = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled { return false }
            let active = !result.customerInfo.entitlements.active.isEmpty || result.customerInfo.entitlements[Self.entitlementID]?.isActive == true
            isPro = active
            if active {
                AnalyticsService.shared.track("trial_or_pro_started", props: [
                    "product_id": package.storeProduct.productIdentifier
                ])
            }
            return active
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    func restorePurchases() async -> Bool {
        guard isConfigured else { return false }
        isLoading = true
        lastError = nil
        defer { isLoading = false }
        do {
            let info = try await Purchases.shared.restorePurchases()
            let active = !info.entitlements.active.isEmpty || info.entitlements[Self.entitlementID]?.isActive == true
            isPro = active
            return active
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }
}
