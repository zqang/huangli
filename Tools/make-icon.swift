#!/usr/bin/env swift
// Draws the app icon: the cover of a fine old book, deep blue silk with a sewn edge and a pasted title label.
// Run: swift Tools/make-icon.swift
import AppKit

let side = 1024.0
let c = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func color(_ hex: Int, _ a: Double = 1) -> CGColor { CGColor(srgbRed: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: a) }

c.setFillColor(color(0x1F2B45)); c.fill(CGRect(x: 0, y: 0, width: side, height: side))
// The woven figure of the silk, large enough for a small icon: double lozenges with a flower in each one.
let cell = CGSize(width: 204.8, height: 284.0)
c.setStrokeColor(color(0x293859)); c.setFillColor(color(0x293859))
for row in -1...8 {
    for column in -1...10 {
        let middle = CGPoint(x: Double(column) * cell.width / 2, y: Double(row) * cell.height / 2)
        guard (row + column).isMultiple(of: 2) else { continue }
        for (inset, width) in [(0.0, 7.0), (15.0, 3.0)] {
            let w = cell.width / 2 - inset, h = cell.height / 2 - inset * cell.height / cell.width
            c.setLineWidth(width)
            c.addLines(between: [CGPoint(x: middle.x - w, y: middle.y), CGPoint(x: middle.x, y: middle.y + h), CGPoint(x: middle.x + w, y: middle.y), CGPoint(x: middle.x, y: middle.y - h)])
            c.closePath(); c.strokePath()
        }
        for (x, y) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] { c.fillEllipse(in: CGRect(x: middle.x + x * 15 - 12, y: middle.y + y * 15 - 12, width: 24, height: 24)) }
    }
}

// The sewn edge is on the right, as on every old Chinese book.
let seam = 846.0, holes = [90.0, 371, 653, 934]
let thread = CGMutablePath()
thread.move(to: CGPoint(x: seam, y: -20)); thread.addLine(to: CGPoint(x: seam, y: side + 20))
for y in holes { thread.move(to: CGPoint(x: seam, y: y)); thread.addLine(to: CGPoint(x: side + 20, y: y)) }
c.saveGState(); c.translateBy(x: 4, y: -8); c.setLineWidth(22); c.setStrokeColor(color(0x000000, 0.4)); c.addPath(thread); c.strokePath(); c.restoreGState()
c.setLineWidth(8); c.setStrokeColor(color(0xE9DBBB))
for strand in [-7.0, 7] { c.saveGState(); c.translateBy(x: strand, y: strand); c.addPath(thread); c.strokePath(); c.restoreGState() }

let label = CGRect(x: 150, y: 92, width: 460, height: 840)
c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: color(0x000000, 0.55)); c.setFillColor(color(0xF1E8D4)); c.fill(label); c.restoreGState()
c.setStrokeColor(color(0x1E1815))
c.setLineWidth(12); c.stroke(label.insetBy(dx: 32, dy: 32))
c.setLineWidth(4); c.stroke(label.insetBy(dx: 50, dy: 50))

NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
let font = NSFont(name: "STKaitiSC-Bold", size: 330)!
for (i, word) in ["黄", "历"].enumerated() {
    let text = NSAttributedString(string: word, attributes: [.font: font, .foregroundColor: NSColor(cgColor: color(0x1E1815))!])
    let box = CTLineGetBoundsWithOptions(CTLineCreateWithAttributedString(text), .useGlyphPathBounds)
    c.textPosition = CGPoint(x: label.midX - box.midX, y: (i == 0 ? 682 : 342) - box.midY)
    CTLineDraw(CTLineCreateWithAttributedString(text), c)
}
let out = URL(filePath: CommandLine.arguments[0]).deletingLastPathComponent().appending(path: "../Huangli/Assets.xcassets/AppIcon.appiconset/icon.png")
try NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: out)
