//
//  StrokeFalloff.swift
//  LiquidGlass
//

import Foundation
import SwiftUI
import Charts

/// The edge-highlight opacity falloff shared by every renderer.
///
/// The Platform 27 lens highlight fades from a high point at the center of each
/// straight edge down to a low point at the corner tangents, so it stops before
/// the rounded corners. The SwiftUI renderer samples this curve into a
/// `LinearGradient`; the Core Graphics renderer — used by the AppKit and UIKit
/// host views — samples it into a Quartz linear gradient. Tuning the curve here
/// keeps all three platforms in step.
///
///     opacity(t) = low + (high - low) * (1 - |2t - 1|^power)
///
/// The curve reaches `low` at both ends — `alpha(at: 0)` and `alpha(at: 1)` —
/// and `high` at the center (`t = 0.5`). With the defaults (`low = 0`,
/// `high = 0.75`) it is pinned to zero at the edges and peaks at `0.75`.
enum StrokeFalloff {
    /// Opacity at the ends of the stroke (`t = 0` and `t = 1`).
    static let low: Double = 0

    /// Opacity at the center of the stroke (`t = 0.5`).
    static let high: Double = 0.75

    /// Fullness exponent of the falloff. `2` reproduces the original parabola;
    /// higher values keep the highlight bright farther toward the corners
    /// before it drops to `low` at the edges.
    static let power: Double = 2.0

    /// Fullness exponent for the v27 vertical rim. High enough that the rim
    /// stays near-full opacity along the straight edge and only tapers off
    /// close to the corner tangents.
    static let verticalPower: Double = 9.0

    /// Number of equal intervals the curve is sampled at across the stroke
    /// (11 stops for the default of 10).
    static let steps = 10

    /// The edge-highlight opacity at position `t` along the stroke.
    ///
    /// - Parameters:
    ///   - t: Position along the stroke: 0 at the leading edge, 1 at the
    ///     trailing edge.
    ///   - low: Opacity at the ends (`t = 0` and `t = 1`).
    ///   - high: Opacity at the center (`t = 0.5`).
    ///   - power: Fullness exponent; higher values make the curve fatter.
    /// - Returns: The opacity, clamped to `0...1`.
    static func alpha(
        at t: Double,
        low: Double = StrokeFalloff.low,
        high: Double = StrokeFalloff.high,
        power: Double = StrokeFalloff.power
    ) -> Double {
        // 0 at the ends, 1 at the center.
        let distanceFromCenter = abs(2 * t - 1)
        let shape = 1 - pow(distanceFromCenter, power)
        return min(max(low + (high - low) * shape, 0), 1)
    }

    /// The curve sampled at ``steps`` equal intervals across the stroke.
    ///
    /// Renderers map these onto their own gradient-stop types; the gradient
    /// then interpolates linearly between them.
    ///
    /// With a non-zero `cornerFraction`, the samples are fitted to the straight
    /// span between the two corner tangents (`cornerFraction … 1 -
    /// cornerFraction`). Renderers only stroke that span, so the highlight
    /// reaches `low` exactly where the straight edge meets the corner instead of
    /// running into the corner arc.
    ///
    /// - Parameters:
    ///   - low: Opacity at the ends (`t = 0` and `t = 1`).
    ///   - high: Opacity at the center (`t = 0.5`).
    ///   - power: Fullness exponent; higher values make the curve fatter.
    ///   - cornerFraction: Width of one corner, as a fraction of the stroke's
    ///     width (`radius / width`). `0` samples the bare curve across the
    ///     full width.
    /// - Returns: `(location, alpha)` pairs in ascending location order.
    static func sampledAlphas(
        low: Double = StrokeFalloff.low,
        high: Double = StrokeFalloff.high,
        power: Double = StrokeFalloff.power,
        cornerFraction: Double = 0
    ) -> [(location: Double, alpha: Double)] {
        let samples: [(location: Double, alpha: Double)] = (0...steps).map { step in
            let location = Double(step) / Double(steps)
            return (
                location: location,
                alpha: alpha(at: location, low: low, high: high, power: power)
            )
        }

        let inset = min(max(cornerFraction, 0), 0.5)
        guard inset > 0 else { return samples }

        // Compress the full-width curve onto the straight span so it reaches
        // `low` at each corner tangent; the arcs themselves are not stroked.
        return samples.map { sample in
            (location: inset + sample.location * (1 - 2 * inset), alpha: sample.alpha)
        }
    }
}

/// One sample of the v27 edge-highlight falloff curve.
private struct StrokeFalloffSample: Identifiable {
    let id: Int
    let t: Double
    let alpha: Double
}

/// Samples of the falloff curve: a fine-grained one for the plot, plus the
/// stops the gradient actually uses (SwiftUI fades linearly between them).
private enum StrokeFalloffPlotData {
    /// The continuous curve, sampled finely for the plot.
    static func curve(low: Double, high: Double, power: Double) -> [StrokeFalloffSample] {
        let steps = 200
        return (0...steps).map { index in
            let t = Double(index) / Double(steps)
            return StrokeFalloffSample(
                id: index,
                t: t,
                alpha: StrokeFalloff.alpha(at: t, low: low, high: high, power: power)
            )
        }
    }

    /// The stops the gradient actually uses.
    static func stops(
        low: Double, high: Double, power: Double, cornerFraction: Double
    ) -> [StrokeFalloffSample] {
        StrokeFalloff.sampledAlphas(
            low: low, high: high, power: power, cornerFraction: cornerFraction
        )
            .enumerated()
            .map { index, sample in
                StrokeFalloffSample(id: index, t: sample.location, alpha: sample.alpha)
            }
    }
}


