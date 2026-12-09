#if os(iOS)
import Foundation
import LocalAuthentication

enum DeviceAuthenticationResult: Equatable {
    case authenticated
    case canceled
    case credentialRequired
    case unavailable
    case denied
}

/// A native prompt scoped to the isolated test package. A caller grants
/// foreground access only after checking its current account and lifecycle.
@MainActor
final class DeviceOwnerAuthentication {
    private var activeContext: LAContext?

    func authenticate(localizedReason: String) async -> DeviceAuthenticationResult {
        guard activeContext == nil else { return .canceled }
        let context = LAContext()
        var readinessError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &readinessError) else {
            return Self.result(for: readinessError)
        }

        activeContext = context
        defer {
            if activeContext === context { activeContext = nil }
            context.invalidate()
        }
        let result: DeviceAuthenticationResult = await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: localizedReason) { success, error in
                continuation.resume(returning: success ? .authenticated : Self.result(for: error))
            }
        }
        return activeContext === context ? result : .canceled
    }

    func invalidate() {
        let context = activeContext
        activeContext = nil
        context?.invalidate()
    }

    nonisolated static func result(for error: Error?) -> DeviceAuthenticationResult {
        switch (error as? LAError)?.code {
        case .passcodeNotSet: return .credentialRequired
        case .userCancel, .systemCancel, .appCancel, .invalidContext: return .canceled
        case .authenticationFailed: return .denied
        default: return .unavailable
        }
    }
}
#endif
