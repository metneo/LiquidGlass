//
//  LiquidGlassV27.swift
//  LiquidGlass
//

import SwiftUI

/// The Platform 27 glass renderer — a dedicated style.
///
/// Internal. The inner body (material fill, neutral highlight or tinted body,
/// specular sheen, shadow) is identical to ``LiquidGlassV26``; only the
/// decorative border stroke differs:
/// the highlight runs along the straight top and bottom edges, stopping at the
/// corner tangents, and fades from the middle of each edge toward the corners.
/// A full-outline border frames the shape.
struct LiquidGlassV27: View {
    // MARK: - Stored properties

    /// Optional tint color. If not provided, `.clear` is used (the effect
    /// becomes a neutral wash tinted by the highlight/stroke colors).
    private let tintColor: Color?

    /// Underlying shape to style (rounded rect, capsule, or circle)
    private let shape: BackgroundShape

    /// The opacity level for the glass effect (default: 0.6).
    /// Higher values make the glass more opaque, lower values more transparent.
    private let opacity: CGFloat

    /// Accepted for the shared renderer signature but ignored by this renderer.
    private let lightAngle: LightAngle

    /// Fullness exponent of this instance's edge-highlight falloff; higher
    /// values make the highlight fatter. Defaults to ``StrokeFalloff/power``.
    private let falloffPower: Double

    /// Opacity at the ends of this instance's edge-highlight falloff (the
    /// corner tangents). Defaults to ``StrokeFalloff/low``.
    private let falloffLow: Double

    /// Opacity at the center of this instance's edge-highlight falloff.
    /// Defaults to ``StrokeFalloff/high``. Dark appearance scales this down
    /// by ``LiquidGlassMetrics/darkV27PeakScale``.
    private let falloffHigh: Double

    /// Respect system color scheme for subtle color adjustments.
    @Environment(\.colorScheme) private var colorScheme
    
    @Environment(\.liquidGlassAppearsActive) private var appearsActive

    // MARK: - Constants

    private static let strokeLineWidth: CGFloat = 1.0
    
    private static let borderStrokeLineWidth: CGFloat = 0.1

    // MARK: - Initializer

    init(
        shape: BackgroundShape,
        tintColor: Color? = nil,
        opacity: CGFloat = LiquidGlass.defaultOpacity,
        lightAngle: LightAngle = LiquidGlass.defaultLightAngle,
        falloffPower: Double = StrokeFalloff.power,
        falloffLow: Double = StrokeFalloff.low,
        falloffHigh: Double = StrokeFalloff.high
    ) {
        self.shape = shape
        self.tintColor = tintColor
        self.opacity = opacity
        self.lightAngle = lightAngle
        self.falloffPower = falloffPower
        self.falloffLow = falloffLow
        self.falloffHigh = falloffHigh
    }

    // MARK: - Computed colors (shared with v26)

    /// Effective base color (tint or accent)
    private var color: Color {
        tintColor ?? .clear
    }

    /// Sheen over the material.
    ///
    /// Light appearance lifts the frosted material with white. Dark appearance
    /// instead lays a translucent black veil over it: a white sheen over the
    /// dark material reads as a milky gray, while the native dark glass is a
    /// dark, see-through pane. The black veil keeps the backdrop showing
    /// through while pulling the body toward black.
    private var highlightColor: Color {
        colorScheme == .dark ? .black.opacity(0.45 * opacity) : .white.opacity(1.0 * opacity)
    }

    /// Shadow color tuned for light/dark modes
    private var shadowColor: Color {
        colorScheme == .dark ? Color.black.opacity(0.1) : .black.opacity(0.05)
    }

    /// Stroke base color for the decorative edge highlights.
    ///
    /// Dark appearance matches v26's base: the lens is additionally lifted by
    /// its additive blend and ``StrokeFalloff``'s high value, which is enough
    /// on its own — a higher base read as too bright in dark appearance.
    /// Tinted dark glass also uses white so the lens reads as a light edge
    /// rather than another coat of the body color; light appearance keeps the
    /// tint hue.
    private var strokeColor: Color {
        if colorScheme == .dark {
            return Color.white.opacity(0.18)
        }
        return tintColor?.opacity(0.3) ?? Color.white
    }

    /// Subtle gray full-outline border color.
    private var grayBorder: Color {
        Color.black.opacity(colorScheme == .dark ? 0.15 : 0.4)
    }

    // MARK: - Gradients and styles

