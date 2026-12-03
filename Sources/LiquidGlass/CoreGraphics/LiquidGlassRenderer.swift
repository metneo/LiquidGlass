//
//  LiquidGlassRenderer.swift
//  LiquidGlass
//
//  Quartz-only drawing for the Liquid Glass look, shared by the AppKit and
//  UIKit host views. No SwiftUI.
//

import CoreGraphics
import Foundation

#if canImport(CoreGraphics)

/// One color + location pair of an angular or linear gradient.
/// Mirrors SwiftUI's `Gradient.Stop` without importing SwiftUI.
struct GradientStop {
    /// The color at this stop.
    var color: CGColor
    /// Normalized location along the gradient (0…1).
    var location: CGFloat
}

/// Quartz-only renderer for the Liquid Glass effect.
///
/// Re-implements the drawing performed by the SwiftUI v26/v27 renderers —
/// neutral highlight for untinted glass (or the tinted body for tinted glass),
/// decorative outline strokes and full-outline border — using nothing but Core
/// Graphics. The frosted backdrop is *not* drawn here:
/// the host ``LiquidGlassView`` (AppKit or UIKit) owns a system material/blur
/// view clipped to the shape, and this renderer paints the accent layers on
/// top of it.
///
/// Coordinate convention: Core Graphics “y up” with the origin at the
/// bottom-left of the drawing rectangle. Both host views normalize their
/// context to that convention before calling ``draw(in:size:)``.
public struct LiquidGlassRenderer {
    /// Which decorative outline style to render.
    public enum Style: Equatable, Sendable {
        /// Platform 26 look: full angular-gradient outline.
        case v26
        /// Platform 27 look: horizontal lens highlight plus gray border.
        case v27
    }

    // MARK: - Configuration

    /// The glass backing shape.
    public var shape: LiquidGlassShape
    /// Optional tint color. When `nil` the highlight/wash stay neutral.
    public var tint: CGColor?
    /// Gloss intensity of the highlight (0…1).
    public var opacity: CGFloat
    /// Decorative outline style.
    public var style: Style
    /// Whether the dark appearance palette should be used.
    public var isDark: Bool
    /// Whether to draw the inactive stand-in instead of the glass effect.
    ///
    /// While the host window is inactive, the accent layers lose the contrast
    /// that makes the glass read as glass. The hosts therefore swap the whole
    /// effect for the flat, opaque neutral treatment inactive system controls
    /// use — the same stand-in SwiftUI renders via `InactiveGlass`.
    public var isInactive: Bool

    // MARK: - Initializer

    public init(
        shape: LiquidGlassShape,
        tint: CGColor? = nil,
        opacity: CGFloat = 0.6,
        style: Style = .v26,
        isDark: Bool = false,
        isInactive: Bool = false
    ) {
        self.shape = shape
        self.tint = tint
        self.opacity = opacity
        self.style = style
        self.isDark = isDark
        self.isInactive = isInactive
    }

    // MARK: - Public API

    /// Draws the entire glass effect into `context`, covering `size`.
    ///
    /// The caller is responsible for a context whose user space uses the
    /// renderer's “y up” convention and already lets the shape's frosted
    /// backdrop show through beneath (typically an `NSVisualEffectView` on
    /// macOS or a `UIVisualEffectView` on iOS/tvOS).
    ///
    /// - Parameter shapeRect: The rectangle the glass shape occupies within
    ///   `context`, in points. Pass a rect inset from the drawable bounds to
    ///   leave a bleed margin around the shape, so centered strokes can render
    ///   their outer half (as SwiftUI's unclipped strokes do). Defaults to the
    ///   full `size`.
    public func draw(in context: CGContext, size: CGSize, shapeRect: CGRect? = nil) {
        let shapeBounds = shapeRect ?? CGRect(origin: .zero, size: size)
        guard shapeBounds.width.isFinite, shapeBounds.width > 0,
              shapeBounds.height.isFinite, shapeBounds.height > 0 else { return }
        let path = shape.path(in: shapeBounds)

        // The inactive stand-in replaces the entire effect — material, tint,
        // highlight, and outline — with an opaque fill and a hairline border.
        if isInactive {
            drawInactive(context, path: path)
            return
        }

        let strokeBase = baseStrokeColor()

        // Matches the SwiftUI renderers: untinted glass gets a luminous neutral
        // sheen; tinted glass uses the tint as its body color, with an additive
        // lift in dark appearance and a faint specular sheen on top.
        if tint == nil {
            drawShapeFill(context, path: path, color: highlightFillColor())
        } else {
            drawShapeFill(context, path: path, color: tintWashColor())
            drawShapeFill(context, path: path, color: tintLiftColor(), blendMode: .plusLighter)
            drawShapeFill(context, path: path, color: tintedSheenColor())
        }

        switch style {
        case .v26:
            drawV26Stroke(context, bounds: shapeBounds, path: path, strokeBase: strokeBase)
        case .v27:
            drawV27Outline(context, bounds: shapeBounds, path: path, strokeBase: strokeBase)
        }
    }

