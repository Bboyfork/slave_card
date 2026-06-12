//
//  CardViews.swift
//  SlaveCard
//

import SwiftUI

/// 卡牌正面：背景（自定义照片 / 默认白板）+ 名称 + 描述 + 金色效果
struct CardFaceView: View {
    let card: Card
    let deck: Deck
    let isGolden: Bool

    @State private var customImage: PlatformImage?
    @State private var loadFailed = false

    private var customIdentifier: String? {
        deck.backgrounds[card.rarity]
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                background(size: geo.size)
                textOverlay(size: geo.size)
                if isGolden {
                    goldenOverlay
                }
            }
        }
        .aspectRatio(750.0 / 1050.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(
                    isGolden ? AnyShapeStyle(goldGradient) : AnyShapeStyle(card.rarity.color),
                    lineWidth: isGolden ? 5 : 3
                )
        }
        .shadow(
            color: isGolden ? .yellow.opacity(0.8) : card.rarity.color.opacity(0.45),
            radius: isGolden ? 24 : 10
        )
        .task(id: customIdentifier) {
            customImage = nil
            loadFailed = false
            guard let id = customIdentifier else { return }
            let image = await PhotoLoader.loadImage(identifier: id, targetSize: CGSize(width: 750, height: 1050))
            if let image {
                customImage = image
            } else {
                loadFailed = true
            }
        }
    }

    private var usesCustomBackground: Bool {
        customIdentifier != nil && !loadFailed
    }

    @ViewBuilder
    private func background(size: CGSize) -> some View {
        if usesCustomBackground {
            if let customImage {
                Image(platformImage: customImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipped()
            } else {
                // 照片加载中先垫默认图
                defaultBackground(size: size)
            }
        } else {
            defaultBackground(size: size)
        }
    }

    private func defaultBackground(size: CGSize) -> some View {
        Image(card.rarity.defaultImageName)
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .clipped()
    }

    private func textOverlay(size: CGSize) -> some View {
        ZStack {
            // 名称：对齐默认背景的横幅位置（高度 50% 处）
            Text(card.name)
                .font(.system(size: size.height * 0.052, weight: .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, size.width * 0.1)
                .frame(height: size.height * 0.082)
                .frame(maxWidth: .infinity)
                .background {
                    if usesCustomBackground && customImage != nil {
                        Capsule().fill(.black.opacity(0.45))
                            .padding(.horizontal, size.width * 0.06)
                    }
                }
                .position(x: size.width / 2, y: size.height * 0.50)

            // 描述：对齐文本框位置（高度 70% 处）
            Text(card.detail)
                .font(.system(size: size.height * 0.034))
                .foregroundStyle(usesCustomBackground && customImage != nil ? .white : Color(red: 0.25, green: 0.2, blue: 0.13))
                .multilineTextAlignment(.center)
                .lineLimit(5)
                .minimumScaleFactor(0.6)
                .padding(size.width * 0.03)
                .frame(width: size.width * 0.68)
                .background {
                    if usesCustomBackground && customImage != nil {
                        RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.4))
                    }
                }
                .position(x: size.width / 2, y: size.height * 0.705)

            // 稀有度标签：底部宝石位置
            Text((isGolden ? "金色·" : "") + card.rarity.displayName)
                .font(.system(size: size.height * 0.026, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(isGolden ? AnyShapeStyle(goldGradient) : AnyShapeStyle(card.rarity.color)))
                .position(x: size.width / 2, y: size.height * 0.897)
        }
    }

    private var goldenOverlay: some View {
        LinearGradient(
            colors: [
                Color(red: 1.0, green: 0.92, blue: 0.55).opacity(0.55),
                Color(red: 0.95, green: 0.72, blue: 0.2).opacity(0.35),
                Color(red: 1.0, green: 0.95, blue: 0.7).opacity(0.5),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .blendMode(.overlay)
        .allowsHitTesting(false)
    }
}

let goldGradient = LinearGradient(
    colors: [
        Color(red: 1.0, green: 0.88, blue: 0.45),
        Color(red: 0.85, green: 0.6, blue: 0.15),
        Color(red: 1.0, green: 0.9, blue: 0.5),
    ],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)

/// 卡牌背面
struct CardBackView: View {
    var body: some View {
        Image("card_back")
            .resizable()
            .aspectRatio(750.0 / 1050.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(Color(red: 0.85, green: 0.66, blue: 0.25), lineWidth: 3)
            }
            .shadow(color: .black.opacity(0.5), radius: 12)
    }
}
