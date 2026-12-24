import SwiftUI

/// Curls a page from its bottom-right corner. The page must hold only SwiftUI drawing: no scroll views.
@Animatable struct Curl: ViewModifier {
    var x: CGFloat
    var y: CGFloat
    @AnimatableIgnored var size: CGSize
    @AnimatableIgnored var paper: Color

    /// Room for the flap to pass the edge of the page.
    private static let margin: CGFloat = 40

    init(_ pull: CGSize, size: CGSize, paper: Color) {
        x = pull.width
        y = pull.height
        self.size = size
        self.paper = paper
    }

    func body(content: Content) -> some View {
        content
            .padding(Self.margin)
            // Without this the shader curls the paper and each word on its own, and the flat words print over the flap.
            .compositingGroup()
            .layerEffect(
                ShaderLibrary.pageCurl(.float4(Self.margin, Self.margin, size.width, size.height), .float2(x, y), .float(30), .color(paper)),
                // The layer grows by this much on each side, and it must stay under the 8192-pixel texture limit.
                maxSampleOffset: size,
                isEnabled: size != .zero)
            .padding(-Self.margin)
    }
}

/// Turns a leaf over. The back is hidden until the leaf is edge-on.
@Animatable struct Turn: ViewModifier {
    var degrees: Double
    @AnimatableIgnored var isBack: Bool
    func body(content: Content) -> some View {
        let showsBack = degrees > 90
        content
            .rotation3DEffect(.degrees(isBack ? degrees - 180 : degrees), axis: (0, 1, 0), perspective: 0.35)
            .opacity(showsBack == isBack ? 1 : 0)
            .allowsHitTesting(showsBack == isBack)
            .accessibilityHidden(showsBack != isBack)
    }
}