    // MARK: - Inactive stand-in

    /// Draws the flat, opaque treatment used while the host window is
    /// inactive, mirroring SwiftUI's `InactiveGlass`.
    ///
    /// The fill is fully opaque so content stacked underneath cannot show
    /// through, and tint/style/opacity are intentionally ignored. The 1 pt
    /// border is a centered stroke, so its outer half renders in the host's
    /// bleed margin exactly as SwiftUI's unclipped `.stroke` does.
    private func drawInactive(_ context: CGContext, path: CGPath) {
        context.saveGState()
        context.addPath(path)
        context.setFillColor(inactiveFillColor)
        context.fillPath()
        context.restoreGState()

        context.saveGState()
        context.addPath(path)
        context.setStrokeColor(inactiveBorderColor)
        context.setLineWidth(1)
        context.strokePath()
        context.restoreGState()
    }

    /// Opaque neutral fill: near-white gray in light appearance, a slightly
    /// lifted dark gray in dark appearance (matching `InactiveGlass`).
    ///
    /// Created in sRGB — not device gray — so the values match SwiftUI's
    /// `Color(white:)`, which is sRGB.
    private var inactiveFillColor: CGColor {
        inactiveGray(isDark ? 0.21 : 0.94)
    }

    /// Hairline bezel border, just darker (light) or lighter (dark) than the
    /// fill so the shape still reads against the window background.
    private var inactiveBorderColor: CGColor {
        inactiveGray(isDark ? 0.11 : 0.78)
    }

    /// An opaque sRGB gray, matching SwiftUI's `Color(white:)` color space.
    private func inactiveGray(_ white: CGFloat) -> CGColor {
        CGColor(srgbRed: white, green: white, blue: white, alpha: 1)
    }

    // MARK: - Base fills

    /// The tint as the glass body color (`tint × 0.92` in light appearance,
    /// `tint × 0.72` in dark), matching the SwiftUI renderers.
    private func tintWashColor() -> CGColor? {
        guard let tint = tint, tint.alpha > 0 else { return nil }
        return Self.withAlpha(tint, tint.alpha * (isDark ? 0.72 : 0.92))
    }

    /// Additive tint lift for dark appearance (`tint × 0.3`), keeping the
    /// tinted body as luminous as the native glass.
    private func tintLiftColor() -> CGColor? {
        guard isDark, let tint = tint, tint.alpha > 0 else { return nil }
        return Self.withAlpha(tint, tint.alpha * 0.3)
    }

    /// Faint white specular sheen over the tint (`× 0.06` light, `× 0.18`
    /// dark, scaled by `opacity`).
    private func tintedSheenColor() -> CGColor {
        CGColor(gray: 1, alpha: (isDark ? 0.18 : 0.06) * opacity)
    }

    /// The neutral sheen that brightens untinted glass
    /// (`highlightColor.opacity(0.75)`).
    ///
    /// White in both appearances — a dark sheen would darken the glass body,
    /// while the native glass reads lighter than its backdrop.
    private func highlightFillColor() -> CGColor {
        let gloss = (isDark ? 0.55 : 1.0) * opacity
        let alpha = gloss * 0.75
        return CGColor(gray: 1, alpha: alpha)
    }

