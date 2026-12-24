#!/usr/bin/env swift
// Draws the paper of the app as a tile that repeats without a seam. It lies on top of the print, so solid ink shows it too.
// Light: 开化纸, the fine ivory paper of the palace press. Dark: 磁青纸, the indigo paper of sutras in gold ink.
// Both have the lines of the mould, thin fibres, and specks where the ink did not reach the paper.
// Run: swift Tools/make-paper.swift
import AppKit

struct Dice: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

let side = 402.0, scale = 3.0  // points, pixels per point
let folder = URL(filePath: CommandLine.arguments[0]).deletingLastPathComponent().appending(path: "../Huangli/Assets.xcassets/PaperGrain.imageset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

typealias RGB = (Double, Double, Double)
let brown: RGB = (0.36, 0.20, 0.06), paper: RGB = (0.945, 0.910, 0.831), white: RGB = (1, 0.99, 0.96), pale: RGB = (0.62, 0.72, 0.90), indigo: RGB = (0.086, 0.114, 0.176)

func draw(to name: String, _ paint: (CGContext, inout Dice) -> Void) throws {
    var dice = Dice(state: 8)
    let pixels = Int(side * scale)
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: scale, y: scale)
    c.setLineCap(.round)
    paint(c, &dice)
    let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
    try png.write(to: folder.appending(path: name))
}

func ink(_ c: RGB, _ a: Double) -> CGColor { CGColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: a) }

/// Draws at all places where the shape comes back in from the other side of the tile.
func wrapped(_ c: CGContext, _ body: () -> Void) {
    for dx in [-side, 0, side] { for dy in [-side, 0, side] { c.saveGState(); c.translateBy(x: dx, y: dy); body(); c.restoreGState() } }
}

func clouds(_ c: CGContext, _ dice: inout Dice, _ color: RGB, count: Int, radius: ClosedRange<Double>, strength: ClosedRange<Double>) {
    for _ in 0..<count {
        let at = CGPoint(x: .random(in: 0..<side, using: &dice), y: .random(in: 0..<side, using: &dice)), r = Double.random(in: radius, using: &dice), a = Double.random(in: strength, using: &dice)
        let cloud = CGGradient(colorsSpace: nil, colors: [ink(color, a), ink(color, a * 0.7), ink(color, 0)] as CFArray, locations: [0, 0.5, 1])!
        wrapped(c) { c.drawRadialGradient(cloud, startCenter: at, startRadius: 0, endCenter: at, endRadius: r, options: []) }
    }
}

/// Specks come in groups, because paper is rough in places.
func specks(_ c: CGContext, _ dice: inout Dice, _ color: RGB, groups: Int, each: Int, size: ClosedRange<Double>, strength: ClosedRange<Double>) {
    for _ in 0..<groups {
        let x = Double.random(in: 0..<side, using: &dice), y = Double.random(in: 0..<side, using: &dice), spread = Double.random(in: 12...60, using: &dice)
        for _ in 0..<each {
            let d = pow(Double.random(in: 0...1, using: &dice), 0.7) * spread, angle = Double.random(in: 0..<(2 * .pi), using: &dice)
            let w = pow(Double.random(in: 0...1, using: &dice), 3) * (size.upperBound - size.lowerBound) + size.lowerBound
            let at = CGRect(x: (x + cos(angle) * d + side).truncatingRemainder(dividingBy: side), y: (y + sin(angle) * d + side).truncatingRemainder(dividingBy: side), width: w * .random(in: 0.7...1.8, using: &dice), height: w)
            c.setFillColor(ink(color, .random(in: strength, using: &dice)))
            c.fillEllipse(in: at)
        }
    }
}

/// Thin fibres of the bark, short and nearly straight.
func fibres(_ c: CGContext, _ dice: inout Dice, _ color: RGB, count: Int, strength: ClosedRange<Double>) {
    for _ in 0..<count {
        let at = CGPoint(x: .random(in: 0..<side, using: &dice), y: .random(in: 0..<side, using: &dice))
        let angle = Double.random(in: 0..<(2 * .pi), using: &dice), length = pow(Double.random(in: 0...1, using: &dice), 2) * 16 + 3, bend = Double.random(in: -0.2...0.2, using: &dice) * length
        c.setStrokeColor(ink(color, .random(in: strength, using: &dice)))
        c.setLineWidth(.random(in: 0.25...0.5, using: &dice))
        wrapped(c) {
            c.move(to: at)
            c.addQuadCurve(to: CGPoint(x: at.x + cos(angle) * length, y: at.y + sin(angle) * length), control: CGPoint(x: at.x + cos(angle) * length / 2 - sin(angle) * bend, y: at.y + sin(angle) * length / 2 + cos(angle) * bend))
            c.strokePath()
        }
    }
}

/// The mould: fine bamboo strips, and the threads that hold them.
func mould(_ c: CGContext, _ dice: inout Dice, _ color: RGB, strips: ClosedRange<Double>, threads: Double) {
    for i in 0..<268 {
        c.setFillColor(ink(color, .random(in: strips, using: &dice)))
        c.fill(CGRect(x: 0, y: Double(i) * 1.5, width: side, height: 0.6))
    }
    for i in 0..<14 {
        c.setFillColor(ink(color, threads))
        c.fill(CGRect(x: Double(i) * side / 14, y: 0, width: 0.6, height: side))
    }
}

try draw(to: "light@3x.png") { c, dice in
    mould(c, &dice, brown, strips: 0.006...0.030, threads: 0.035)
    clouds(c, &dice, brown, count: 50, radius: 30...90, strength: 0.004...0.014)
    clouds(c, &dice, white, count: 60, radius: 16...60, strength: 0.01...0.03)
    fibres(c, &dice, brown, count: 170, strength: 0.05...0.13)
    specks(c, &dice, paper, groups: 40, each: 50, size: 0.2...0.7, strength: 0.2...0.5)
}

try draw(to: "dark@3x.png") { c, dice in
    mould(c, &dice, pale, strips: 0.004...0.018, threads: 0.022)
    clouds(c, &dice, pale, count: 50, radius: 30...90, strength: 0.004...0.014)
    fibres(c, &dice, pale, count: 170, strength: 0.03...0.09)
    specks(c, &dice, indigo, groups: 40, each: 50, size: 0.2...0.7, strength: 0.2...0.5)
}
