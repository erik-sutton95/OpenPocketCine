import Foundation
import OpenPocketViewCore
import Security

/// SoftAP SSID + password on this phone only. GetSSID after a Mimo session often
/// returns a 1-byte `0xE4`, so reconnect cannot rely on BLE for the key.
enum CameraWifiKeychain {
    struct Creds: Codable, Equatable {
        var ssid: String
        var password: String
    }

    enum SaveResult: Equatable {
        case saved
        case failed(OSStatus)
        case savedWithAliasFailure(OSStatus)
    }

    /// Keep the Security calls replaceable per operation for deterministic failure tests.
    struct Items {
        var update: ([String: Any], [String: Any]) -> OSStatus = {
            SecItemUpdate($0 as CFDictionary, $1 as CFDictionary)
        }
        var add: ([String: Any]) -> OSStatus = { SecItemAdd($0 as CFDictionary, nil) }
        var read: ([String: Any]) -> Data? = { query in
            var value: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &value) == errSecSuccess else {
                return nil
            }
            return value as? Data
        }
    }

    private static let service = "com.opencapture.openpocketcine.wifi"

    @discardableResult
    static func save(
        cameraId: UUID, advertisedName: String, ssid: String, password: String,
        items: Items = Items()
    ) -> SaveResult {
        let creds = Creds(ssid: ssid, password: password)
        guard !ssid.isEmpty, !password.isEmpty, let data = try? JSONEncoder().encode(creds) else {
            return .failed(errSecParam)
        }
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]

        func write(_ account: String) -> OSStatus {
            let query = query(for: account)
            let status = items.update(query, attributes)
            guard status == errSecItemNotFound else { return status }
            return items.add(query.merging(attributes) { _, new in new })
        }

        // The camera ID is authoritative. Refresh both fallback keys only after it commits.
        let primary = write(account(id: cameraId))
        guard primary == errSecSuccess else { return .failed(primary) }
        let nameStatus =
            FoundCameraIdentity.isGenericName(advertisedName)
            ? errSecSuccess : write(account(name: advertisedName))
        let ssidStatus = write(account(ssid: ssid))
        if nameStatus != errSecSuccess { return .savedWithAliasFailure(nameStatus) }
        if ssidStatus != errSecSuccess { return .savedWithAliasFailure(ssidStatus) }
        return .saved
    }

    static func load(
        cameraId: UUID?, advertisedName: String?, lastSSID: String?, items: Items = Items()
    ) -> Creds? {
        func read(_ account: String) -> Creds? {
            var query = query(for: account)
            query[kSecReturnData as String] = true
            query[kSecMatchLimit as String] = kSecMatchLimitOne
            guard let data = items.read(query),
                let creds = try? JSONDecoder().decode(Creds.self, from: data),
                !creds.ssid.isEmpty, !creds.password.isEmpty
            else { return nil }
            return creds
        }

        if let cameraId, let creds = read(account(id: cameraId)) { return creds }
        // Every body can advertise as "DJI camera". Never share that key.
        if let advertisedName, !FoundCameraIdentity.isGenericName(advertisedName),
            let creds = read(account(name: advertisedName))
        {
            return creds
        }
        if let lastSSID, !lastSSID.isEmpty { return read(account(ssid: lastSSID)) }
        return nil
    }

    static func delete(cameraId: UUID, advertisedName: String?, lastSSID: String?) {
        remove(account(id: cameraId))
        if let advertisedName, !advertisedName.isEmpty { remove(account(name: advertisedName)) }
        if let lastSSID, !lastSSID.isEmpty { remove(account(ssid: lastSSID)) }
    }

    private static func account(id: UUID) -> String { "id.\(id.uuidString)" }
    private static func account(name: String) -> String { "name.\(name)" }
    private static func account(ssid: String) -> String { "ssid.\(ssid)" }

    private static func query(for account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    private static func remove(_ account: String) {
        SecItemDelete(query(for: account) as CFDictionary)
    }
}