    private func drawShapeFill(
        _ context: CGContext, path: CGPath, color: CGColor?, blendMode: CGBlendMode = .normal
    ) {
        guard let color = color else { return }
        context.saveGState()
        // Fill the path directly. Clipping to it first would clear the current
        // path (`CGContext.clip()` resets it), leaving `fillPath()` with
        // nothing to paint.
        context.addPath(path)
        context.setFillColor(color)
        context.setBlendMode(blendMode)
        context.fillPath()
        context.restoreGState()
    }

    /// Base outline color, matching each renderer's `strokeColor`.
    ///
    /// Dark appearance uses white so the rim stays clearly visible over the
    /// dark body (the previous mid-gray at low alpha read as almost no edge).
    /// Tinted dark glass also uses white; light appearance keeps the tint hue
    /// for tinted glass.
    private func baseStrokeColor() -> CGColor {
        if isDark {
            return CGColor(gray: 1, alpha: 0.5)
        }
        if let tint = tint {
            return Self.withAlpha(tint, tint.alpha * 0.3)
        }
        return CGColor(gray: 1, alpha: 1)
    }

    // MARK: - V26 outline (angular gradient)

    private func drawV26Stroke(
        _ context: CGContext, bounds: CGRect, path: CGPath, strokeBase: CGColor
    ) {
        // Match SwiftUI's stop alphas exactly. The rim is clipped inside the
        // shape (SwiftUI's centered stroke leaves half outside), but the inner
        // band must keep the same color as SwiftUI's inner half.
        let high = Self.withAlpha(strokeBase, strokeBase.alpha * 0.7)
        let low = Self.withAlpha(strokeBase, strokeBase.alpha * 0.1)
        let (swiftUIStartAngle, mid1, mid2) = v26AngleParameters(bounds: bounds)

        let stops = [
            GradientStop(color: high, location: 0),
            GradientStop(color: low, location: mid1),
            GradientStop(color: high, location: 0.5),
            GradientStop(color: low, location: mid2),
            GradientStop(color: high, location: 1),
        ]
        let radius = sqrt(bounds.width * bounds.width + bounds.height * bounds.height)

        context.saveGState()
        // Match SwiftUI's centered, unclipped 1 pt stroke exactly (half the
        // line falls outside the shape). The decoration view's bleed margin
        // leaves room for the outer half, so this needs no shape clip — and
        // doubling the width instead would make the rim twice as thick (and
        // therefore much brighter) than the SwiftUI renderer's.
        Self.clipStrokedPath(context, path: path, lineWidth: 1, blendMode: .normal)
        // SwiftUI measures angular-gradient angles in its y-down coordinate
        // space; this renderer draws y-up. Mirror the start angle and the
        // sweep direction so the highlight lands in the same visual corner.
        Self.drawConicGradient(
            in: context,
            stops: stops,
            center: CGPoint(x: bounds.midX, y: bounds.midY),
            radius: radius,
            startAngle: -swiftUIStartAngle,
            sweep: -1
        )
        context.restoreGState()
    }

    /// Angle parameters for the angular outline, from the same geometry the
    /// SwiftUI renderer computes for each shape.
    private func v26AngleParameters(bounds: CGRect) -> (startAngle: CGFloat, mid1: CGFloat, mid2: CGFloat) {
        let radius: CGFloat
        switch shape {
        case .roundedRect(let cornerRadius):
            radius = min(max(cornerRadius, 0), min(bounds.width, bounds.height) / 2)
        case .capsule:
            radius = bounds.height / 2
        case .circle:
            return (.pi + .pi / 4, 0.25, 0.75)
        }

        let halfWidth = bounds.width / 2
        let halfHeight = bounds.height / 2
        let horizontalGap = halfWidth - radius
        let verticalGap = halfHeight - radius
        let sqrt2: CGFloat = 1.4142135623730951

        let cornerDistance = sqrt2 * verticalGap + radius
        let gapDifference = horizontalGap - verticalGap
        let t1 = sqrt2 * cornerDistance
        let t2 = cornerDistance * cornerDistance + gapDifference * gapDifference
            + sqrt2 * cornerDistance * gapDifference
        guard t2 > 0 else { return (.pi, 0.25, 0.75) } // degenerate (square) bounds

        let t = t1 / (2 * sqrt(t2))
        let alpha = asin(min(max(t, -1), 1))
        let startAngle = .pi + alpha
        let mid1 = (.pi - 2 * alpha) / (2 * .pi)
        return (startAngle, mid1, 0.5 + mid1)
    }

