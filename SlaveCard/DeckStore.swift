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

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("Decks", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        load()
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
        for url in files where url.pathExtension == "json" {
            if let data = try? Data(contentsOf: url),
               let deck = try? JSONDecoder().decode(Deck.self, from: data) {
                list.append(deck)
            }
        }
        decks = list.sorted { $0.name < $1.name }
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
        // 避免和已有卡组撞 id
        if decks.contains(where: { $0.id == deck.id }) {
            deck.id = UUID()
        }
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

    func exportString(_ deck: Deck) -> String {
        guard let data = try? Self.encoder.encode(deck) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    /// 导出为临时文件，用于系统分享
    func exportFileURL(_ deck: Deck) -> URL? {
        let name = deck.name.isEmpty ? "卡组" : deck.name
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(name).json")
        guard let data = try? Self.encoder.encode(deck) else { return nil }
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
