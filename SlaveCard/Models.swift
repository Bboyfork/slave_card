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

    /// 项目内置的默认白板背景图
    var defaultImageName: String { "card_bg_\(rawValue)" }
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
    /// 金卡独立概率，百分数数值
    var goldenChance: Double = 5
    /// 稀有度 → 相册照片 localIdentifier；未配置或读不到时用默认白板背景
    var backgrounds: [Rarity: String] = [:]
    var cards: [Card] = []

    init(id: UUID = UUID(), name: String = "", goldenChance: Double = 5, backgrounds: [Rarity: String] = [:], cards: [Card] = []) {
        self.id = id
        self.name = name
        self.goldenChance = goldenChance
        self.backgrounds = backgrounds
        self.cards = cards
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "未命名卡组"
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