    // MARK: - V27 outline (lens highlight + gray border)

    /// Visible thickness of the v27 lens (and circle) highlight, matching
    /// SwiftUI's `LiquidGlassV27.strokeLineWidth`.
    private static let lensLineWidth: CGFloat = 1.0

    /// Visible thickness of the full-outline gray border, matching SwiftUI's
    /// `LiquidGlassV27.borderStrokeLineWidth`.
    private static let borderLineWidth: CGFloat = 0.1

    /// Visible thickness of the dark rim on the vertical edges, matching
    /// SwiftUI's `LiquidGlassV27.verticalStrokeLineWidth`.
    private static let verticalRimLineWidth: CGFloat = 0.1

    /// Opacity applied to the v27 vertical rim in the platform renderers.
    ///
    /// SwiftUI composites the rim's black gradient over `.ultraThinMaterial`;
    /// Core Graphics blends the same alphas into the (brighter) AppKit/UIKit
    /// material, so the full-strength rim reads distinctly darker than the
    /// SwiftUI edge. Halving it keeps the vertical edges as subtle as SwiftUI's
    /// while preserving the curve's shape.
    private static let verticalRimOpacityScale: CGFloat = 0.5

    private func drawV27Outline(
        _ context: CGContext, bounds: CGRect, path: CGPath, strokeBase: CGColor
    ) {
        // SwiftUI draws this highlight inside the shape. A centered stroke
        // clipped to the shape reproduces that, so double the width to leave
        // the full band inside the bounds.
        let lineWidth = Self.lensLineWidth * 2

        context.saveGState()
        context.addPath(path)
        context.clip()
        switch shape {
        case .circle:
            let stops = [
                GradientStop(color: strokeBase, location: 0),
                GradientStop(color: Self.withAlpha(strokeBase, 0), location: 0.5),
                GradientStop(color: strokeBase, location: 1),
            ]
            // SwiftUI gives the circle outline the same additive blend and
            // 0.3 pt blur as the lens, so it uses the same tap loop.
            for tap in Self.lensBlurTaps {
                context.saveGState()
                context.translateBy(x: tap.dx, y: tap.dy)
                Self.clipStrokedPath(
                    context, path: path, lineWidth: lineWidth, blendMode: .plusLighter
                )
                context.setAlpha(tap.weight)
                Self.drawLinearGradient(
                    in: context,
                    stops: stops,
                    start: CGPoint(x: bounds.midX, y: bounds.maxY),
                    end: CGPoint(x: bounds.midX, y: bounds.minY)
                )
                context.restoreGState()
            }
        case .roundedRect(let cornerRadius):
            let radius = min(max(cornerRadius, 0), min(bounds.width, bounds.height) / 2)
            drawLensHighlight(context, bounds: bounds, cornerRadius: radius,
                              strokeBase: strokeBase, lineWidth: lineWidth)
        case .capsule:
            drawLensHighlight(context, bounds: bounds, cornerRadius: bounds.height / 2,
                              strokeBase: strokeBase, lineWidth: lineWidth)
        }
        context.restoreGState()

        // A rounded rect gets a dark rim on the vertical edges of the outer
        // stroke. It is drawn *before* the full-outline border, matching the
        // SwiftUI overlay order.
        if case .roundedRect(let cornerRadius) = shape {
            let radius = min(max(cornerRadius, 0), min(bounds.width, bounds.height) / 2)
            drawVerticalRim(context, bounds: bounds, cornerRadius: radius)
        }

        // Full-outline border, matching SwiftUI's centered hairline stroke. It
        // is drawn *unclipped* so its outer half renders in the host's bleed
        // margin.
        let border = CGColor(gray: 0, alpha: isDark ? 0.3 : 0.7)
        context.saveGState()
        context.addPath(path)
        context.setStrokeColor(border)
        context.setLineWidth(Self.borderLineWidth)
        context.strokePath()
        context.restoreGState()
    }