    /// Strength of the tint wash, as a multiple of the tint's own alpha.
    ///
    /// Native tinted glass uses the tint almost as the body color — vivid and
    /// close to opaque in light appearance, luminous in dark appearance — not
    /// as a subtle cast.
    private var tintWashOpacity: Double {
        colorScheme == .dark ? 0.72 : 0.92
    }

    /// Additive tint lift used in dark appearance.
    ///
    /// The dark material is too dim for a source-over wash alone to reach the
    /// native glass's luminosity, so a second `plusLighter` pass adds the tint
    /// as light instead of simply replacing the backdrop with it.
    private var tintLiftOpacity: Double {
        colorScheme == .dark ? 0.3 : 0
    }

    /// Faint specular sheen painted over the tint.
    ///
    /// Tinted glass does not get the neutral body sheen (the tint is the body
    /// color); a small white lift on top keeps it reading as glass.
    private var tintedSheenOpacity: Double {
        (colorScheme == .dark ? 0.18 : 0.06) * opacity
    }

    /// A simple highlight color (keeps the shape bright at the top area).
    private var highlightGradient: some ShapeStyle {
        highlightColor.opacity(0.75)
    }

    /// Scale applied to every v27 highlight peak.
    ///
    /// The additive blend makes the same stroke color read hotter over the
    /// dark glass, so dark appearance scales the peak down
    /// (``LiquidGlassMetrics/darkV27PeakScale``). Light appearance leaves it
    /// at full strength.
    private var peakScale: Double {
        colorScheme == .dark ? LiquidGlassMetrics.darkV27PeakScale : 1
    }

    /// Peak opacity for the lens gradient: the configured `falloffHigh`, scaled
    /// down in dark appearance by ``peakScale``.
    private var effectiveFalloffHigh: Double {
        falloffHigh * peakScale
    }

    /// Edge highlight for the straight top and bottom segments: bright at the
    /// middle of the shape, falling to `falloffLow` where each edge meets the
    /// rounded corner.
    ///
    /// The curve itself lives in ``StrokeFalloff``, so the SwiftUI, AppKit, and
    /// UIKit renderers all fade identically. It is fitted to the straight span
    /// between the corner tangents, so the highlight ends at the corner rather
    /// than extending into it.
    private func lensGradient(cornerRadius: CGFloat, size: CGSize) -> LinearGradient {
        let radius = min(cornerRadius, min(size.width, size.height) / 2)
        let stops = StrokeFalloff.sampledAlphas(
            low: falloffLow,
            high: effectiveFalloffHigh,
            power: falloffPower,
            cornerFraction: size.width > 0 ? Double(radius / size.width) : 0
        ).map { sample in
            Gradient.Stop(color: strokeColor.opacity(sample.alpha), location: sample.location)
        }

        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }

