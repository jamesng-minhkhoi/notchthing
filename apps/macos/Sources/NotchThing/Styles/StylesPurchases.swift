#if APPSTORE
import AppKit
import Observation
import StoreKit

/// In the App Store edition styles are bought from Apple, one at a time or all together. Purchases belong to the
/// Apple Account, so there is nothing to type in and nothing to keep on this Mac.
typealias StylesLicense = StylesPurchases

/// One thing on sale. The product IDs are permanent once they exist in App Store Connect.
nonisolated enum StylesProduct {
    static let prefix = "com.notchthing.app.styles."
    static let all = prefix + "all"
    /// Product IDs may only hold letters, numbers, periods and underscores.
    static func id(for styleID: String) -> String { prefix + styleID.replacingOccurrences(of: "-", with: "_") }
}

@Observable
final class StylesPurchases {
    enum Problem: Equatable { case unreachable, pending, notVerified, nothingToRestore }

    private(set) var owned: Set<String> = [] { didSet { if owned != oldValue { onChange?() } } }
    /// Prices as the App Store words them for this person's country.
    private(set) var prices: [String: String] = [:]
    private(set) var problem: Problem?
    private(set) var isWorking = false
    let isForSale: Bool

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let store: StylesStorefront
    @ObservationIgnored nonisolated(unsafe) private var listener: Task<Void, Never>?

    init(isForSale: Bool = StylesPurchases.shipsStyles, store: StylesStorefront = .current, owned: Set<String> = []) {
        self.isForSale = isForSale
        self.owned = owned
        self.store = store
    }

    deinit { listener?.cancel() }

    private static var shipsStyles: Bool {
        StyleStore.readyMadeDirectory.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }

    var isUnlocked: Bool { owned.contains(StylesProduct.all) }

    /// Styles people made themselves come with All styles.
    func owns(_ styleID: String, isCustom: Bool) -> Bool {
        isUnlocked || (!isCustom && owned.contains(StylesProduct.id(for: styleID)))
    }

    /// Called at launch: reads what is owned, then keeps listening, since approvals and refunds arrive on their own.
    func refresh() async {
        if listener == nil {
            let changes = store.changes()
            listener = Task { [weak self] in
                for await _ in changes {
                    guard let self else { return }
                    self.owned = await self.store.owned()
                    if self.problem == .pending { self.problem = nil }
                }
            }
        }
        owned = await store.owned()
    }

    func loadPrices(for styleIDs: [String]) async {
        do {
            prices = try await store.prices([StylesProduct.all] + styleIDs.map(StylesProduct.id))
            if prices.isEmpty { problem = .unreachable } else if problem == .unreachable { problem = nil }
        } catch {
            problem = .unreachable
        }
    }

    /// True once the product is owned.
    func buy(_ product: String) async -> Bool {
        guard !isWorking else { return false }
        isWorking = true
        problem = nil
        defer { isWorking = false }
        do {
            switch try await store.buy(product) {
            case .bought:
                let now = await store.owned()
                owned = now.union([product])
            case .pending: problem = .pending
            case .notVerified: problem = .notVerified
            case .cancelled: break
            }
        } catch {
            problem = .unreachable
        }
        return owned.contains(product)
    }

    func restore() async {
        guard !isWorking else { return }
        isWorking = true
        problem = nil
        defer { isWorking = false }
        do {
            try await store.restore()
            owned = await store.owned()
            if owned.isEmpty { problem = .nothingToRestore }
        } catch StoreKitError.userCancelled {
            return
        } catch {
            problem = .unreachable
        }
    }
}

/// The few things asked of the App Store, so tests can stand in for it.
struct StylesStorefront {
    enum Outcome { case bought, pending, cancelled, notVerified }

    var prices: ([String]) async throws -> [String: String]
    var buy: (String) async throws -> Outcome
    var owned: () async -> Set<String>
    var restore: () async throws -> Void
    var changes: () -> AsyncStream<Void>

    static var current: StylesStorefront {
        #if TESTSHOP
        .pretend()
        #else
        .appStore
        #endif
    }

    static let appStore = StylesStorefront(
        prices: { ids in
            let products = try await Product.products(for: ids)
            return Dictionary(products.map { ($0.id, $0.displayPrice) }) { first, _ in first }
        },
        buy: { id in
            guard let product = try await Product.products(for: [id]).first else { throw StoreKitError.notAvailableInStorefront }
            let result: Product.PurchaseResult
            let window = await MainActor.run { NSApp.keyWindow }
            if #available(macOS 15.2, *), let window {
                result = try await product.purchase(confirmIn: window)
            } else {
                result = try await product.purchase()
            }
            switch result {
            case .success(.verified(let transaction)):
                await transaction.finish()
                return .bought
            case .success(.unverified): return .notVerified
            case .pending: return .pending
            case .userCancelled: return .cancelled
            @unknown default: return .cancelled
            }
        },
        owned: {
            var ids: Set<String> = []
            for await entitlement in Transaction.currentEntitlements {
                if case .verified(let transaction) = entitlement, transaction.revocationDate == nil { ids.insert(transaction.productID) }
            }
            return ids
        },
        restore: { try await AppStore.sync() },
        changes: {
            AsyncStream { continuation in
                let task = Task {
                    for await update in Transaction.updates {
                        if case .verified(let transaction) = update { await transaction.finish() }
                        continuation.yield()
                    }
                    continuation.finish()
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }
    )

    #if TESTSHOP
    /// For the test app only: buys nothing and charges nothing, and remembers it until the app quits.
    static func pretend() -> StylesStorefront {
        final class Till { var ids: Set<String> = [] }
        let till = Till()
        NSLog("NotchThing test shop: nothing is charged") // appstore.sh looks for this text in the program.
        return StylesStorefront(
            prices: { ids in Dictionary(uniqueKeysWithValues: ids.map { ($0, $0 == StylesProduct.all ? "$8.99" : "$2.99") }) },
            buy: { id in
                try await Task.sleep(for: .seconds(0.6))
                till.ids.insert(id)
                return .bought
            },
            owned: { till.ids }, restore: {}, changes: { AsyncStream { $0.finish() } }
        )
    }
    #endif
}
#endif