/// Plots the edge-highlight falloff, with the gradient's sampled stops marked.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
struct StrokeFalloffChart: View {
    /// Fullness exponent to plot.
    let power: Double

    /// Corner width as a fraction of the stroke width; the renderers fit the
    /// curve to the straight span between the corner tangents.
    let cornerFraction: Double

    /// Opacity at the ends of the stroke.
    var low: Double = StrokeFalloff.low

    /// Opacity at the center of the stroke.
    var high: Double = StrokeFalloff.high

    private var curve: [StrokeFalloffSample] {
        StrokeFalloffPlotData.curve(low: low, high: high, power: power)
    }

    private var stops: [StrokeFalloffSample] {
        StrokeFalloffPlotData.stops(
            low: low, high: high, power: power, cornerFraction: cornerFraction
        )
    }

    private var areaStyle: LinearGradient {
        LinearGradient(
            colors: [.blue.opacity(0.28), .blue.opacity(0.02)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var body: some View {
        Chart {
            ForEach(curve) { sample in
                areaMark(sample)
            }
            ForEach(curve) { sample in
                lineMark(sample)
            }
            ForEach(stops) { sample in
                stopMark(sample)
            }
            peakMark()
        }
        .chartXScale(domain: 0.0...1.0)
        .chartYScale(domain: 0.0...1.0)
        .chartXAxis {
            AxisMarks(values: .stride(by: 0.25))
        }
        .chartYAxis {
            AxisMarks(values: .stride(by: 0.3))
        }
        .chartXAxisLabel("position along edge (t)", alignment: .center)
        .chartYAxisLabel("stroke opacity")
        .chartLegend(.hidden)
        .frame(height: 200)
    }

    /// The quadratic falloff itself, filled underneath the line.
    private func areaMark(_ sample: StrokeFalloffSample) -> some ChartContent {
        AreaMark(
            x: PlottableValue.value("t", sample.t),
            y: PlottableValue.value("Opacity", sample.alpha)
        )
        .foregroundStyle(areaStyle)
    }

    /// The continuous curve.
    private func lineMark(_ sample: StrokeFalloffSample) -> some ChartContent {
        LineMark(
            x: PlottableValue.value("t", sample.t),
            y: PlottableValue.value("Opacity", sample.alpha)
        )
        .foregroundStyle(Color.blue)
        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
    }

    /// A stop the gradient actually samples.
    private func stopMark(_ sample: StrokeFalloffSample) -> some ChartContent {
        PointMark(
            x: PlottableValue.value("t", sample.t),
            y: PlottableValue.value("Opacity", sample.alpha)
        )
        .foregroundStyle(Color.blue)
        .symbolSize(50)
    }

    /// The high point of the curve at the center of the stroke.
    private func peakMark() -> some ChartContent {
        PointMark(
            x: PlottableValue.value("t", 0.5),
            y: PlottableValue.value("Opacity", high)
        )
        .foregroundStyle(Color.orange)
        .symbolSize(80)
        .annotation(position: .top) {
            Text("high = \(high, specifier: "%.2f")")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}



/// The curve above the glass samples that use it, so the two can be compared.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private struct StrokeFalloffPreview: View {
    /// Low point of the curve, at the corner tangents; starts at the default.
    @State private var low = StrokeFalloff.low

    /// High point of the curve, at the center of the edge; starts at the default.
    @State private var high = StrokeFalloff.high

    /// Fullness exponent being previewed; starts at the renderer's default.
    @State private var power = StrokeFalloff.power

    private let glassWidth: CGFloat = 340
    private let cornerRadius: CGFloat = 18

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            LiquidGlassV27(
                shape: .roundedRect(cornerRadius: cornerRadius),
                falloffPower: power,
                falloffLow: low,
                falloffHigh: high
            )
            .frame(width: glassWidth, height: 88)

            LiquidGlassV27(
                shape: .capsule,
                falloffPower: power,
                falloffLow: low,
                falloffHigh: high
            )
            .frame(width: glassWidth, height: 52)

            VStack(alignment: .leading, spacing: 2) {
                Text("Edge highlight falloff")
                    .font(.headline)
                Text("opacity(t) = lo + (hi − lo)·(1 − |2t − 1|^p)")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 4)

            HStack(spacing: 10) {
                Text("lo")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                Slider(value: $low, in: 0.0...1.0)
                Text("\(low, specifier: "%.2f")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 36, alignment: .trailing)
            }

            HStack(spacing: 10) {
                Text("hi")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                Slider(value: $high, in: 0.0...1.0)
                Text("\(high, specifier: "%.2f")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 36, alignment: .trailing)
            }

            HStack(spacing: 10) {
                Text("p")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                Slider(value: $power, in: 1.0...8.0)
                Text("\(power, specifier: "%.1f")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 36, alignment: .trailing)
            }

            StrokeFalloffChart(
                power: power,
                cornerFraction: Double(cornerRadius / glassWidth),
                low: low,
                high: high
            )

            Text("The curve reaches lo where each straight edge meets its corner; dots mark the gradient's stops.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 388)
        .background(GlassPreviewBackground())
    }
}

#Preview("LiquidGlass V27 · Edge Highlight Falloff") {
    // Swift Charts needs macOS 13 / iOS 16; the package deploys below that.
    if #available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *) {
        StrokeFalloffPreview()
    } else {
        Text("Requires macOS 13 / iOS 16")
    }
}
