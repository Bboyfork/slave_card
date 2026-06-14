//
//  CardViews.swift
//  SlaveCard
//

import SwiftUI

/// 卡牌正面：程序化绘制的炉石风卡框 + 照片画窗 + 名牌 + 描述 + 稀有度宝石
struct CardFaceView: View {
    let card: Card
    let deck: Deck
    let isGolden: Bool
    /// 是否显示名称/描述块与稀有度角标；缩略图传 false，只留相框+背景
    var showsInfo: Bool = true

    @State private var customImage: PlatformImage?
    @State private var loadFailed = false

    private var customIdentifier: String? {
        deck.backgrounds[card.rarity]
    }

    private var hasArt: Bool {
        customImage != nil && !loadFailed
    }

    var body: some View {
        GeometryReader { geo in
            cardBody(W: geo.size.width, H: geo.size.height)
        }
        .aspectRatio(750.0 / 1050.0, contentMode: .fit)
        .task(id: customIdentifier) {
            customImage = nil
            loadFailed = false
            guard let id = customIdentifier else { return }
            if let image = await PhotoLoader.loadImage(identifier: id, targetSize: CGSize(width: 750, height: 1050)) {
                customImage = image
            } else {
                loadFailed = true
            }
        }
    }

    private func cardBody(W: CGFloat, H: CGFloat) -> some View {
        let cr = W * 0.07          // 外框圆角
        let border = W * 0.04      // 相框厚度（约为旧版一半）
        let innerCR = cr - border  // 内圈圆角（与外框同心）
        return ZStack {
            metalFrame(W: W, H: H, cr: cr, border: border)
            innerContent(W: W, H: H, border: border, innerCR: innerCR)
            if isGolden { goldenSheen(cr: cr) }
        }
        .compositingGroup()
        .shadow(
            color: showsInfo ? (isGolden ? Color(red: 1, green: 0.85, blue: 0.4).opacity(0.7) : card.rarity.color.opacity(0.45)) : .clear,
            radius: showsInfo ? (isGolden ? 24 : 12) : 0,
            y: showsInfo ? 6 : 0
        )
    }

    // MARK: - 金属相框（薄边框）

