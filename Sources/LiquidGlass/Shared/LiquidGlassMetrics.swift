//
//  LiquidGlassMetrics.swift
//  LiquidGlass
//

import CoreGraphics

/// Geometry values shared by the renderers, so the SwiftUI, AppKit and UIKit
/// implementations stay in step.
enum LiquidGlassMetrics {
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
