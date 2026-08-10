import Foundation
import LocalAuthentication

@MainActor
final class AppLockController: ObservableObject {
    @Published private(set) var isUnlocked: Bool
    @Published private(set) var errorMessage: String?

    private let defaults: UserDefaults
    private let enabledKey = "security.biometricLockEnabled"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isUnlocked = !defaults.bool(forKey: enabledKey)
    }

    var isEnabled: Bool {
        defaults.bool(forKey: enabledKey)
    }

    func enable() async {
        guard await authenticate(reason: "Enable biometric protection for financial data") else {
            return
        }
        defaults.set(true, forKey: enabledKey)
        isUnlocked = true
    }

    func disable() {
        defaults.set(false, forKey: enabledKey)
        isUnlocked = true
        errorMessage = nil
    }

    func unlockIfNeeded() async {
        guard isEnabled, !isUnlocked else { return }
        isUnlocked = await authenticate(reason: "Unlock PocketLedger")
    }

    func lockForBackground() {
        if isEnabled {
            isUnlocked = false
        }
    }

    private func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            errorMessage = error?.localizedDescription ?? "Authentication is unavailable."
            return false
        }

        do {
            let result = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: reason
            )
            errorMessage = nil
            return result
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

