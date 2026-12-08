#if os(iOS)
import CryptoKit
import Foundation
import Security

enum StorageProtectionError: Error, Equatable {
    case invalidIdentity
    case invalidFile
    case missingKey
    case existingKey
    case invalidKeyMaterial
    case keychain(OSStatus)
}

struct SyntheticPartition {
    enum Environment: String {
        case test = "syntheticTest"
        case preview = "syntheticPreview"
    }

    let identifier: String

    init(environment: Environment, account: String) throws {
        let prefix = "fixture-"
        guard account.hasPrefix(prefix) else { throw StorageProtectionError.invalidIdentity }
        let suffix = account.utf8.dropFirst(prefix.utf8.count)
        guard (1...64).contains(suffix.count), suffix.allSatisfy({
            (97...122).contains($0) || (48...57).contains($0) || $0 == 45
        }) else {
            throw StorageProtectionError.invalidIdentity
        }
        let input = Data("\(environment.rawValue)\u{0}\(account)".utf8)
        identifier = SHA256.hash(data: input).map { String(format: "%02x", $0) }.joined()
    }
}

struct VaultKeyMaterial {
    static let keySize = 32
    static let byteCount = keySize * 3

    let database: Data
    let originalMedia: Data
    let derivatives: Data

    init(bytes: Data) throws {
        guard bytes.count == Self.byteCount else { throw StorageProtectionError.invalidKeyMaterial }
        database = Data(bytes.prefix(Self.keySize))
        originalMedia = Data(bytes.dropFirst(Self.keySize).prefix(Self.keySize))
        derivatives = Data(bytes.suffix(Self.keySize))
    }
}

struct ProbeKeychain {
    func query(for partition: SyntheticPartition) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "app.snapara.local.storage-probe.v1",
            kSecAttrAccount as String: partition.identifier,
            kSecAttrSynchronizable as String: false
        ]
    }

    /// Call only during first provisioning of a new synthetic partition.
    func create(for partition: SyntheticPartition) throws -> VaultKeyMaterial {
        var bytes = Data(count: VaultKeyMaterial.byteCount)
        defer { bytes.resetBytes(in: 0..<bytes.count) }
        let generated = bytes.withUnsafeMutableBytes { buffer -> OSStatus in
            guard let address = buffer.baseAddress else { return errSecParam }
            return SecRandomCopyBytes(kSecRandomDefault, buffer.count, address)
        }
        guard generated == errSecSuccess else { throw StorageProtectionError.keychain(generated) }

        var item = query(for: partition)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        item[kSecValueData as String] = bytes
        let added = SecItemAdd(item as CFDictionary, nil)
        if added == errSecDuplicateItem { throw StorageProtectionError.existingKey }
        guard added == errSecSuccess else { throw StorageProtectionError.keychain(added) }
        return try VaultKeyMaterial(bytes: bytes)
    }

    /// Existing vaults must handle a missing key as a recovery result.
    func load(for partition: SyntheticPartition) throws -> VaultKeyMaterial {
        var lookup = query(for: partition)
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &result)
        if status == errSecItemNotFound { throw StorageProtectionError.missingKey }
        guard status == errSecSuccess else { throw StorageProtectionError.keychain(status) }
        guard var bytes = result as? Data else { throw StorageProtectionError.invalidKeyMaterial }
        defer { bytes.resetBytes(in: 0..<bytes.count) }
        return try VaultKeyMaterial(bytes: bytes)
    }
}

struct ProtectedProbeFiles {
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func partitionDirectory(for partition: SyntheticPartition) throws -> URL {
        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        let root = appSupport.appendingPathComponent("SnaparaPrivateStorageProbe", isDirectory: true)
        try prepareDirectory(root)
        let directory = root.appendingPathComponent(partition.identifier, isDirectory: true)
        try prepareDirectory(directory)
        return directory
    }

    // Use only on internal URLs. Writers must create new artifacts with complete file protection.
    func protectArtifact(_ artifact: URL, within partitionRoot: URL) throws {
        let parent = artifact.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL
        let root = partitionRoot.resolvingSymlinksInPath().standardizedFileURL
        guard parent.path == root.path || parent.path.hasPrefix(root.path + "/") else {
            throw StorageProtectionError.invalidFile
        }
        try applyProtection(artifact)
    }

    private func prepareDirectory(_ directory: URL) throws {
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(
                at: directory, withIntermediateDirectories: false,
                attributes: [.protectionKey: FileProtectionType.complete]
            )
        }
        let resource = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard resource.isDirectory == true, resource.isSymbolicLink == false else {
            throw StorageProtectionError.invalidFile
        }
        try applyProtection(directory)
    }

    private func applyProtection(_ artifact: URL) throws {
        let resource = try artifact.resourceValues(forKeys: [.isSymbolicLinkKey])
        guard resource.isSymbolicLink == false else { throw StorageProtectionError.invalidFile }
        try fileManager.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: artifact.path)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var resourceURL = artifact
        try resourceURL.setResourceValues(values)
    }
}
#endif