    /// Full-outline highlight for circles (no straight edges): bright at the top
    /// and bottom, transparent at the sides, using the same peak opacity as the
    /// lens (`effectiveFalloffHigh`) so the circle does not read hotter than the
    /// straight edges.
    private var circleStrokeGradient: LinearGradient {
        let peak = strokeColor.opacity(effectiveFalloffHigh)
        return LinearGradient(
            stops: [
                .init(color: peak, location: 0),
                .init(color: strokeColor.opacity(0), location: 0.5),
                .init(color: peak, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Body

    /// Switches between the glass treatment and a flat inactive stand-in based
    /// on whether the view's window is active.
    @ViewBuilder
    var body: some View {
        if appearsActive {
            activeGlass
        } else {
            InactiveGlass(shape: shape)
        }
    }

    /// The full glass treatment, shown while the view's window is active.
    private var activeGlass: some View {
        // Base fill: use a system material to provide the frosted effect, then layer other accents on top.
        shape
            .shape
            .fill(.ultraThinMaterial)
            // Highlight: lifts the body so it reads as luminous glass. Tinted
            // glass omits it — the tint itself is the body color.
            .overlay {
                if tintColor == nil {
                    shape.shape.fill(highlightGradient)
                }
            }
            // Tint: colors the glass body the way the native `Glass.tint` does.
            // The tint is the body color (not a wash under a white sheen), the
            // dark-appearance lift keeps it luminous, and a faint specular
            // sheen on top keeps it reading as glass.
            .overlay {
                if tintColor != nil {
                    shape.shape.fill(color.opacity(tintWashOpacity))
                    shape.shape.fill(color.opacity(tintLiftOpacity))
                        .blendMode(.plusLighter)
                    shape.shape.fill(Color.white.opacity(tintedSheenOpacity))
                }
            }
            // Decorative stroke: the straight top and bottom edges get the
            // highlight (bright at the middle, fading out before the rounded
            // corners). A circle keeps a full outline highlight.
            //
            // The open `HorizontalEdges` path cannot use `strokeBorder`: that
            // insets, strokes, and then clips to the shape's *fill* region —
            // which is empty for an open path, erasing the whole highlight.
            // Insetting the path by ``LiquidGlassMetrics/highlightInset`` and
            // using a centered `stroke` places the full line inside the shape
            // instead. Only the light appearance insets; dark appearance keeps
            // the stroke centered on the edge.
            .overlay {
                Group {
                    switch shape {
                    case .roundedRect(let cornerRadius):
                        GeometryReader { proxy in
                            HorizontalEdges(cornerRadius: cornerRadius)
                                .inset(by: colorScheme == .dark ? 0 : LiquidGlassMetrics.highlightInset)
                                .stroke(
                                    lensGradient(cornerRadius: cornerRadius, size: proxy.size),
                                    lineWidth: Self.strokeLineWidth
                                )
                        }
                    case .circle:
                        shape
                            .shape
                            .inset(by: colorScheme == .dark ? 0 : LiquidGlassMetrics.highlightInset)
                            .stroke(circleStrokeGradient, lineWidth: Self.strokeLineWidth)
                    case .capsule:
                        GeometryReader { proxy in
                            HorizontalEdges(cornerRadius: proxy.size.height / 2)
                                .inset(by: colorScheme == .dark ? 0 : LiquidGlassMetrics.highlightInset)
                                .stroke(
                                    lensGradient(
                                        cornerRadius: proxy.size.height / 2,
                                        size: proxy.size
                                    ),
                                    lineWidth: Self.strokeLineWidth
                                )
                        }
                    }
                }
                .blendMode(.plusLighter)
                .blur(radius: colorScheme == .dark ? 0.3 : 0.2)
            }
            .overlay {
                shape
                    .shape
                    .stroke(grayBorder, lineWidth: Self.borderStrokeLineWidth)
            }
            .shadow(color: shadowColor, radius: 15, x: 0, y: 6)
    }
}

// MARK: - HorizontalEdges

/// A shape that traces the straight top and bottom edges of a rounded-rect
/// style outline, stopping at the corner tangents so the highlight does not
/// extend into the rounded corners.
private struct HorizontalEdges: InsettableShape, Animatable {
    /// Corner radius of the source shape; the straight segments start/end this
    /// far in from the sides, where the corner arcs begin.
    var cornerRadius: CGFloat
    private var insetAmount: CGFloat = 0

    /// Explicit initializer: the `private` stored property above would otherwise
    /// pull the synthesized memberwise init down to `private`, making it
    /// inaccessible from the glass renderer in this file (a Swift-version-sensitive
    /// rule). Declaring the init keeps it accessible across toolchains.
    init(cornerRadius: CGFloat) {
        self.cornerRadius = cornerRadius
    }

    var animatableData: CGFloat {
        get { cornerRadius }
        set { cornerRadius = newValue }
    }

    func inset(by amount: CGFloat) -> Self {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let insetRect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let r = min(cornerRadius, min(insetRect.width, insetRect.height) / 2)
        let leading = insetRect.minX + r
        let trailing = insetRect.maxX - r

        var path = Path()

        // Top and bottom straight edges only, left → right. The corner arcs are
        // deliberately omitted so the highlight ends at the corner tangents.
        path.move(to: CGPoint(x: leading, y: insetRect.minY))
        path.addLine(to: CGPoint(x: trailing, y: insetRect.minY))
        path.move(to: CGPoint(x: leading, y: insetRect.maxY))
        path.addLine(to: CGPoint(x: trailing, y: insetRect.maxY))

        return path
    }
}

// MARK: - Preview

#Preview("LiquidGlass V27") {
    VStack(spacing: 30) {
        // Rounded rectangle with blue tint
        LiquidGlassV27(shape: .roundedRect(cornerRadius: 16))
            .frame(width: 200, height: 100)

        // Circle with pink tint
        LiquidGlassV27(shape: .circle)
            .frame(width: 120, height: 120)

        // Capsule with green tint
        LiquidGlassV27(shape: .capsule)
            .frame(width: 180, height: 60)
    }
    .padding(40)
    .background(GlassPreviewBackground())
}


