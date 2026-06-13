//
//  GameView.swift
//  SlaveCard
//

import SwiftUI

struct GameView: View {
    let deck: Deck

    @Environment(\.dismiss) private var dismiss

    private enum Phase { case idle, revealed }

    @State private var phase: Phase = .idle
    @State private var result: DrawResult?
    @State private var flipAngle: Double = 0
    @State private var cardScale: CGFloat = 1
    @State private var cardOpacity: Double = 1

    var body: some View {
        ZStack {
            tableBackground

            VStack {
                topBar
                Spacer()
                cardArea
                    .frame(maxWidth: 340)
                    .padding(.horizontal, 40)
                Spacer()
                bottomArea
                    .frame(height: 150)
                    .padding(.bottom, 24)
            }
        }
        // 揭晓后：点击屏幕任意位置即可收下卡牌
        .contentShape(Rectangle())
        .onTapGesture {
            if phase == .revealed { collectAndReset() }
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

    private var cardArea: some View {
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
        .scaleEffect(cardScale)
        .opacity(cardOpacity)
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
                Text("点击卡牌 收下并继续")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    // MARK: - 抽卡逻辑

    private func draw() {
        guard let card = deck.drawCard() else { return }
        result = DrawResult(card: card, isGolden: deck.rollGolden())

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
            }
            phase = .idle
            withAnimation(.easeOut(duration: 0.25)) {
                cardOpacity = 1
            }
        }
    }
}
