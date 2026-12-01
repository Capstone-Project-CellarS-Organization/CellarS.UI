import Foundation
import Security
import Darwin

enum TrustedClock {
    private static let keychainService = "com.cellars.ui.trusted-clock"
    private static let keychainAccount = "server-anchor"
#if CELLARS_TESTING
    private static var testingAnchor: ClockAnchor?
#endif
    private static let timebase: mach_timebase_info_data_t = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return info
    }()

    static var continuousTime: TimeInterval {
        Double(mach_continuous_time()) * Double(timebase.numer) / Double(timebase.denom) / 1_000_000_000
    }

    static func now(
        uptime: TimeInterval = continuousTime,
        wallTime: Date = Date()
    ) -> Date? {
        guard let anchor = loadAnchor() else { return nil }
        let elapsed = uptime - anchor.uptime
        guard elapsed >= 0 else { return nil } // A reboot invalidates offline trust until the next API response.
        let wallElapsed = wallTime.timeIntervalSince1970 - anchor.wall
        guard abs(wallElapsed - elapsed) <= 30 else { return nil } // A changed device clock also requires resync.
        return Date(timeIntervalSince1970: anchor.server + elapsed)
    }

    static func synchronize(serverTime: Date) {
        let uptime = continuousTime
        if let current = now(uptime: uptime), serverTime <= current { return }
        saveAnchor(ClockAnchor(
            server: serverTime.timeIntervalSince1970,
            uptime: uptime,
            wall: Date().timeIntervalSince1970
        ))
    }

    static func synchronize(from response: URLResponse) {
        guard let http = response as? HTTPURLResponse,
              let milliseconds = http.value(forHTTPHeaderField: "X-Server-Time-Unix-Ms").flatMap(Double.init),
              milliseconds.isFinite else { return }
        synchronize(serverTime: Date(timeIntervalSince1970: milliseconds / 1_000))
    }

    static func clearForTesting() {
#if CELLARS_TESTING
        testingAnchor = nil
#endif
        SecItemDelete([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ] as CFDictionary)
    }

    private struct ClockAnchor: Codable {
        let server: TimeInterval
        let uptime: TimeInterval
        let wall: TimeInterval
    }

    private static func loadAnchor() -> ClockAnchor? {
#if CELLARS_TESTING
        return testingAnchor
#else
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(ClockAnchor.self, from: data)
#endif
    }

    private static func saveAnchor(_ anchor: ClockAnchor) {
#if CELLARS_TESTING
        testingAnchor = anchor
#else
        guard let data = try? JSONEncoder().encode(anchor) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(addQuery as CFDictionary, nil)
        }
#endif
    }
}
