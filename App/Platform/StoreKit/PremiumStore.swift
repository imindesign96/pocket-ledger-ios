import Foundation
import StoreKit

enum PremiumFeature: String, CaseIterable {
    case unlimitedScans
    case exportReports
    case multipleBudgets

    var title: String {
        switch self {
        case .unlimitedScans: "Unlimited receipt scans"
        case .exportReports: "PDF and CSV reports"
        case .multipleBudgets: "Multiple budgets"
        }
    }
}

@MainActor
final class PremiumStore: ObservableObject {
    static let monthlyProductID = "com.imindesign96.PocketLedger.premium.monthly"

    @Published private(set) var product: Product?
    @Published private(set) var isPremium = false
    @Published private(set) var statusMessage = "Checking StoreKit…"

    private var transactionTask: Task<Void, Never>?

    init() {
        transactionTask = Task { [weak self] in
            await self?.observeTransactions()
        }
        Task { await refresh() }
    }

    deinit {
        transactionTask?.cancel()
    }

    func refresh() async {
        do {
            product = try await Product.products(for: [Self.monthlyProductID]).first
            await updateEntitlement()
            if product == nil {
                statusMessage = "Add a StoreKit configuration or App Store product to test Premium."
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func purchase() async {
        guard let product else {
            statusMessage = "Premium product is unavailable in this environment."
            return
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try verified(verification)
                await transaction.finish()
                await updateEntitlement()
            case .pending:
                statusMessage = "Purchase is pending approval."
            case .userCancelled:
                statusMessage = "Purchase cancelled."
            @unknown default:
                statusMessage = "Unknown StoreKit result."
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
            await updateEntitlement()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func observeTransactions() async {
        for await result in Transaction.updates {
            guard let transaction = try? verified(result) else { continue }
            await transaction.finish()
            await updateEntitlement()
        }
    }

    private func updateEntitlement() async {
        var premium = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? verified(result) else { continue }
            if transaction.productID == Self.monthlyProductID,
               transaction.revocationDate == nil {
                premium = true
            }
        }
        isPremium = premium
        statusMessage = premium ? "Premium active" : "Free plan"
    }

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value): value
        case .unverified: throw StoreKitError.notEntitled
        }
    }
}

