import ActivityKit
import Foundation

@MainActor
final class ShoppingSessionManager: ObservableObject {
    @Published private(set) var currentTotalMinor = 0
    @Published private(set) var itemCount = 0
    @Published private(set) var isActive = false
    @Published private(set) var errorMessage: String?

    let budgetMinor = 10_000
    private var activity: Activity<ShoppingSessionAttributes>?
    private let simulatesActivity: Bool

    init(simulatesActivity: Bool = false) {
        self.simulatesActivity = simulatesActivity
    }

    func start() async {
        if simulatesActivity {
            currentTotalMinor = 0
            itemCount = 0
            isActive = true
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            errorMessage = "Live Activities are disabled on this device."
            return
        }
        currentTotalMinor = 0
        itemCount = 0
        let attributes = ShoppingSessionAttributes(
            budgetMinor: budgetMinor,
            currencyCode: "JPY"
        )
        let state = ShoppingSessionAttributes.ContentState(
            currentTotalMinor: 0,
            itemCount: 0,
            isComplete: false
        )
        do {
            activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil)
            )
            isActive = true
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func add(amountMinor: Int) async {
        guard isActive else { return }
        currentTotalMinor += amountMinor
        itemCount += 1
        await update(isComplete: false)
    }

    func end() async {
        guard isActive else { return }
        if simulatesActivity {
            isActive = false
            return
        }
        let state = contentState(isComplete: true)
        await activity?.end(
            ActivityContent(state: state, staleDate: nil),
            dismissalPolicy: .after(Date().addingTimeInterval(60))
        )
        isActive = false
        activity = nil
    }

    private func update(isComplete: Bool) async {
        await activity?.update(
            ActivityContent(state: contentState(isComplete: isComplete), staleDate: nil)
        )
    }

    private func contentState(isComplete: Bool) -> ShoppingSessionAttributes.ContentState {
        ShoppingSessionAttributes.ContentState(
            currentTotalMinor: currentTotalMinor,
            itemCount: itemCount,
            isComplete: isComplete
        )
    }
}