    /// The top/bottom “lens” highlight: a linear gradient (left-to-right,
    /// transparent at both ends) following only the straight edges of a
    /// rounded-rect-style outline, stopping at the corner tangents.
    ///
    /// The falloff comes from ``StrokeFalloff``, the same curve the SwiftUI
    /// renderer uses, so the AppKit and UIKit views match it.
    ///
    /// SwiftUI blurs this stroke by 0.3 pt; Core Graphics has no blur primitive
    /// for a gradient-filled stroke, so it is approximated by redrawing the
    /// stroke once per tap of a small tent filter (``lensBlurTaps``), each at a
    /// sub-pixel offset and partial alpha.
    private func drawLensHighlight(
        _ context: CGContext, bounds: CGRect, cornerRadius: CGFloat,
        strokeBase: CGColor, lineWidth: CGFloat
    ) {
        let edges = Self.horizontalEdgesPath(rect: bounds, cornerRadius: cornerRadius)
        let radius = min(cornerRadius, min(bounds.width, bounds.height) / 2)
        let cornerFraction = bounds.width > 0 ? Double(radius / bounds.width) : 0
        let stops = Self.lensHighlightStops(base: strokeBase, cornerFraction: cornerFraction)
        for tap in Self.lensBlurTaps {
            context.saveGState()
            context.translateBy(x: tap.dx, y: tap.dy)
            Self.clipStrokedPath(
                context, path: edges, lineWidth: lineWidth, blendMode: .plusLighter
            )
            context.setAlpha(tap.weight)
            Self.drawLinearGradient(
                in: context,
                stops: stops,
                start: CGPoint(x: bounds.minX, y: bounds.midY),
                end: CGPoint(x: bounds.maxX, y: bounds.midY)
            )
            context.restoreGState()
        }
    }

    /// Taps approximating SwiftUI's 0.3 pt blur of the lens stroke: a 3×3 tent
    /// sampled at ±0.15 pt, with weights that sum to 1.
    private static let lensBlurTaps: [(dx: CGFloat, dy: CGFloat, weight: CGFloat)] = {
        let step: CGFloat = 0.15
        var taps: [(dx: CGFloat, dy: CGFloat, weight: CGFloat)] = []
        for y in -1...1 {
            for x in -1...1 {
                let weight: CGFloat = x == 0 && y == 0 ? 0.25 : (x == 0 || y == 0 ? 0.125 : 0.0625)
                taps.append((dx: CGFloat(x) * step, dy: CGFloat(y) * step, weight: weight))
            }
        }
        return taps
    }()

    /// Opacity samples for the v27 lens highlight, taken across the stroke from
    /// the shared ``StrokeFalloff`` curve. The gradient interpolates linearly
    /// between them. `cornerFraction` fits the curve to the straight span so it
    /// reaches zero at each corner tangent.
    private static func lensHighlightStops(
        base: CGColor, cornerFraction: Double
    ) -> [GradientStop] {
        StrokeFalloff.sampledAlphas(cornerFraction: cornerFraction).map { sample in
            GradientStop(
                color: Self.withAlpha(base, base.alpha * CGFloat(sample.alpha)),
                location: CGFloat(sample.location)
            )
        }
    }

