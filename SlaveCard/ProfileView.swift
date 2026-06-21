//
//  ProfileView.swift
//  SlaveCard
//

import SwiftUI
import StoreKit

struct ProfileView: View {
    @State private var store = TipStore()
    @State private var showThanks = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    headerCard
                    featuresCard
                    tipCard
                    moreCard
                    footer
                }
                .padding()
            }
            .navigationTitle("我的")
            .task { await store.loadProducts() }
            .onChange(of: store.purchaseState) { _, state in
                switch state {
                case .success:
                    showThanks = true
                case .failed(let message):
                    errorMessage = message
                default:
                    break
                }
            }
            .alert("传说级的支持 ❤️", isPresented: $showThanks) {
                Button("不客气~") { store.purchaseState = .idle }
            } message: {
                Text("你的打赏是我继续给 SlaveCard 加卡、加玩法的最大动力！")
            }
            .alert("打赏未成功", isPresented: errorBinding) {
                Button("好") { store.purchaseState = .idle }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - 顶部

    private var headerCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "rectangle.stack.fill.badge.plus")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("SlaveCard")
                .font(.title2.bold())
            Text("属于你自己的抽卡游戏")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    // MARK: - 特点说明

    private var featuresCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            featureRow(
                icon: "lock.shield.fill",
                title: "纯本地 · 不联网",
                detail: "卡组、卡牌、抽卡全程在手机里完成，不联网、不上传、不收集任何数据。"
            )
            featureRow(
                icon: "slider.horizontal.3",
                title: "随心自定义",
                detail: "卡名、说明、稀有度、概率、卡背、背景图都能改，连金卡概率都由你说了算。"
            )
            featureRow(
                icon: "wand.and.stars",
                title: "自由创意",
                detail: "抽签、点菜、惩罚转盘还是收藏卡册，全凭你的脑洞；卡组还能导入导出、分享给朋友。"
            )
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 打赏卡片

    private var tipCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("给开发者抽一张卡", systemImage: "sparkles")
                .font(.headline)

            Text("SlaveCard 免费、无广告，全靠业余时间打造。如果它给你带来了乐趣，欢迎抽一张卡支持一下～你的每一份心意，都会变成下一个新玩法。")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if store.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
            } else if store.products.isEmpty {
                Text("打赏选项暂时无法加载，请检查网络后重试。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.products, id: \.id) { product in
                    tipButton(product)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func tipButton(_ product: Product) -> some View {
        let tier = tipTier(product.id)
        return Button {
            Task { await store.purchase(product) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: tier.icon)
                    .font(.title3)
                    .foregroundStyle(tier.color)
                    .frame(width: 26)
                Text(tier.title)
                    .fontWeight(.medium)
                Spacer()
                if store.purchaseState == .purchasing {
                    ProgressView()
                } else {
                    Text(product.displayPrice)
                        .fontWeight(.semibold)
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(tier.color.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(tier.color.opacity(0.45), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .disabled(store.purchaseState == .purchasing)
    }

    // MARK: - 更多（分享）

    private var moreCard: some View {
        ShareLink(item: shareURL, message: Text(shareMessage)) {
            moreRow(icon: "square.and.arrow.up", title: "推荐给朋友")
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func moreRow(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.tint)
                .frame(width: 28)
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }

    // MARK: - 底部

    private var footer: some View {
        VStack(spacing: 4) {
            Text("SlaveCard v\(appVersion)")
            Text("感谢你的使用")
        }
        .font(.caption)
        .foregroundStyle(.tertiary)
        .frame(maxWidth: .infinity)
    }

    // MARK: - 辅助

    /// App Store 链接：上架拿到数字 App ID 后填这里（去掉 nil），分享就会自动改用 App Store 链接。
    /// 例：URL(string: "https://apps.apple.com/app/id0000000000")
    private static let appStoreURL: URL? = nil

    /// 未上架前先分享线上介绍页。⚠️ 微信只接受「链接 / 图片」类型，纯文字会被拒（提示"不支持的分享类型"），所以必须分享 URL。
    private static let fallbackShareURL = URL(string: "https://bboyfork.github.io/commonPage/slavecard/")!

    /// 实际分享出去的链接
    private var shareURL: URL { Self.appStoreURL ?? Self.fallbackShareURL }

    /// 链接附带的一句话介绍
    private let shareMessage = "我在玩 SlaveCard，一个能自己造卡组的炉石风抽卡小游戏，纯本地、不联网，推荐你也试试～"

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    /// 把打赏档位映射成游戏里的稀有度风格（图标 + 颜色 + 名称）
    private func tipTier(_ id: String) -> (icon: String, color: Color, title: String) {
        switch id {
        case "bboyfork.SlaveCard.tip6":
            return ("diamond.fill", Rarity.rare.color, "稀有打赏")
        case "bboyfork.SlaveCard.tip18":
            return ("seal.fill", Rarity.epic.color, "史诗打赏")
        case "bboyfork.SlaveCard.tip38":
            return ("crown.fill", Rarity.legendary.color, "传说打赏")
        default:
            return ("heart.fill", .pink, "支持一下")
        }
    }
}
