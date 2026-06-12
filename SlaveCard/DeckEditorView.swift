//
//  DeckEditorView.swift
//  SlaveCard
//

import PhotosUI
import SwiftUI

struct DeckEditorView: View {
    @EnvironmentObject var store: DeckStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: Deck
    @State private var pickedItems: [PhotosPickerItem] = []
    @State private var showHelp = false

    init(deck: Deck) {
        _draft = State(initialValue: deck)
    }

    private var total: Double { draft.totalProbability }
    private var totalIsBalanced: Bool { abs(total - 100) < 0.001 }

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                cardsSection
                backgroundSection
                goldenSection
            }
            .navigationTitle(draft.name.isEmpty ? "新建卡组" : "编辑卡组")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.save(draft)
                        dismiss()
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("卡组逻辑", isPresented: $showHelp) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text("自行创建卡组及卡牌，概率设置若不等于100% 则保存时自动平衡")
            }
            .onChange(of: pickedItems) {
                applyPickedBackgrounds()
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 560)
        #endif
    }

    // MARK: - 名称

    private var nameSection: some View {
        Section("卡组名称") {
            TextField("给卡组起个名字", text: $draft.name)
        }
    }

    // MARK: - 卡牌

    private var cardsSection: some View {
        Section {
            ForEach($draft.cards) { $card in
                NavigationLink {
                    CardEditorView(card: $card)
                } label: {
                    HStack {
                        Circle()
                            .fill(card.rarity.color)
                            .frame(width: 10, height: 10)
                        Text(card.name.isEmpty ? "未命名" : card.name)
                            .lineLimit(1)
                        Spacer()
                        Text(card.rarity.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(card.probability.cleanString)%")
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(totalIsBalanced ? Color.primary : Color.orange)
                    }
                }
            }
            .onDelete { draft.cards.remove(atOffsets: $0) }

            Button {
                draft.cards.append(Card())
            } label: {
                Label("添加卡牌", systemImage: "plus.circle.fill")
            }
        } header: {
            HStack {
                Text("卡牌（\(draft.cards.count)）")
                Button {
                    showHelp = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
            }
        } footer: {
            if !draft.cards.isEmpty {
                Text("概率合计 \(total.cleanString)%")
                    .foregroundStyle(totalIsBalanced ? Color.secondary : Color.orange)
                + Text(totalIsBalanced ? "" : "，保存时将自动平衡至 100%")
                    .foregroundStyle(Color.orange)
            }
        }
    }

    // MARK: - 背景

    private var backgroundSection: some View {
        Section {
            ForEach(Rarity.allCases) { rarity in
                HStack {
                    RarityThumb(deck: draft, rarity: rarity)
                    Text(rarity.displayName)
                        .foregroundStyle(rarity.color)
                        .bold()
                    Spacer()
                    Text(draft.backgrounds[rarity] == nil ? "默认白板" : "相册照片")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            PhotosPicker(
                selection: $pickedItems,
                maxSelectionCount: 4,
                selectionBehavior: .ordered,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label("从相册选择（按顺序最多 4 张）", systemImage: "photo.on.rectangle")
            }

            if !draft.backgrounds.isEmpty {
                Button(role: .destructive) {
                    draft.backgrounds = [:]
                } label: {
                    Label("恢复默认白板背景", systemImage: "arrow.uturn.backward")
                }
            }
        } header: {
            Text("卡牌背景")
        } footer: {
            Text("按选中顺序依次设为 普通/稀有/史诗/传说 的背景；未设置或照片读不到时显示默认白板样式")
        }
    }

    private func applyPickedBackgrounds() {
        guard !pickedItems.isEmpty else { return }
        var backgrounds: [Rarity: String] = [:]
        for (index, item) in pickedItems.prefix(4).enumerated() {
            if let id = item.itemIdentifier {
                backgrounds[Rarity.allCases[index]] = id
            }
        }
        if !backgrounds.isEmpty {
            draft.backgrounds = backgrounds
        }
        pickedItems = []
    }

    // MARK: - 金卡

    private var goldenSection: some View {
        Section {
            HStack {
                Label("金卡概率", systemImage: "sparkles")
                    .foregroundStyle(Color(red: 0.85, green: 0.62, blue: 0.1))
                Spacer()
                TextField("5", value: $draft.goldenChance, format: .number)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 70)
                    #if os(iOS)
                    .keyboardType(.decimalPad)
                    #endif
                Text("%")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text("金色独立判定：抽中时卡牌渲染成金色（金色普通/金色稀有/金色史诗/金色传说）")
        }
    }
}

// MARK: - 稀有度背景缩略图

private struct RarityThumb: View {
    let deck: Deck
    let rarity: Rarity

    @State private var image: PlatformImage?

    private var identifier: String? { deck.backgrounds[rarity] }

    var body: some View {
        Group {
            if let image {
                Image(platformImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(rarity.defaultImageName)
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: 36, height: 50)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(rarity.color, lineWidth: 1.5))
        .task(id: identifier) {
            image = nil
            guard let identifier else { return }
            image = await PhotoLoader.loadImage(identifier: identifier, targetSize: CGSize(width: 108, height: 150))
        }
    }
}

// MARK: - 单张卡牌编辑

struct CardEditorView: View {
    @Binding var card: Card

    var body: some View {
        Form {
            Section("名称") {
                TextField("卡牌名称", text: $card.name)
            }
            Section("描述") {
                TextField("卡牌内容描述", text: $card.detail, axis: .vertical)
                    .lineLimit(3...8)
            }
            Section("稀有度") {
                Picker("稀有度", selection: $card.rarity) {
                    ForEach(Rarity.allCases) { rarity in
                        Text(rarity.displayName).tag(rarity)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section("概率") {
                HStack {
                    TextField("0", value: $card.probability, format: .number)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    Text("%")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(card.name.isEmpty ? "编辑卡牌" : card.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
