// 生成 4 张稀有度卡牌白板背景 + 1 张卡背，输出到 Assets.xcassets
// 用法: swift gen_cards.swift <Assets.xcassets 路径>

import AppKit

let W = 750, H = 1050
let assetsPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "../SlaveCard/Assets.xcassets"

func makeRep() -> NSBitmapImageRep {
    NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
}

func render(_ draw: () -> Void) -> NSBitmapImageRep {
    let rep = makeRep()
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.current?.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func saveJPEG(_ rep: NSBitmapImageRep, name: String, quality: CGFloat = 0.6) {
    let dir = "\(assetsPath)/\(name).imageset"
    try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let data = rep.representation(using: .jpeg, properties: [.compressionFactor: quality])!
    try! data.write(to: URL(fileURLWithPath: "\(dir)/\(name).jpg"))
    let contents = """
    {
      "images" : [
        { "idiom" : "universal", "scale" : "1x" },
        { "filename" : "\(name).jpg", "idiom" : "universal", "scale" : "2x" },
        { "idiom" : "universal", "scale" : "3x" }
      ],
      "info" : { "author" : "xcode", "version" : 1 }
    }
    """
    try! contents.write(toFile: "\(dir)/Contents.json", atomically: true, encoding: .utf8)
    print("✓ \(name).jpg  \(data.count / 1024) KB")
}

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: r, green: g, blue: b, alpha: a)
}

// MARK: - 稀有度背景（白板，炉石风布局）

func drawCardBackground(accent: NSColor, accentDark: NSColor) {
    let full = NSRect(x: 0, y: 0, width: W, height: H)

    // 深色底
    rgb(0.13, 0.10, 0.07).setFill()
    full.fill()

    // 稀有度色外框
    let frame = NSBezierPath(roundedRect: full.insetBy(dx: 16, dy: 16), xRadius: 44, yRadius: 44)
    frame.lineWidth = 14
    accent.setStroke()
    frame.stroke()
    let frame2 = NSBezierPath(roundedRect: full.insetBy(dx: 27, dy: 27), xRadius: 36, yRadius: 36)
    frame2.lineWidth = 4
    accentDark.setStroke()
    frame2.stroke()

    // 羊皮纸内板
    let innerRect = full.insetBy(dx: 42, dy: 42)
    let inner = NSBezierPath(roundedRect: innerRect, xRadius: 30, yRadius: 30)
    NSGradient(colors: [rgb(0.96, 0.93, 0.86), rgb(0.88, 0.83, 0.72)])!
        .draw(in: inner, angle: -90)

    // 顶部立绘区（椭圆）
    let oval = NSBezierPath(ovalIn: NSRect(x: 115, y: 565, width: 520, height: 410))
    NSGradient(colors: [rgb(0.93, 0.90, 0.82), rgb(0.80, 0.75, 0.64)])!
        .draw(in: oval, angle: -90)
    oval.lineWidth = 8
    accentDark.setStroke()
    oval.stroke()

    // 名称横幅
    let banner = NSBezierPath(roundedRect: NSRect(x: 95, y: 482, width: 560, height: 86), xRadius: 43, yRadius: 43)
    NSGradient(colors: [accent.blended(withFraction: 0.35, of: .white)!, accent])!
        .draw(in: banner, angle: -90)
    banner.lineWidth = 5
    accentDark.setStroke()
    banner.stroke()

    // 描述文本框
    let textBox = NSBezierPath(roundedRect: NSRect(x: 105, y: 165, width: 540, height: 290), xRadius: 24, yRadius: 24)
    rgb(0.99, 0.97, 0.92).setFill()
    textBox.fill()
    textBox.lineWidth = 4
    rgb(0.72, 0.65, 0.52).setStroke()
    textBox.stroke()

    // 底部稀有度宝石
    let gemRect = NSRect(x: 375 - 40, y: 68, width: 80, height: 80)
    let gem = NSBezierPath(ovalIn: gemRect)
    NSGradient(colors: [accent.blended(withFraction: 0.55, of: .white)!, accentDark])!
        .draw(in: gem, relativeCenterPosition: NSPoint(x: -0.2, y: 0.3))
    gem.lineWidth = 5
    rgb(0.25, 0.20, 0.13).setStroke()
    gem.stroke()
}

