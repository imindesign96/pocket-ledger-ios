import SwiftUI

struct SettingsView: View {
    @ObservedObject var lockController: AppLockController
    @ObservedObject var premiumStore: PremiumStore

    var body: some View {
        List {
            Section("Privacy") {
                LabeledContent("Credential storage", value: "Keychain")
                Button(lockController.isEnabled ? "Disable app lock" : "Enable Face ID / passcode") {
                    if lockController.isEnabled {
                        lockController.disable()
                    } else {
                        Task { await lockController.enable() }
                    }
                }
                if let error = lockController.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("PocketLedger Premium") {
                ForEach(PremiumFeature.allCases, id: \.self) { feature in
                    Label(feature.title, systemImage: "checkmark.circle")
                }
                Text(premiumStore.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !premiumStore.isPremium {
                    Button("Try Premium") {
                        Task { await premiumStore.purchase() }
                    }
                    Button("Restore Purchases") {
                        Task { await premiumStore.restore() }
                    }
                }
            }

            Section("Portfolio notes") {
                Text("Tokens are stored in Keychain. Financial content is hidden after backgrounding when app lock is enabled. StoreKit entitlement is derived from verified transactions, never UserDefaults.")
                    .font(.footnote)
            }
        }
        .navigationTitle("Settings")
    }
}

