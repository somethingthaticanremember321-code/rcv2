import Foundation
import Security

protocol QuotaBackingStore: Sendable {
    func readInt(forKey key: String) -> Int?
    func writeInt(_ value: Int, forKey key: String)
    func readStrings(forKey key: String) -> [String]
    func writeStrings(_ values: [String], forKey key: String)
}

final class KeychainAndDefaultsQuotaStore: QuotaBackingStore, @unchecked Sendable {
    private let defaults = UserDefaults.standard
    private let service = "com.zyad.yuck.quota"
    private let lock = NSLock()

    func readInt(forKey key: String) -> Int? {
        lock.lock()
        defer { lock.unlock() }
        let kcVal = readKeychainString(account: key).flatMap { Int($0) }
        let udVal = defaults.object(forKey: key) as? Int
        if let kcVal, let udVal { return max(kcVal, udVal) }
        return kcVal ?? udVal
    }

    func writeInt(_ value: Int, forKey key: String) {
        lock.lock()
        defer { lock.unlock() }
        defaults.set(value, forKey: key)
        writeKeychainString("\(value)", account: key)
    }

    func readStrings(forKey key: String) -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return defaults.stringArray(forKey: key) ?? []
    }

    func writeStrings(_ values: [String], forKey key: String) {
        lock.lock()
        defer { lock.unlock() }
        defaults.set(values, forKey: key)
    }

    private func readKeychainString(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func writeKeychainString(_ value: String, account: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let attrs: [String: Any] = [kSecValueData as String: data]
        if SecItemUpdate(query as CFDictionary, attrs as CFDictionary) == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }
}

final class InMemoryQuotaBackingStore: QuotaBackingStore, @unchecked Sendable {
    private var ints: [String: Int] = [:]
    private var arrays: [String: [String]] = [:]
    private let lock = NSLock()

    func readInt(forKey key: String) -> Int? {
        lock.lock(); defer { lock.unlock() }
        return ints[key]
    }
    func writeInt(_ value: Int, forKey key: String) {
        lock.lock(); defer { lock.unlock() }
        ints[key] = value
    }
    func readStrings(forKey key: String) -> [String] {
        lock.lock(); defer { lock.unlock() }
        return arrays[key] ?? []
    }
    func writeStrings(_ values: [String], forKey key: String) {
        lock.lock(); defer { lock.unlock() }
        arrays[key] = values
    }
}

/// 100% Ad-Free Free-Trial Scan Quota Manager:
/// - New users get 5 free all-time scans with zero ads.
/// - Re-scanning an already unlocked barcode/item never consumes another credit.
/// - Monotonic Keychain + UserDefaults sync prevents trivial state reset while respecting Pro users.
final class UsageQuotaService: @unchecked Sendable {
    static let freeInitialScans = 5
    private static let usedCountKey = "yuck_swift_all_time_scans_used"
    private static let unlockedIdsKey = "yuck_swift_unlocked_product_ids"

    private let store: QuotaBackingStore

    init(store: QuotaBackingStore = KeychainAndDefaultsQuotaStore()) {
        self.store = store
    }

    var scansUsed: Int {
        max(0, min(Self.freeInitialScans, store.readInt(forKey: Self.usedCountKey) ?? 0))
    }

    func remainingFreeScans(isPro: Bool) -> Int {
        if isPro { return 999 }
        return max(0, Self.freeInitialScans - scansUsed)
    }

    func canPerformScan(identifier: String?, isPro: Bool) -> Bool {
        if isPro { return true }
        if let cleanId = normalized(identifier), isUnlocked(cleanId) {
            return true
        }
        return remainingFreeScans(isPro: false) > 0
    }

    @discardableResult
    func consumeScanIfNeeded(identifier: String?, isPro: Bool) -> Bool {
        if isPro { return true }
        if let cleanId = normalized(identifier) {
            if isUnlocked(cleanId) {
                return true
            }
            guard remainingFreeScans(isPro: false) > 0 else { return false }
            store.writeInt(scansUsed + 1, forKey: Self.usedCountKey)
            var current = store.readStrings(forKey: Self.unlockedIdsKey)
            current.append(cleanId)
            store.writeStrings(current, forKey: Self.unlockedIdsKey)
            return true
        }
        guard remainingFreeScans(isPro: false) > 0 else { return false }
        store.writeInt(scansUsed + 1, forKey: Self.usedCountKey)
        return true
    }

    private func isUnlocked(_ normalizedId: String) -> Bool {
        store.readStrings(forKey: Self.unlockedIdsKey).contains(normalizedId)
    }

    private func normalized(_ identifier: String?) -> String? {
        guard let raw = identifier?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !raw.isEmpty else { return nil }
        return raw
    }
}
