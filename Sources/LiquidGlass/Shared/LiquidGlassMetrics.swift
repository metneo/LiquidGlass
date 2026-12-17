//
//  LiquidGlassMetrics.swift
//  LiquidGlass
//

import CoreGraphics

/// Geometry values shared by the renderers, so the SwiftUI, AppKit and UIKit
/// implementations stay in step.
enum LiquidGlassMetrics {
    /// Scale applied to the v27 highlight peak in dark appearance — both the
    /// straight-edge lens and the circle outline.
    ///
    /// The highlight is composited with an additive blend, so the same stroke
    /// color reads hotter over the dark glass than over the light one. Scaling
    /// the peak keeps the bright center of the lens (and the top/bottom of the
    /// circle) from becoming a hot line. `1` keeps the light-appearance peak;
    /// lower values soften it.
    static let darkV27PeakScale: Double = 0.6

    /// Scale applied to the v27 highlight peak in light appearance.
    ///
    /// The Core Graphics renderer approximates SwiftUI's 0.2 pt stroke blur
    /// with a tight additive tap kernel that stays essentially crisp. Lighting
    /// the same 0.75 white peak as SwiftUI, unblurred, over the light frosted
    /// material reads as a hotter line than the SwiftUI renderer's blurred
    /// stroke. Scaling the light peak keeps the lens center (and the circle's
    /// top/bottom) from becoming a hot white band. `1` keeps the SwiftUI peak;
    /// lower values soften it. Only the Core Graphics renderer (AppKit/UIKit)
    /// uses this; the SwiftUI renderer keeps the full peak and its 0.2 pt blur.
    static let lightV27PeakScale: Double = 0.6

    /// Inset applied to the v27 highlight stroke in light appearance, in points.
    ///
    /// The highlight is stroked *centered* on its path, so half of the line
    /// falls outside the shape. Insetting by half the line width places the
    /// stroke's outer edge exactly on the glass edge instead of letting it
    /// spill (and get clipped) past it. Dark appearance leaves the stroke
    /// centered on the edge. The SwiftUI v27 renderer and the Core Graphics
    /// renderer used by the AppKit and UIKit hosts apply this same rule.
    static let highlightInset: CGFloat = 0.5
}
