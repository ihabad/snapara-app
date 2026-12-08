#if os(iOS)
import Foundation
import Security
import XCTest
@testable import SnaparaPrivateStorageFoundation

final class StorageProtectionTests: XCTestCase {
    func testKeychainPartitionAndNoImplicitKeyReplacement() throws {
        let account = "fixture-\(UUID().uuidString.lowercased())"
        let first = try SyntheticPartition(environment: .test, account: account)
        let second = try SyntheticPartition(environment: .preview, account: account)
        let keychain = ProbeKeychain()
        defer { _ = SecItemDelete(keychain.query(for: first) as CFDictionary) }

        XCTAssertNotEqual(first.identifier, second.identifier)
        XCTAssertThrowsError(try keychain.load(for: first)) {
            XCTAssertEqual($0 as? StorageProtectionError, .missingKey)
        }
        let keys = try keychain.create(for: first)
        XCTAssertEqual(keys.database.count, 32)
        XCTAssertNotEqual(keys.database, keys.originalMedia)
        XCTAssertNotEqual(keys.originalMedia, keys.derivatives)
        XCTAssertEqual(try keychain.load(for: first).originalMedia, keys.originalMedia)
        XCTAssertThrowsError(try keychain.create(for: first)) {
            XCTAssertEqual($0 as? StorageProtectionError, .existingKey)
        }
        XCTAssertThrowsError(try keychain.load(for: second)) {
            XCTAssertEqual($0 as? StorageProtectionError, .missingKey)
        }
        XCTAssertThrowsError(try SyntheticPartition(environment: .test, account: "real-user"))
    }

    func testProtectedPartitionAndArtifactAttributes() throws {
        let partition = try SyntheticPartition(
            environment: .test, account: "fixture-\(UUID().uuidString.lowercased())"
        )
        let files = ProtectedProbeFiles()
        let root = try files.partitionDirectory(for: partition)
        defer { try? FileManager.default.removeItem(at: root) }
        let artifact = root.appendingPathComponent("fixture-catalog-sidecar")
        try Data().write(to: artifact, options: [.completeFileProtection, .withoutOverwriting])
        try files.protectArtifact(artifact, within: root)
        for target in [root, artifact] {
            let freshURL = URL(fileURLWithPath: target.path)
            XCTAssertEqual(try freshURL.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
            let attributes = try FileManager.default.attributesOfItem(atPath: target.path)
            let value = attributes[.protectionKey]
            let protection = (value as? FileProtectionType)?.rawValue ?? value as? String
            XCTAssertEqual(protection, FileProtectionType.complete.rawValue)
        }
        XCTAssertThrowsError(try files.protectArtifact(root.deletingLastPathComponent(), within: root))
    }
}
#endif