    /// Dark rim on the straight left and right edges of a rounded rect, the
    /// vertical counterpart of ``drawLensHighlight``.
    ///
    /// The ``StrokeFalloff`` curve at a high ``StrokeFalloff/verticalPower`` is
    /// fitted to the vertical straight span, so the rim stays near-solid along
    /// the edge (its low point is `0.7`, as in SwiftUI) and tapers only close
    /// to the corner tangents. Painted on a centered 0.1 pt stroke that
    /// straddles the outline, as in SwiftUI.
    ///
    /// The overall opacity is scaled by ``verticalRimOpacityScale`` so the rim
    /// reads as subtly over the platform material as it does in SwiftUI.
    private func drawVerticalRim(
        _ context: CGContext, bounds: CGRect, cornerRadius: CGFloat
    ) {
        let edges = Self.verticalEdgesPath(rect: bounds, cornerRadius: cornerRadius)
        let radius = min(cornerRadius, min(bounds.width, bounds.height) / 2)
        let cornerFraction = bounds.height > 0 ? Double(radius / bounds.height) : 0
        let base = CGColor(gray: 0, alpha: Self.verticalRimOpacityScale)
        let stops = StrokeFalloff.sampledAlphas(
            low: 0.7,
            high: 1,
            power: StrokeFalloff.verticalPower,
            cornerFraction: cornerFraction
        ).map { sample in
            GradientStop(
                color: Self.withAlpha(base, base.alpha * CGFloat(sample.alpha)),
                location: CGFloat(sample.location)
            )
        }
        context.saveGState()
        Self.drawLinearGradient(
            in: context,
            stops: stops,
            start: CGPoint(x: bounds.midX, y: bounds.maxY),
            end: CGPoint(x: bounds.midX, y: bounds.minY),
            strokedRegionOf: edges,
            lineWidth: Self.verticalRimLineWidth
        )
        context.restoreGState()
    }

    // MARK: - Gradient helpers

    /// Clips the context to the stroked region of `path` and sets the blend
    /// mode, so a subsequent gradient fill only paints the outline.
    private static func clipStrokedPath(
        _ context: CGContext, path: CGPath, lineWidth: CGFloat, blendMode: CGBlendMode
    ) {
        context.addPath(path)
        context.setLineWidth(lineWidth)
        context.setBlendMode(blendMode)
        context.replacePathWithStrokedPath()
        context.clip()
    }

    /// The straight top + bottom edges of a rounded-rect outline, stopping at
    /// the corner tangents so the lens highlight does not extend into the
    /// rounded corners. Mirrors SwiftUI's private `HorizontalEdges` shape in
    /// this file's y-up space.
    private static func horizontalEdgesPath(rect: CGRect, cornerRadius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let r = max(0, min(cornerRadius, min(rect.width, rect.height) / 2))
        let leading = rect.minX + r
        let trailing = rect.maxX - r

        // Straight edges only, left → right; the corner arcs are omitted.
        path.move(to: CGPoint(x: leading, y: rect.minY))
        path.addLine(to: CGPoint(x: trailing, y: rect.minY))
        path.move(to: CGPoint(x: leading, y: rect.maxY))
        path.addLine(to: CGPoint(x: trailing, y: rect.maxY))

        return path
    }

    /// The straight left + right edges of a rounded-rect outline, stopping at
    /// the corner tangents. Mirrors SwiftUI's private `VerticalEdges` shape.
    private static func verticalEdgesPath(rect: CGRect, cornerRadius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let r = max(0, min(cornerRadius, min(rect.width, rect.height) / 2))
        let top = rect.minY + r
        let bottom = rect.maxY - r

        // Straight edges only, top → bottom; the corner arcs are omitted.
        path.move(to: CGPoint(x: rect.minX, y: top))
        path.addLine(to: CGPoint(x: rect.minX, y: bottom))
        path.move(to: CGPoint(x: rect.maxX, y: top))
        path.addLine(to: CGPoint(x: rect.maxX, y: bottom))

        return path
    }

