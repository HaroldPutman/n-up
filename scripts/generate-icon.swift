import AppKit
import Foundation

let size = 1024
let outputPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "AppIcon-1024.png"

let canvas = NSRect(x: 0, y: 0, width: size, height: size)
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Could not create bitmap.\n", stderr)
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

NSColor.clear.setFill()
NSBezierPath(rect: canvas).fill()

let sheetInset = CGFloat(size) * 0.14
let sheetRect = NSRect(
    x: sheetInset,
    y: sheetInset,
    width: CGFloat(size) - (2 * sheetInset),
    height: CGFloat(size) - (2 * sheetInset)
)
let sheetPath = NSBezierPath(roundedRect: sheetRect, xRadius: 72, yRadius: 72)
NSColor.white.setFill()
sheetPath.fill()

let gap = CGFloat(size) * 0.012
let tileInset = CGFloat(size) * 0.20
let tileArea = NSRect(
    x: tileInset,
    y: tileInset,
    width: CGFloat(size) - (2 * tileInset),
    height: CGFloat(size) - (2 * tileInset)
)
let tileWidth = (tileArea.width - gap) / 2
let tileHeight = (tileArea.height - gap) / 2
let tileColor = NSColor(calibratedRed: 0.48, green: 0.49, blue: 0.52, alpha: 1)

for row in 0..<2 {
    for column in 0..<2 {
        let rect = NSRect(
            x: tileArea.minX + (CGFloat(column) * (tileWidth + gap)),
            y: tileArea.minY + (CGFloat(1 - row) * (tileHeight + gap)),
            width: tileWidth,
            height: tileHeight
        )
        let tilePath = NSBezierPath(roundedRect: rect, xRadius: 18, yRadius: 18)
        tileColor.setFill()
        tilePath.fill()
    }
}

NSGraphicsContext.restoreGraphicsState()

guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Could not encode PNG.\n", stderr)
    exit(1)
}

do {
    try pngData.write(to: URL(fileURLWithPath: outputPath))
    print("Wrote \(outputPath)")
} catch {
    fputs("Could not write PNG: \(error)\n", stderr)
    exit(1)
}
