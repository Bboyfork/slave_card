//
//  DeckStore.swift
//  SlaveCard
//

import Combine
import Foundation

@MainActor
final class DeckStore: ObservableObject {
    @Published var decks: [Deck] = []

    private let folder: URL

    /// 首次启动注入默认卡组的标记键
    private static let seededKey = "didSeedDefaultDeck.v1"

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("Decks", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        load()
        seedDefaultDeckIfNeeded()
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return e
    }()

    // MARK: - 读写

    func load() {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey]))
            ?? []
        var list: [Deck] = []
        var seen = Set<UUID>()
        for url in files where url.pathExtension == "json" {
            if let data = try? Data(contentsOf: url),
               let deck = try? JSONDecoder().decode(Deck.self, from: data) {
                // 同一 id 只保留一份，避免重复文件导致卡组重复
                if seen.insert(deck.id).inserted {
                    list.append(deck)
                }
            }
        }
        decks = list.sorted { $0.name < $1.name }
    }

    // MARK: - 首次启动的默认卡组

    private func seedDefaultDeckIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Self.seededKey) else { return }
        defaults.set(true, forKey: Self.seededKey)
        // 只在用户尚无任何卡组时注入，且作为普通卡组落盘（可编辑/删除/分享）
        guard decks.isEmpty else { return }
        save(Self.makeDefaultDeck())
    }

    static func makeDefaultDeck() -> Deck {
        Deck(
            name: "今晚谁刷碗？",
            goldenChance: 5,
            cards: [
                Card(name: "大冤种老公刷",
                     detail: "恭喜中奖，今晚劳模非你莫属。油花饭渣正夹道欢迎，围裙已替你系好，刷完记得验收，看手有没有更白嫩。",
                     rarity: .common, probability: 40),
                Card(name: "小心眼老婆刷",
                     detail: "刷？也行。丑话说前头，今晚但凡磕了碰了，沙发与门外二选一，至于进不进屋，明天再议。",
                     rarity: .rare, probability: 40),
                Card(name: "不必刷了！",
                     detail: "全体罢工！碗筷泡进水池自生自灭，是留着养金针菇，还是明早出门下馆子，二选一。",
                     rarity: .legendary, probability: 20),
            ]
        )
    }

    /// 保存卡组：先自动平衡概率到 100%，再落盘
    func save(_ deck: Deck) {
        var balanced = deck
        balanced.cards = Self.balanced(deck.cards)
        guard let data = try? Self.encoder.encode(balanced) else { return }
        try? data.write(to: fileURL(for: balanced), options: .atomic)
        if let index = decks.firstIndex(where: { $0.id == balanced.id }) {
            decks[index] = balanced
        } else {
            decks.append(balanced)
        }
    }

    func delete(_ deck: Deck) {
        try? FileManager.default.removeItem(at: fileURL(for: deck))
        decks.removeAll { $0.id == deck.id }
    }

    private func fileURL(for deck: Deck) -> URL {
        folder.appendingPathComponent("\(deck.id.uuidString).json")
    }

    // MARK: - 概率自动平衡

    /// 概率合计不等于 100 时按比例补齐，例 10/10/21/9 → 20/20/42/18
    static func balanced(_ cards: [Card]) -> [Card] {
        let total = cards.reduce(0) { $0 + $1.probability }
        guard total > 0, abs(total - 100) > 0.001 else { return cards }
        return cards.map { card in
            var c = card
            c.probability = (card.probability / total * 100 * 100).rounded() / 100
            return c
        }
    }

    // MARK: - 导入 / 导出

    @discardableResult
    func importJSON(_ string: String) throws -> Deck {
        guard let data = string.data(using: .utf8) else {
            throw DeckError.invalidJSON
        }
        var deck: Deck
        do {
            deck = try JSONDecoder().decode(Deck.self, from: data)
        } catch {
            throw DeckError.invalidJSON
        }
        // 导入一律重新分配内部 id（卡组 + 卡牌），保证身份唯一、永不撞车
        deck.id = UUID()
        deck.cards = deck.cards.map { var c = $0; c.id = UUID(); return c }
        save(deck)
        return deck
    }

    @discardableResult
    func importFile(_ url: URL) throws -> Deck {
        let secured = url.startAccessingSecurityScopedResource()
        defer { if secured { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url),
              let string = String(data: data, encoding: .utf8) else {
            throw DeckError.cannotReadFile
        }
        return try importJSON(string)
    }

    /// 导出用 JSON：剥掉内部 id（卡组 + 卡牌），id 不跟随分享
    private func exportData(_ deck: Deck) -> Data? {
        guard let raw = try? Self.encoder.encode(deck),
              var obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] else { return nil }
        obj.removeValue(forKey: "id")
        if var cards = obj["cards"] as? [[String: Any]] {
            for i in cards.indices { cards[i].removeValue(forKey: "id") }
            obj["cards"] = cards
        }
        return try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    }

    func exportString(_ deck: Deck) -> String {
        guard let data = exportData(deck) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    /// 导出为临时文件，用于系统分享
    func exportFileURL(_ deck: Deck) -> URL? {
        let name = deck.name.isEmpty ? "卡组" : deck.name
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(name).json")
        guard let data = exportData(deck) else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}

enum DeckError: LocalizedError {
    case invalidJSON
    case cannotReadFile

    var errorDescription: String? {
        switch self {
        case .invalidJSON: "JSON 格式不对，没法解析成卡组"
        case .cannotReadFile: "文件读取失败"
        }
    }
}
