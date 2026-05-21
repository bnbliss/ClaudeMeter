#!/usr/bin/env swift
// Generate Mac App Store screenshots (2560x1600) from raw captures + captions.
// Usage: swift make_screenshots.swift [input_dir]
//   Save raw captures as 1.png … 6.png (in shot-list order) in the input dir,
//   then run. Finished images land in <input_dir>/out. No dependencies.

import AppKit
import Foundation

let inDir = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : NSHomeDirectory() + "/Desktop/tokenmeter-shots"
let outDir = inDir + "/out"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let W: CGFloat = 2560, H: CGFloat = 1600

let captions = [
    "See the API-equivalent value of your Claude Code usage",
    "Know which projects, models, and branches spend the most",
    "Set a budget and forecast your monthly spend",
    "A live, glanceable readout — fully local, no login",
    "Today, this week, and this month at a glance",
    "Private by design — nothing leaves your Mac",
]

func loadShot(_ base: String) -> NSImage? {
    for ext in ["png", "jpg", "jpeg", "PNG", "JPG"] {
        let path = "\(inDir)/\(base).\(ext)"
        if FileManager.default.fileExists(atPath: path) {
            return NSImage(contentsOfFile: path)
        }
    }
    return nil
}

var made = 0
for i in 1...6 {
    guard let shot = loadShot("\(i)") else { continue }
    let caption = captions[i - 1]

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { continue }
    rep.size = NSSize(width: W, height: H)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // Background gradient (dark navy, top -> bottom)
    let gradient = NSGradient(
        starting: NSColor(srgbRed: 0.063, green: 0.094, blue: 0.165, alpha: 1),
        ending:   NSColor(srgbRed: 0.027, green: 0.043, blue: 0.078, alpha: 1)
    )
    gradient?.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -90)

    // Caption near the top (AppKit origin is bottom-left)
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.lineBreakMode = .byWordWrapping
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 62, weight: .semibold),
        .foregroundColor: NSColor.white,
        .paragraphStyle: style,
    ]
    let capRect = NSRect(x: 140, y: H - 260, width: W - 280, height: 170)
    (caption as NSString).draw(in: capRect, withAttributes: attrs)

    // Screenshot: fit (no upscaling), centered in the area below the caption
    let pixelW = CGFloat(shot.representations.first?.pixelsWide ?? Int(shot.size.width))
    let pixelH = CGFloat(shot.representations.first?.pixelsHigh ?? Int(shot.size.height))
    let maxW = W - 480, maxH: CGFloat = 1040
    let scale = min(maxW / pixelW, maxH / pixelH, 1.0)
    let dw = pixelW * scale, dh = pixelH * scale
    let dx = (W - dw) / 2
    let dy = ((H - 280) - dh) / 2

    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
    shadow.shadowBlurRadius = 38
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()

    shot.draw(in: NSRect(x: dx, y: dy, width: dw, height: dh),
              from: .zero, operation: .sourceOver, fraction: 1.0)

    NSGraphicsContext.restoreGraphicsState()

    guard let data = rep.representation(using: .png, properties: [:]) else { continue }
    let outPath = "\(outDir)/\(i).png"
    try? data.write(to: URL(fileURLWithPath: outPath))
    print("✓ \(outPath)  —  \"\(caption)\"")
    made += 1
}

print("")
if made == 0 {
    print("No captures found in: \(inDir)")
    print("Save your shots as 1.png … 6.png (shot-list order), then re-run.")
} else {
    print("Done — \(made) screenshot(s) at \(Int(W))×\(Int(H)) in: \(outDir)")
}
