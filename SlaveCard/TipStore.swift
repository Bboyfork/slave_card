//
//  TipStore.swift
//  SlaveCard
//
//  打赏（消耗型内购）管理。使用 StoreKit 2。
//  注意：这里的 productIDs 必须和 App Store Connect 里创建的内购商品 ID 完全一致。
//

import StoreKit
import Observation

@MainActor
@Observable
final class TipStore {

    /// 打赏商品 ID —— 必须和 App Store Connect 后台创建的一致，顺序无所谓（界面会按价格排序）
    static let productIDs = [
        "bboyfork.SlaveCard.tip6",   // ¥6  稀有打赏
        "bboyfork.SlaveCard.tip18",  // ¥18 史诗打赏
        "bboyfork.SlaveCard.tip38",  // ¥38 传说打赏
    ]

    /// 从商店加载到的商品，已按价格升序排好
    private(set) var products: [Product] = []
    /// 是否正在加载商品列表
    private(set) var isLoading = false
    /// 当前购买流程的状态，供界面响应
    var purchaseState: PurchaseState = .idle

    enum PurchaseState: Equatable {
        case idle
        case purchasing
        case success
        case failed(String)
    }

    private var updatesTask: Task<Void, Never>?

    init() {
        // 监听在 App 之外完成 / 中断后恢复的交易（例如「家人共享审批」），避免卡单。
        // 该监听跟随 App 整个生命周期，无需手动取消。
        updatesTask = Task {
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    // 消耗型打赏无需发放内容，确认交易即可
                    await transaction.finish()
                }
            }
        }
    }

    /// 加载打赏商品列表（已加载过则跳过）
    func loadProducts() async {
        guard products.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let storeProducts = try await Product.products(for: Self.productIDs)
            products = storeProducts.sorted { $0.price < $1.price }
        } catch {
            print("加载打赏商品失败: \(error)")
        }
    }

    /// 发起一次打赏
    func purchase(_ product: Product) async {
        purchaseState = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    // 消耗型商品：确认交易即可，无需发放任何内容
                    await transaction.finish()
                    purchaseState = .success
                } else {
                    purchaseState = .failed("交易无法验证，请稍后再试")
                }
            case .userCancelled:
                purchaseState = .idle
            case .pending:
                // 例如需要家长审批，交给上面的 Transaction.updates 监听后续处理
                purchaseState = .idle
            @unknown default:
                purchaseState = .idle
            }
        } catch {
            purchaseState = .failed(error.localizedDescription)
        }
    }
}