    private func metalFrame(W: CGFloat, H: CGFloat, cr: CGFloat, border: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cr, style: .continuous)
            .fill(card.rarity.metalGradient(golden: isGolden))
            .overlay {  // 顶部金属高光
                RoundedRectangle(cornerRadius: cr, style: .continuous)
                    .fill(LinearGradient(colors: [.white.opacity(0.5), .clear],
                                         startPoint: .top, endPoint: .center))
                    .blendMode(.softLight)
            }
            .overlay {  // 深色外缘（旧版一半）
                RoundedRectangle(cornerRadius: cr, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.45), lineWidth: W * 0.008)
            }
    }

    // MARK: - 边框内：背景图铺满 + 雾面说明块

    private func innerContent(W: CGFloat, H: CGFloat, border: CGFloat, innerCR: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            // 背景图 / 占位铺满整个内圈
            Group {
                if hasArt, let customImage {
                    Image(platformImage: customImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholderArt(W: W)
                }
            }
            // 雾蒙蒙说明块
            if showsInfo {
                infoBlock(W: W, H: H)
            }
        }
        .frame(width: W - border * 2, height: H - border * 2)
        .clipShape(RoundedRectangle(cornerRadius: innerCR, style: .continuous))
        .overlay {  // 内缘暗描边，强化相框凹陷
            RoundedRectangle(cornerRadius: innerCR, style: .continuous)
                .strokeBorder(Color.black.opacity(0.35), lineWidth: 1.5)
        }
        .overlay(alignment: .topTrailing) {  // 稀有度宝石角标
            if showsInfo {
                rarityBadge(W: W, H: H)
                    .padding(W * 0.025)
            }
        }
        .position(x: W / 2, y: H / 2)
    }

    private func placeholderArt(W: CGFloat) -> some View {
        let r = card.rarity
        return ZStack {
            LinearGradient(colors: [r.color.opacity(0.55), r.darkColor],
                           startPoint: .top, endPoint: .bottom)
            Image(systemName: r.symbolName)
                .font(.system(size: W * 0.24, weight: .regular))
                .foregroundStyle(.white.opacity(0.20))
                .offset(y: -W * 0.12)  // 上移，避开底部说明块
        }
    }

    // MARK: - 雾面说明块（名称 + 描述）

    private func infoBlock(W: CGFloat, H: CGFloat) -> some View {
        VStack(spacing: H * 0.008) {
            Text(card.name)
                .font(.system(size: H * 0.044, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.7), radius: 3, y: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(card.detail)
                .font(.system(size: H * 0.03, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(6)
                .minimumScaleFactor(0.55)
                .shadow(color: .black.opacity(0.7), radius: 3, y: 1)
        }
        .padding(.horizontal, W * 0.06)
        .padding(.vertical, H * 0.016)
        .frame(maxWidth: .infinity)               // 宽度满幅，高度随文字多少自适应
        .background {                              // 非常透的雾面：极淡毛玻璃 + 轻微暗底
            ZStack {
                Rectangle().fill(.ultraThinMaterial).opacity(0.3)
                LinearGradient(colors: [.black.opacity(0.0), .black.opacity(0.22)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .overlay(alignment: .top) {               // 顶缘细高光线
            Rectangle().fill(.white.opacity(0.16)).frame(height: 0.5)
        }
    }

    // MARK: - 稀有度角标

    private func rarityBadge(W: CGFloat, H: CGFloat) -> some View {
        let r = card.rarity
        return HStack(spacing: W * 0.012) {
            Circle()
                .fill(RadialGradient(colors: [r.lightColor, r.color, r.darkColor],
                                     center: .init(x: 0.35, y: 0.3),
                                     startRadius: 0, endRadius: H * 0.016))
                .frame(width: H * 0.02, height: H * 0.02)
                .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 0.5))
            Text((isGolden ? "金色·" : "") + r.displayName)
                .font(.system(size: H * 0.021, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, W * 0.03)
        .padding(.vertical, H * 0.005)
        .background {
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(.black.opacity(0.25))
                Capsule().strokeBorder(isGolden ? AnyShapeStyle(goldGradient) : AnyShapeStyle(r.color),
                                       lineWidth: 1)
            }
        }
    }

    // MARK: - 金色流光

    private func goldenSheen(cr: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cr, style: .continuous)
            .fill(LinearGradient(colors: [
                Color(red: 1, green: 0.95, blue: 0.7).opacity(0.45),
                .clear,
                Color(red: 1, green: 0.85, blue: 0.4).opacity(0.3),
                .clear,
                Color(red: 1, green: 0.97, blue: 0.8).opacity(0.4),
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
            .blendMode(.screen)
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

/// 简易可复现随机数（xorshift64），让蝌蚪文纹理每次绘制位置固定、不闪烁
struct SeededRNG {
    private var state: UInt64
    init(seed: UInt64) { state = seed != 0 ? seed : 0x9E3779B9 }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
    /// [0,1) 之间的随机数
    mutating func unit() -> CGFloat { CGFloat(next() >> 11) / CGFloat(1 << 53) }
}

/// 卡牌背面：金属相框 + 神秘蝌蚪文符印（程序化绘制）
struct CardBackView: View {
    var body: some View {
        GeometryReader { geo in
            backBody(W: geo.size.width, H: geo.size.height)
        }
        .aspectRatio(750.0 / 1050.0, contentMode: .fit)
    }

    private func backBody(W: CGFloat, H: CGFloat) -> some View {
        let cr = W * 0.07
        let border = W * 0.04
        let innerCR = cr - border
        return ZStack {
            // 金色金属相框（与卡面同款薄相框）
            RoundedRectangle(cornerRadius: cr, style: .continuous)
                .fill(goldGradient)
                .overlay {
                    RoundedRectangle(cornerRadius: cr, style: .continuous)
                        .fill(LinearGradient(colors: [.white.opacity(0.5), .clear],
                                             startPoint: .top, endPoint: .center))
                        .blendMode(.softLight)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: cr, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.45), lineWidth: W * 0.008)
                }

            // 内部：神秘符印
            mysticInterior
                .frame(width: W - border * 2, height: H - border * 2)
                .clipShape(RoundedRectangle(cornerRadius: innerCR, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: innerCR, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.4), lineWidth: 1.5)
                }
                .position(x: W / 2, y: H / 2)
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
    }

    private var mysticInterior: some View {
        ZStack {
            // 深紫神秘底（中心微亮、四周入暗）
            RadialGradient(colors: [Color(red: 0.20, green: 0.14, blue: 0.34),
                                    Color(red: 0.05, green: 0.04, blue: 0.12)],
                           center: .center, startRadius: 8, endRadius: 320)

            Canvas { context, size in
                let cx = size.width / 2
                let cy = size.height / 2
                let unit = size.width / 240
                let gold = Color(red: 0.95, green: 0.78, blue: 0.35)

                // 一只「蝌蚪」：圆头 + 渐细弯尾，建在局部坐标后整体旋转平移
                func tadpole(at p: CGPoint, angle: CGFloat, scale: CGFloat) -> Path {
                    let r = 4 * unit * scale
                    let l = 16 * unit * scale
                    var path = Path()
                    path.addEllipse(in: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
                    path.move(to: CGPoint(x: 0, y: -r * 0.6))
                    path.addQuadCurve(to: CGPoint(x: l, y: 0), control: CGPoint(x: l * 0.4, y: -r))
                    path.addQuadCurve(to: CGPoint(x: 0, y: r * 0.6), control: CGPoint(x: l * 0.4, y: r))
                    path.closeSubpath()
                    var t = CGAffineTransform(translationX: p.x, y: p.y)
                    t = t.rotated(by: angle)
                    return path.applying(t)
                }

                // ① 背景散落的蝌蚪文（极淡）
                var rng = SeededRNG(seed: 0x5EED_F00D)
                for _ in 0..<70 {
                    let p = CGPoint(x: rng.unit() * size.width, y: rng.unit() * size.height)
                    let a = rng.unit() * 2 * .pi
                    let s = 0.5 + rng.unit() * 0.6
                    let op = 0.05 + rng.unit() * 0.08
                    context.fill(tadpole(at: p, angle: a, scale: s), with: .color(gold.opacity(op)))
                }

                // ② 中央辉光
                let ringR = min(size.width, size.height) * 0.30
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - ringR, y: cy - ringR, width: 2 * ringR, height: 2 * ringR)),
                    with: .radialGradient(Gradient(colors: [gold.opacity(0.32), .clear]),
                                          center: CGPoint(x: cx, y: cy),
                                          startRadius: 0, endRadius: ringR)
                )

                // ③ 金色细环
                let rings: [(CGFloat, CGFloat)] = [(ringR * 0.7, 1.0), (ringR * 1.16, 1.6), (ringR * 1.24, 1.0)]
                for (rr, lw) in rings {
                    context.stroke(
                        Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: 2 * rr, height: 2 * rr)),
                        with: .color(gold.opacity(0.5)), lineWidth: lw
                    )
                }

                // ④ 沿环排布的蝌蚪文（朝切线方向）
                let ringCount = 18
                for i in 0..<ringCount {
                    let a = CGFloat(i) / CGFloat(ringCount) * 2 * .pi
                    let p = CGPoint(x: cx + cos(a) * ringR, y: cy + sin(a) * ringR)
                    context.fill(tadpole(at: p, angle: a + .pi / 2, scale: 1.1), with: .color(gold.opacity(0.55)))
                }

                // ⑤ 中央放射符印 + 中心点
                for i in 0..<8 {
                    let a = CGFloat(i) / 8 * 2 * .pi
                    let p = CGPoint(x: cx + cos(a) * ringR * 0.16, y: cy + sin(a) * ringR * 0.16)
                    context.fill(tadpole(at: p, angle: a, scale: 1.5), with: .color(gold.opacity(0.8)))
                }
                let dotR = ringR * 0.07
                context.fill(
                    Path(ellipseIn: CGRect(x: cx - dotR, y: cy - dotR, width: 2 * dotR, height: 2 * dotR)),
                    with: .color(gold.opacity(0.9))
                )
            }
        }
    }
}
