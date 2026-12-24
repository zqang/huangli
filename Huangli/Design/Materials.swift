import SwiftUI

/// 磁青绫: the deep blue silk on the cover of a palace edition. It is behind everything.
struct Silk: View {
    var color = Color.board, deep = Color.boardDeep
    var body: some View {
        color.colorEffect(ShaderLibrary.silk(.color(deep))).accessibilityHidden(true)
    }
}

/// 紫檀, the wood of fine cabinets, with the grain from left to right.
struct Rosewood: View {
    var body: some View {
        Color.wood.colorEffect(ShaderLibrary.wood(.color(.woodDeep))).accessibilityHidden(true)
    }
}

extension View {
    /// Paper lies on the silk: a sharp shadow where they touch, and a soft one from the room.
    func liesOnBoard() -> some View {
        shadow(color: .black.opacity(0.35), radius: 1, y: 0.5).shadow(color: .black.opacity(0.32), radius: 16, y: 10)
    }
}

extension Shape {
    /// Fine paper, below the print. Its two sides are a little darker, where the light of the room falls off.
    func paper(_ color: Color) -> some View {
        fill(color).overlay {
            fill(LinearGradient(stops: [.init(color: .stain.opacity(0.13), location: 0), .init(color: .clear, location: 0.09),
                                        .init(color: .clear, location: 0.91), .init(color: .stain.opacity(0.13), location: 1)], startPoint: .leading, endPoint: .trailing))
        }
    }

    /// The paper itself, on top of the print: the lines of its mould, a few fibres, and small places without ink. `Tools/make-paper.swift` draws the tile.
    func worn() -> some View {
        fill(.image(Image(.paperGrain))).allowsHitTesting(false).accessibilityHidden(true)
    }
}

extension ShapeStyle where Self == Shader {
    static func sealPaste(_ ink: Color) -> Shader { ShaderLibrary.sealPaste(.color(ink)) }
}

/// 版框: the border of a page in a block-printed book, thick outside and thin inside.
struct PageFrame: View {
    var ink = Color.rule
    var body: some View {
        ZStack {
            Rectangle().strokeBorder(ink, lineWidth: 1.5)
            Rectangle().strokeBorder(ink, lineWidth: 0.5).padding(3.6)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
    /// From the outer edge of the thick line to the inner edge of the thin one.
    static let width = 4.1
}

/// 文武线: the thick and the thin rule between two parts of a page.
struct PrintRule: View {
    var ink = Color.rule
    var body: some View {
        VStack(spacing: 1.8) {
            Rectangle().frame(height: 1.3)
            Rectangle().frame(height: 0.5)
        }
        .foregroundStyle(ink)
        .accessibilityHidden(true)
    }
}

/// 界行: the thin line between two columns or two rows.
struct ThinRule: View {
    var isUpright = false
    var body: some View {
        Rectangle().fill(Color.rule).frame(width: isUpright ? 0.6 : nil, height: isUpright ? nil : 0.6).accessibilityHidden(true)
    }
}
