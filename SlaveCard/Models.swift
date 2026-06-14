//
//  Models.swift
//  SlaveCard
//

import Foundation
import SwiftUI

enum Rarity: String, Codable, CaseIterable, Identifiable, CodingKeyRepresentable {
    case common
    case rare
    case epic
    case legendary

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .common: "普通"
        case .rare: "稀有"
        case .epic: "史诗"
        case .legendary: "传说"
        }
    }

    var color: Color {
        switch self {
        case .common: Color(red: 0.62, green: 0.62, blue: 0.62)
        case .rare: Color(red: 0.18, green: 0.51, blue: 0.93)
        case .epic: Color(red: 0.64, green: 0.21, blue: 0.93)
        case .legendary: Color(red: 1.0, green: 0.55, blue: 0.1)
        }
    }

    /// 金属高光色（边框顶部提亮用）
    var lightColor: Color {
        switch self {
        case .common: Color(red: 0.88, green: 0.90, blue: 0.94)
        case .rare: Color(red: 0.58, green: 0.80, blue: 1.0)
        case .epic: Color(red: 0.83, green: 0.58, blue: 0.98)
        case .legendary: Color(red: 1.0, green: 0.82, blue: 0.42)
        }
    }

    /// 金属暗部色（边框底部压暗、凹陷描边用）
    var darkColor: Color {
        switch self {
        case .common: Color(red: 0.30, green: 0.32, blue: 0.36)
        case .rare: Color(red: 0.07, green: 0.22, blue: 0.46)
        case .epic: Color(red: 0.28, green: 0.08, blue: 0.48)
        case .legendary: Color(red: 0.52, green: 0.24, blue: 0.02)
        }
    }

    /// 占位画窗里的稀有度图标
    var symbolName: String {
        switch self {
        case .common: "shield.lefthalf.filled"
        case .rare: "diamond.fill"
        case .epic: "seal.fill"
        case .legendary: "crown.fill"
        }
    }

    /// 金属拉丝渐变：亮 → 本色 → 暗 → 回光，做出立体边框
    func metalGradient(golden: Bool) -> LinearGradient {
        if golden {
            return LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.92, blue: 0.58),
                    Color(red: 0.93, green: 0.70, blue: 0.22),
                    Color(red: 0.60, green: 0.38, blue: 0.06),
                    Color(red: 0.97, green: 0.78, blue: 0.34),
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
        return LinearGradient(
            colors: [lightColor, color, darkColor, color.opacity(0.85)],
            startPoint: .top, endPoint: .bottom
        )
    }
}

struct Card: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""
    var detail: String = ""
    var rarity: Rarity = .common
    /// 概率，百分数数值（如 25 表示 25%）
    var probability: Double = 0

    init(id: UUID = UUID(), name: String = "", detail: String = "", rarity: Rarity = .common, probability: Double = 0) {
        self.id = id
        self.name = name
        self.detail = detail
        self.rarity = rarity
        self.probability = probability
    }

    // 容错解码：导入外部 JSON 时缺字段也能解开
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
        rarity = try c.decodeIfPresent(Rarity.self, forKey: .rarity) ?? .common
        probability = try c.decodeIfPresent(Double.self, forKey: .probability) ?? 0
    }
}

struct Deck: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""
    /// 无限模式：开=可重复抽到（每次独立）；关=抽过即消耗。默认关
    var infinite: Bool = false
    /// 金卡独立概率，百分数数值
    var goldenChance: Double = 5
    /// 稀有度 → 相册照片 localIdentifier；未配置或读不到时用默认白板背景
    var backgrounds: [Rarity: String] = [:]
    var cards: [Card] = []

    init(id: UUID = UUID(), name: String = "", infinite: Bool = false, goldenChance: Double = 5, backgrounds: [Rarity: String] = [:], cards: [Card] = []) {
        self.id = id
        self.name = name
        self.infinite = infinite
        self.goldenChance = goldenChance
        self.backgrounds = backgrounds
        self.cards = cards
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "未命名卡组"
        infinite = try c.decodeIfPresent(Bool.self, forKey: .infinite) ?? false
        goldenChance = try c.decodeIfPresent(Double.self, forKey: .goldenChance) ?? 5
        backgrounds = try c.decodeIfPresent([Rarity: String].self, forKey: .backgrounds) ?? [:]
        cards = try c.decodeIfPresent([Card].self, forKey: .cards) ?? []
    }

    var totalProbability: Double {
        cards.reduce(0) { $0 + $1.probability }
    }

    /// 按概率权重随机抽一张
    func drawCard() -> Card? {
        let total = totalProbability
        guard total > 0, !cards.isEmpty else { return cards.randomElement() }
        var roll = Double.random(in: 0..<total)
        for card in cards {
            roll -= card.probability
            if roll < 0 { return card }
        }
        return cards.last
    }

    /// 金色判定，独立计算
    func rollGolden() -> Bool {
        Double.random(in: 0..<100) < goldenChance
    }
}

struct DrawResult: Identifiable {
    let id = UUID()
    let card: Card
    let isGolden: Bool
}