// MARK: - 卡背

func starPath(center: NSPoint, points: Int, r1: CGFloat, r2: CGFloat) -> NSBezierPath {
    let path = NSBezierPath()
    for i in 0..<(points * 2) {
        let r = i % 2 == 0 ? r1 : r2
        let a = CGFloat(i) * .pi / CGFloat(points) - .pi / 2
        let p = NSPoint(x: center.x + r * cos(a), y: center.y + r * sin(a))
        if i == 0 { path.move(to: p) } else { path.line(to: p) }
    }
    path.close()
    return path
}

func drawCardBack() {
    let full = NSRect(x: 0, y: 0, width: W, height: H)
    let gold = rgb(0.85, 0.66, 0.25)
    let goldDark = rgb(0.55, 0.40, 0.12)

    // 深蓝底
    NSGradient(colors: [rgb(0.13, 0.20, 0.38), rgb(0.05, 0.08, 0.18)])!
        .draw(in: NSBezierPath(rect: full), angle: -90)

    // 金色外框
    let frame = NSBezierPath(roundedRect: full.insetBy(dx: 18, dy: 18), xRadius: 44, yRadius: 44)
    frame.lineWidth = 12
    gold.setStroke()
    frame.stroke()
    let frame2 = NSBezierPath(roundedRect: full.insetBy(dx: 34, dy: 34), xRadius: 34, yRadius: 34)
    frame2.lineWidth = 4
    goldDark.setStroke()
    frame2.stroke()

    // 菱形纹理
    rgb(1, 1, 1, 0.04).setStroke()
    let step: CGFloat = 90
    for k in stride(from: -CGFloat(H), through: CGFloat(W + H), by: step) {
        for slope: CGFloat in [1, -1] {
            let line = NSBezierPath()
            line.move(to: NSPoint(x: k, y: 0))
            line.line(to: NSPoint(x: k + slope * CGFloat(H), y: CGFloat(H)))
            line.lineWidth = 3
            line.stroke()
        }
    }

    // 中央圆章
    let cx = CGFloat(W) / 2, cy = CGFloat(H) / 2
    let ring = NSBezierPath(ovalIn: NSRect(x: cx - 190, y: cy - 190, width: 380, height: 380))
    NSGradient(colors: [rgb(0.18, 0.28, 0.50), rgb(0.08, 0.12, 0.26)])!
        .draw(in: ring, relativeCenterPosition: NSPoint(x: 0, y: 0.25))
    ring.lineWidth = 10
    gold.setStroke()
    ring.stroke()
    let ring2 = NSBezierPath(ovalIn: NSRect(x: cx - 160, y: cy - 160, width: 320, height: 320))
    ring2.lineWidth = 4
    goldDark.setStroke()
    ring2.stroke()

    // 金色五角星
    let star = starPath(center: NSPoint(x: cx, y: cy), points: 5, r1: 120, r2: 50)
    NSGradient(colors: [rgb(0.98, 0.85, 0.45), rgb(0.72, 0.52, 0.15)])!
        .draw(in: star, angle: -90)
    star.lineWidth = 5
    goldDark.setStroke()
    star.stroke()
}

// MARK: - 输出

let palettes: [(String, NSColor, NSColor)] = [
    ("card_bg_common", rgb(0.64, 0.64, 0.64), rgb(0.38, 0.38, 0.38)),
    ("card_bg_rare", rgb(0.22, 0.52, 0.92), rgb(0.10, 0.28, 0.58)),
    ("card_bg_epic", rgb(0.64, 0.25, 0.92), rgb(0.36, 0.10, 0.56)),
    ("card_bg_legendary", rgb(0.98, 0.60, 0.12), rgb(0.62, 0.34, 0.04)),
]

for (name, accent, accentDark) in palettes {
    let rep = render { drawCardBackground(accent: accent, accentDark: accentDark) }
    saveJPEG(rep, name: name)
}

let backRep = render { drawCardBack() }
saveJPEG(backRep, name: "card_back")

print("完成")
