import Security
import XCTest

@testable import OpenPocketCine

final class CameraWifiKeychainTests: XCTestCase {
    private let camera = UUID()
    private let advertisedName = "Test camera"
    private let ssid = "Test network"
    private let store = Store()

    func testFirstSaveAndReplacementAreAvailableByCameraAndBothAliases() {
        for password in ["first", "replacement"] {
            XCTAssertEqual(save(password), .saved)
            let expected = CameraWifiKeychain.Creds(ssid: ssid, password: password)
            XCTAssertEqual(load(id: camera), expected)
            XCTAssertEqual(load(name: advertisedName), expected)
            XCTAssertEqual(load(ssid: ssid), expected)
        }
    }

    func testFailedUpdatePreservesTheLastCredentialsAndBothAliases() {
        XCTAssertEqual(save("first"), .saved)
        let account = "id.\(camera.uuidString)"
        // A camera saved by an earlier release can already have a different primary SSID.
        store.values[account] = Data(#"{"ssid":"Old network","password":"old"}"#.utf8)
        store.updateFailures[account] = errSecInteractionNotAllowed

        XCTAssertEqual(save("replacement"), .failed(errSecInteractionNotAllowed))
        XCTAssertEqual(load(id: camera), .init(ssid: "Old network", password: "old"))
        XCTAssertEqual(load(name: advertisedName)?.password, "first")
        XCTAssertEqual(load(ssid: ssid)?.password, "first")
    }

    func testFailedInsertLeavesExistingAliasesAlone() {
        XCTAssertEqual(save("first"), .saved)
        let newID = UUID()
        store.addFailures["id.\(newID.uuidString)"] = errSecDuplicateItem

        XCTAssertEqual(save("replacement", id: newID), .failed(errSecDuplicateItem))
        XCTAssertNil(load(id: newID))
        XCTAssertEqual(load(name: advertisedName)?.password, "first")
        XCTAssertEqual(load(ssid: ssid)?.password, "first")
    }

    func testFailedAliasKeepsItsOldValueAndCameraIDWinsUntilNextSave() {
        XCTAssertEqual(save("first"), .saved)
        store.updateFailures["name.\(advertisedName)"] = errSecNotAvailable

        XCTAssertEqual(save("replacement"), .savedWithAliasFailure(errSecNotAvailable))
        XCTAssertEqual(load(id: camera, name: advertisedName, ssid: ssid)?.password, "replacement")
        XCTAssertEqual(load(name: advertisedName)?.password, "first")
        XCTAssertEqual(load(ssid: ssid)?.password, "replacement")

        store.updateFailures.removeAll()
        XCTAssertEqual(save("replacement"), .saved)
        XCTAssertEqual(load(name: advertisedName)?.password, "replacement")
    }

    func testUnreadableReplacementCannotOverwriteWorkingCredentials() {
        XCTAssertEqual(save("first"), .saved)
        XCTAssertEqual(save(""), .failed(errSecParam))
        XCTAssertEqual(save("replacement", ssid: ""), .failed(errSecParam))
        XCTAssertEqual(load(id: camera)?.password, "first")
    }

    private func save(_ password: String, id: UUID? = nil, ssid: String? = nil)
        -> CameraWifiKeychain.SaveResult
    {
        CameraWifiKeychain.save(
            cameraId: id ?? camera, advertisedName: advertisedName, ssid: ssid ?? self.ssid,
            password: password, items: store.items)
    }

    private func load(id: UUID? = nil, name: String? = nil, ssid: String? = nil)
        -> CameraWifiKeychain.Creds?
    {
        CameraWifiKeychain.load(
            cameraId: id, advertisedName: name, lastSSID: ssid, items: store.items)
    }

    /// Simulate Keychain failures without touching the device's credentials.
    private final class Store {
        var updateFailures: [String: OSStatus] = [:]
        var addFailures: [String: OSStatus] = [:]
        var values: [String: Data] = [:]

        var items: CameraWifiKeychain.Items {
            CameraWifiKeychain.Items(
                update: { query, attributes in
                    let key = query[kSecAttrAccount as String] as! String
                    if let failure = self.updateFailures[key] { return failure }
                    guard self.values[key] != nil else { return errSecItemNotFound }
                    self.values[key] = attributes[kSecValueData as String] as? Data
                    return errSecSuccess
                },
                add: { attributes in
                    let key = attributes[kSecAttrAccount as String] as! String
                    if let failure = self.addFailures[key] { return failure }
                    guard self.values[key] == nil else { return errSecDuplicateItem }
                    self.values[key] = attributes[kSecValueData as String] as? Data
                    return errSecSuccess
                },
                read: { query in self.values[query[kSecAttrAccount as String] as! String] }
            )
        }
    }
}