    private static func drawLinearGradient(
        in context: CGContext, stops: [GradientStop], start: CGPoint, end: CGPoint
    ) {
        guard stops.count >= 2 else { return }
        let colors = stops.map(\.color) as CFArray
        let locations = stops.map(\.location)
        guard let gradient: CGGradient = locations.withUnsafeBufferPointer({ buffer in
            CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: buffer.baseAddress
            )
        }) else { return }
        context.drawLinearGradient(gradient, start: start, end: end, options: [])
    }

    /// Draws a linear gradient restricted to the stroked region of `path`.
    private static func drawLinearGradient(
        in context: CGContext,
        stops: [GradientStop],
        start: CGPoint,
        end: CGPoint,
        strokedRegionOf path: CGPath,
        lineWidth: CGFloat
    ) {
        context.saveGState()
        clipStrokedPath(context, path: path, lineWidth: lineWidth, blendMode: .normal)
        drawLinearGradient(in: context, stops: stops, start: start, end: end)
        context.restoreGState()
    }

    /// Draws a conic (angular) gradient by filling many thin wedges sampled
    /// around `center`. CG has no native conic gradient, so SwiftUI's
    /// `AngularGradient` is reproduced the way Core Graphics can express it:
    /// for a thin outline the segment fan reads as smooth.
    ///
    /// Wedges abut exactly with no overlap: they are composited with
    /// `.plusLighter`, so any overlap would add alpha twice and show up as
    /// bright seams along the border.
    /// - Parameters:
    ///   - startAngle: Starting angle in this renderer's y-up space.
    ///   - sweep: `1` sweeps toward increasing angles, `-1` toward decreasing
    ///     angles (used to mirror SwiftUI's y-down angular direction).
    private static func drawConicGradient(
        in context: CGContext,
        stops: [GradientStop],
        center: CGPoint,
        radius: CGFloat,
        startAngle: CGFloat,
        sweep: CGFloat = 1
    ) {
        guard radius > 0, !stops.isEmpty else { return }
        let segmentCount = 240
        let step = sweep * 2 * .pi / CGFloat(segmentCount)
        for i in 0..<segmentCount {
            let a0 = startAngle + CGFloat(i) * step
            let a1 = a0 + step
            let t = (CGFloat(i) + 0.5) / CGFloat(segmentCount)
            context.setFillColor(Self.interpolate(stops: stops, at: t))
            context.move(to: center)
            context.addLine(to: CGPoint(x: center.x + radius * cos(a0), y: center.y + radius * sin(a0)))
            context.addLine(to: CGPoint(x: center.x + radius * cos(a1), y: center.y + radius * sin(a1)))
            context.closePath()
            context.fillPath()
        }
    }

    private static func interpolate(stops: [GradientStop], at t: CGFloat) -> CGColor {
        let t = min(max(t, 0), 1)
        guard stops.count > 1 else { return stops.first?.color ?? CGColor(gray: 0, alpha: 1) }
        var lower = stops[0]
        var upper = stops[stops.count - 1]
        for i in 0..<(stops.count - 1) {
            let a = stops[i], b = stops[i + 1]
            if t >= a.location, t <= b.location { lower = a; upper = b; break }
        }
        let span = upper.location - lower.location
        let f = span > 0 ? (t - lower.location) / span : 0
        return lerp(lower.color, upper.color, f)
    }

    private static func lerp(_ a: CGColor, _ b: CGColor, _ t: CGFloat) -> CGColor {
        guard t > 0 else { return a }
        guard t < 1 else { return b }

        let space = CGColorSpaceCreateDeviceRGB()
        guard let ca = a.converted(to: space, intent: .defaultIntent, options: nil),
              let cb = b.converted(to: space, intent: .defaultIntent, options: nil),
              let ac = ca.components, ac.count >= 4,
              let bc = cb.components, bc.count >= 4
        else { return a }

        let r = ac[0] + (bc[0] - ac[0]) * t
        let g = ac[1] + (bc[1] - ac[1]) * t
        let bl = ac[2] + (bc[2] - ac[2]) * t
        let al = ac[3] + (bc[3] - ac[3]) * t
        var components: [CGFloat] = [r, g, bl, al]
        return CGColor(colorSpace: space, components: &components) ?? a
    }

    private static func withAlpha(_ color: CGColor, _ alpha: CGFloat) -> CGColor {
        color.copy(alpha: min(max(alpha, 0), 1)) ?? color
    }
}

#endif