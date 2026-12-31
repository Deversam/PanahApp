//
//  HiddifyLogo.swift
//  HiddifyWidget
//
//  The PanahGozar arch mark as a shape, from the logo kit, as the app's
//  connect button draws it, so the widget needs no image. The road always
//  exits to the right and the mark is never mirrored, even in Persian.
//

import SwiftUI

struct HiddifyLogo: View {
    var style: AnyShapeStyle = AnyShapeStyle(Palette.brand)

    var body: some View {
        ZStack {
            LogoPart(index: 0).fill(style)
            LogoPart(index: 1).fill(style)
        }
        .aspectRatio(1, contentMode: .fit)
        // a mark, not text: never mirrored in a right-to-left language
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

private struct LogoPart: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        // Logo-kit symbol in its 256-unit space, scaled to fit.
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x / 256 * rect.width, y: rect.minY + y / 256 * rect.height)
        }
        func r(_ v: CGFloat) -> CGFloat { v / 256 * rect.width }
        var path = Path()
        if index == 0 {
            // Arch: M32 224 V128 A96 96 0 0 1 224 128 H168 A72 72 0 0 0 96 200 V224 Z
            path.move(to: p(32, 224))
            path.addLine(to: p(32, 128))
            path.addArc(center: p(128, 128), radius: r(96),
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
            path.addLine(to: p(168, 128))
            path.addArc(center: p(168, 200), radius: r(72),
                        startAngle: .degrees(-90), endAngle: .degrees(180), clockwise: true)
            path.addLine(to: p(96, 224))
            path.closeSubpath()
        } else {
            // Road exiting right: M136 224 V200 A32 32 0 0 1 168 168 H224 V224 Z
            path.move(to: p(136, 224))
            path.addLine(to: p(136, 200))
            path.addArc(center: p(168, 200), radius: r(32),
                        startAngle: .degrees(180), endAngle: .degrees(-90), clockwise: true)
            path.addLine(to: p(224, 168))
            path.addLine(to: p(224, 224))
            path.closeSubpath()
        }
        return path
    }
}
