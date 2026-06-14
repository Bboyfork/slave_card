//
//  GameView.swift
//  SlaveCard
//

import SwiftUI

struct GameView: View {
    let deck: Deck

    @Environment(\.dismiss) private var dismiss

    private enum Phase { case idle, revealed }

    /// 抽卡用的可变副本：非无限模式下抽到的卡会从这里移除（被消耗）
    @State private var workingDeck: Deck
    @State private var phase: Phase = .idle
    @State private var result: DrawResult?
    @State private var flipAngle: Double = 0
    @State private var cardScale: CGFloat = 1
    @State private var cardOpacity: Double = 1
    /// 揭晓后点击卡牌放大查看详情
    @State private var zoomed = false

    init(deck: Deck) {
        self.deck = deck
        _workingDeck = State(initialValue: deck)
    }

    var body: some View {
        GeometryReader { geo in
            // 常规卡宽（受 maxWidth 与左右内边距限制）→ 放大到屏宽 95% 所需倍数
            let normalW = min(340, geo.size.width - 80)
            let zoomScale = max(1, geo.size.width * 0.95 / normalW)
            ZStack {
                tableBackground

                // 放大时压暗背景，聚焦卡牌
                if zoomed {
                    Color.black.opacity(0.55)
                        .ignoresSafeArea()
                        .transition(.opacity)
                }

                VStack {
                    topBar
                    Spacer()
                    cardArea(zoomScale: zoomScale)
                        .frame(maxWidth: 340)
                        .padding(.horizontal, 40)
                        .zIndex(1)   // 放大时盖在其它元素之上
                    Spacer()
                    bottomArea
                        .frame(height: 150)
                        .padding(.bottom, 24)
                }
            }
            // 点击卡牌以外的区域：收下卡牌
            .contentShape(Rectangle())
            .onTapGesture {
                if phase == .revealed { collectAndReset() }
            }
        }
    }

    // MARK: - 桌面背景

    private var tableBackground: some View {
        RadialGradient(
            colors: [
                Color(red: 0.13, green: 0.18, blue: 0.32),
                Color(red: 0.04, green: 0.05, blue: 0.12),
            ],
            center: .center,
            startRadius: 60,
            endRadius: 600
        )
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack {
            Text(deck.name)
                .font(.headline)
                .foregroundStyle(.white.opacity(0.8))
            Spacer()
            Button {
                dismiss()
            } label: {
                Label("结束游戏", systemImage: "xmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.white.opacity(0.12)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    // MARK: - 卡牌区（翻牌动画）

    private func cardArea(zoomScale: CGFloat) -> some View {
        ZStack {
            CardBackView()
                .rotation3DEffect(.degrees(flipAngle), axis: (x: 0, y: 1, z: 0))
                .opacity(flipAngle < 90 ? 1 : 0)

            if let result {
                CardFaceView(card: result.card, deck: deck, isGolden: result.isGolden)
                    .rotation3DEffect(.degrees(flipAngle - 180), axis: (x: 0, y: 1, z: 0))
                    .opacity(flipAngle >= 90 ? 1 : 0)
            }
        }
        .scaleEffect(cardScale * (zoomed ? zoomScale : 1))
        .opacity(cardOpacity)
        // 点击卡牌：未放大→放大查看详情；已放大→收下卡牌
        .onTapGesture {
            guard phase == .revealed else { return }
            if zoomed {
                collectAndReset()
            } else {
                withAnimation(.spring(duration: 0.4, bounce: 0.2)) { zoomed = true }
            }
        }
    }

    // MARK: - 底部按钮

    @ViewBuilder
    private var bottomArea: some View {
        switch phase {
        case .idle:
            if deck.cards.isEmpty {
                Text("这套卡组还没有卡牌\n去「设置」页编辑后再来")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.6))
            } else if !deck.infinite && workingDeck.cards.isEmpty {
                Text("本轮卡牌已全部抽完\n结束游戏可重新开始")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.6))
            } else if flipAngle == 0 {
                HearthButton(title: "抽一发", scale: 1.7, action: draw)
            }
        case .revealed:
            VStack(spacing: 6) {
                if let result, result.isGolden {
                    Text("✨ 金色卡牌！")
                        .font(.headline)
                        .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.4))
                }
                Text(zoomed ? "再点卡牌 收下并继续" : "点击卡牌放大 · 点击别处收下")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    // MARK: - 抽卡逻辑

    private func draw() {
        guard let card = workingDeck.drawCard() else { return }
        result = DrawResult(card: card, isGolden: workingDeck.rollGolden())
        // 非无限模式：消耗这张卡，之后不再抽到（剩余卡牌仍按各自原概率加权，相对概率不变）
        if !deck.infinite {
            workingDeck.cards.removeAll { $0.id == card.id }
        }

        // 参考炉石开包：先蓄力缩一下，再翻转放大揭晓
        withAnimation(.easeIn(duration: 0.15)) {
            cardScale = 0.92
        }
        withAnimation(.spring(duration: 0.65, bounce: 0.25).delay(0.15)) {
            flipAngle = 180
            cardScale = 1.06
        }
        withAnimation(.easeOut(duration: 0.3).delay(0.8)) {
            cardScale = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            phase = .revealed
        }
    }

    private func collectAndReset() {
        // 卡牌飞走
        withAnimation(.easeIn(duration: 0.25)) {
            cardOpacity = 0
            cardScale = 0.7
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            // 无动画复位成卡背
            var tx = Transaction()
            tx.disablesAnimations = true
            withTransaction(tx) {
                flipAngle = 0
                result = nil
                cardScale = 1
                zoomed = false
            }
            phase = .idle
            withAnimation(.easeOut(duration: 0.25)) {
                cardOpacity = 1
            }
        }
    }
}
