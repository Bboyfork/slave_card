//
//  SettingsView.swift
//  SlaveCard
//

import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: DeckStore

    @State private var showAddDialog = false
    @State private var editingDeck: Deck?
    @State private var showFileImporter = false
    @State private var showPasteSheet = false
    @State private var showHelp = false
    @State private var deckPendingDelete: Deck?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            deckList
                .navigationTitle("设置")
        }
        .confirmationDialog("添加卡组", isPresented: $showAddDialog, titleVisibility: .visible) {
            Button("创建卡组") { editingDeck = Deck(name: "") }
            Button("导入文件") { showFileImporter = true }
            Button("粘贴 JSON 字串") { showPasteSheet = true }
            Button("取消", role: .cancel) {}
        }
        .sheet(item: $editingDeck) { deck in
            DeckEditorView(deck: deck)
        }
        .sheet(isPresented: $showPasteSheet) {
            PasteJSONView()
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.json, .plainText],
            allowsMultipleSelection: false
        ) { result in
            do {
                guard let url = try result.get().first else { return }
                try store.importFile(url)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        .alert("卡组逻辑", isPresented: $showHelp) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("自行创建卡组及卡牌，概率设置若不等于100% 则保存时自动平衡")
        }
        .alert(
            "删除「\(deckPendingDelete?.name ?? "")」？",
            isPresented: .init(
                get: { deckPendingDelete != nil },
                set: { if !$0 { deckPendingDelete = nil } }
            )
        ) {
            Button("删除", role: .destructive) {
                if let deck = deckPendingDelete { store.delete(deck) }
                deckPendingDelete = nil
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("卡组内 \(deckPendingDelete?.cards.count ?? 0) 张卡牌会一起删除")
        }
        .alert("出错了", isPresented: .init(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var deckList: some View {
        List {
            Section {
                if store.decks.isEmpty {
                    Text("点右上角 + 创建或导入卡组")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.decks) { deck in
                        DeckManageRow(
                            deck: deck,
                            onEdit: { editingDeck = deck },
                            onDelete: { deckPendingDelete = deck }
                        )
                    }
                }
            } header: {
                HStack {
                    Text("我的卡组（\(store.decks.count)）")
                    Button {
                        showHelp = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                    Spacer()
                    Button {
                        showAddDialog = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                }
            }
        }
    }
}

// MARK: - 卡组管理行：编辑 / 分享 / 删除

private struct DeckManageRow: View {
    @EnvironmentObject var store: DeckStore
    let deck: Deck
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(deck.name)
                        .font(.title3.bold())
                    Text("\(deck.cards.count) 张卡牌 · 金卡 \(deck.goldenChance.cleanString)%")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 12) {
                Button {
                    onEdit()
                } label: {
                    Label("编辑", systemImage: "pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.blue)

                Menu {
                    ShareLink(item: store.exportString(deck)) {
                        Label("分享字串", systemImage: "doc.on.doc")
                    }
                    if let url = store.exportFileURL(deck) {
                        ShareLink(item: url) {
                            Label("分享卡组文件", systemImage: "doc.badge.arrow.up")
                        }
                    }
                } label: {
                    Label("分享", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.green)

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("删除", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
            .labelStyle(.titleAndIcon)
            .font(.subheadline)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 粘贴 JSON 导入

private struct PasteJSONView: View {
    @EnvironmentObject var store: DeckStore
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("把别人分享的卡组 JSON 粘贴到下面")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                TextEditor(text: $text)
                    .font(.system(.footnote, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.gray.opacity(0.12)))
                    .frame(minHeight: 280)
            }
            .padding()
            .navigationTitle("粘贴 JSON 字串")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("导入") {
                        do {
                            try store.importJSON(text)
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("导入失败", isPresented: .init(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }
}
