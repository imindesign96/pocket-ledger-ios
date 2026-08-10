import SwiftUI

struct AppLockedView: View {
    @ObservedObject var controller: AppLockController

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 64))
                .foregroundStyle(.indigo)
            Text("PocketLedger is locked")
                .font(.title2.bold())
            Text("Your expense data is hidden while the app is inactive.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Unlock") {
                Task { await controller.unlockIfNeeded() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            if let error = controller.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .padding(32)
    }
}

