#!/usr/bin/env swift
import AppKit
import CoreGraphics

let iconsetDir = "AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

let sizes: [(Int, Int)] = [
    (16, 1), (16, 2),
    (32, 1), (32, 2),
    (128, 1), (128, 2),
    (256, 1), (256, 2),
    (512, 1), (512, 2),
]

for (baseSize, scale) in sizes {
    let pixelSize = baseSize * scale
    let size = CGSize(width: pixelSize, height: pixelSize)

    let image = NSImage(size: size, flipped: false) { rect in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }

        // 角丸クリップ
        let radius = CGFloat(pixelSize) * 0.225
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.addPath(path)
        ctx.clip()

        // グラデーション背景
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let colors = [
            CGColor(red: 0x6B/255.0, green: 0x2D/255.0, blue: 0xE3/255.0, alpha: 1.0),
            CGColor(red: 0x9E/255.0, green: 0x40/255.0, blue: 0xF2/255.0, alpha: 1.0),
        ] as CFArray
        let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0])!
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: CGFloat(pixelSize)),
            end: CGPoint(x: CGFloat(pixelSize), y: 0),
            options: []
        )

        // テキスト "M↓"
        let fontSize = CGFloat(pixelSize) * 0.38
        let font = NSFont.boldSystemFont(ofSize: fontSize)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.white,
        ]
        let text = "M↓"
        let str = NSAttributedString(string: text, attributes: attrs)
        let strSize = str.size()
        let origin = CGPoint(
            x: (CGFloat(pixelSize) - strSize.width) / 2,
            y: (CGFloat(pixelSize) - strSize.height) / 2
        )
        str.draw(at: origin)

        return true
    }

    // PNG として書き出し
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:])
    else { continue }

    let filename: String
    if scale == 1 {
        filename = "\(iconsetDir)/icon_\(baseSize)x\(baseSize).png"
    } else {
        filename = "\(iconsetDir)/icon_\(baseSize)x\(baseSize)@2x.png"
    }
    try? png.write(to: URL(fileURLWithPath: filename))
    print("  \(filename)")
}

print("Done: \(iconsetDir)")
