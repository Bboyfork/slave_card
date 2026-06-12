//
//  HomeView.swift
//  SlaveCard
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: DeckStore

    @State private var selectedDeck: Deck?
    @State private var playingDeck: Deck?

    var body: some View {
        NavigationStack {
            Group {
                if store.decks.isEmpty {
                    ContentUnavailableView(
                        "还没有卡组",
                        systemImage: "rectangle.stack.badge.plus",
                        description: Text("去「设置」页创建或导入你的第一套卡组")
                    )
                } else {
                    deckList
                }
            }
            .navigationTitle("卡组")
        }
        .overlay { startGameOverlay }
        .gameCover(item: $playingDeck) { deck in
            GameView(deck: deck)
        }
    }

    private var deckList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(Array(store.decks.enumerated()), id: \.element.id) { index, deck in
                    DeckTile(deck: deck, index: index)
                        .onTapGesture { selectedDeck = deck }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    // MARK: - 开始游戏弹窗（炉石风超大按钮）

    @ViewBuilder
    private var startGameOverlay: some View {
        if let deck = selectedDeck {
            ZStack {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture { selectedDeck = nil }

                VStack(spacing: 28) {
                    Text(deck.name)
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("\(deck.cards.count) 张卡牌 · 金卡概率 \(deck.goldenChance.cleanString)%")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))

                    HearthButton(title: "开始游戏") {
                        selectedDeck = nil
                        playingDeck = deck
                    }

                    Button("取消") { selectedDeck = nil }
                        .foregroundStyle(.white.opacity(0.6))
                }
                .padding(40)
                .background(
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Color(red: 0.12, green: 0.16, blue: 0.28))
                        .overlay(
                            RoundedRectangle(cornerRadius: 28)
                                .strokeBorder(goldGradient, lineWidth: 3)
                        )
                )
                .padding(.horizontal, 30)
            }
            .transition(.opacity)
            .animation(.easeOut(duration: 0.2), value: selectedDeck)
        }
    }
}

// MARK: - 卡组大块

private struct DeckTile: View {
    let deck: Deck
    let index: Int

    private static let palettes: [[Color]] = [
        [Color(red: 0.16, green: 0.32, blue: 0.62), Color(red: 0.07, green: 0.12, blue: 0.3)],
        [Color(red: 0.45, green: 0.18, blue: 0.55), Color(red: 0.2, green: 0.06, blue: 0.3)],
        [Color(red: 0.6, green: 0.32, blue: 0.08), Color(red: 0.32, green: 0.14, blue: 0.03)],
        [Color(red: 0.1, green: 0.42, blue: 0.36), Color(red: 0.03, green: 0.2, blue: 0.17)],
    ]

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 10) {
                Text(deck.name)
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Text("\(deck.cards.count) 张卡牌")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.7))
                Label("点击开始", systemImage: "play.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.4))
            }
            Spacer()
            Image("card_back")
                .resizable()
                .aspectRatio(750.0 / 1050.0, contentMode: .fit)
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .rotationEffect(.degrees(8))
                .shadow(color: .black.opacity(0.4), radius: 6, x: 2, y: 3)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .frame(height: 210)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: Self.palettes[index % Self.palettes.count],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(.white.opacity(0.15), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 24))
    }
}

// MARK: - 通用

/// 炉石风金色大按钮
struct HearthButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 32, weight: .heavy))
                .foregroundStyle(Color(red: 0.32, green: 0.18, blue: 0.04))
                .padding(.vertical, 20)
                .padding(.horizontal, 56)
                .background(Capsule().fill(goldGradient))
                .overlay(Capsule().strokeBorder(Color(red: 0.5, green: 0.32, blue: 0.08), lineWidth: 3))
                .shadow(color: .yellow.opacity(0.55), radius: 14)
        }
        .buttonStyle(.plain)
    }
}

extension View {
    /// iOS 全屏进入游戏，macOS 用 sheet
    @ViewBuilder
    func gameCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        #if os(iOS)
        fullScreenCover(item: item, content: content)
        #else
        sheet(item: item, content: content)
        #endif
    }
}

extension Double {
    /// 整数时不带小数点的显示
    var cleanString: String {
        truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(self))
            : String(format: "%.2f", self).replacingOccurrences(of: #"\.?0+$"#, with: "", options: .regularExpression)
    }
}
