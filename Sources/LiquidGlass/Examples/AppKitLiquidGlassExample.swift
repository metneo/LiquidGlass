//
//  AppKitLiquidGlassExample.swift
//  LiquidGlass
//
//  Xcode previews for the SwiftUI-free AppKit LiquidGlassView.
//

#if canImport(AppKit)

import AppKit
import SwiftUI

/// Hosts the AppKit ``LiquidGlassView`` inside SwiftUI so Xcode previews can
/// render the pure-AppKit glass implementation.
struct AppKitGlass: NSViewRepresentable {
    var shape: LiquidGlassShape
    var tint: CGColor?
    var opacity: CGFloat = 0.6
    var style: LiquidGlassRenderer.Style = .v26
    var material: NSVisualEffectView.Material? = nil
    var hoverEffect: Bool = false
    var appearsActive: Bool? = nil

    func makeNSView(context: Context) -> LiquidGlassView {
        let view = LiquidGlassView(
            shape: shape,
            tint: tint,
            opacity: opacity,
            style: style,
            material: material,
            hoverEffect: hoverEffect
        )
        view.appearsActiveOverride = appearsActive
        return view
    }

    func updateNSView(_ view: LiquidGlassView, context: Context) {
        view.shape = shape
        view.tint = tint
        view.opacity = opacity
        view.style = style
        if let material { view.material = material }
        view.hoverEffect = hoverEffect
        view.appearsActiveOverride = appearsActive
    }
}

#Preview("AppKit Liquid Glass") {
    AppKitGlassPreview()
}

#Preview("AppKit Liquid Glass · Inactive") {
    AppKitGlassInactivePreview()
}

/// Compares the SwiftUI inactive stand-in with the pure-AppKit view pinned to
/// the inactive appearance.
private struct AppKitGlassInactivePreview: View {
    var body: some View {
        ZStack {
            GlassPreviewBackground()
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Text("Inactive appearance — SwiftUI (top) vs AppKit (bottom)")
                    .font(.headline)

                HStack(spacing: 24) {
                    InactiveGlass(shape: .capsule)
                        .frame(width: 200, height: 60)
                    InactiveGlass(shape: .roundedRect(cornerRadius: 16))
                        .frame(width: 140, height: 140)
                }

                HStack(spacing: 24) {
                    AppKitGlass(shape: .capsule, appearsActive: false)
                        .frame(width: 200, height: 60)
                    AppKitGlass(
                        shape: .roundedRect(cornerRadius: 16),
                        appearsActive: false
                    )
                    .frame(width: 140, height: 140)
                }
            }
            .padding(40)
        }
    }
}

/// Preview host that drives both the SwiftUI fallback and the pure-AppKit
/// ``LiquidGlassView`` from one version picker.
private struct AppKitGlassPreview: View {
    @State private var version: LiquidGlassVersion = .v26

    /// The AppKit renderer style matching the selected version.
    private var style: LiquidGlassRenderer.Style {
        version == .v27 ? .v27 : .v26
    }

    var body: some View {
        ZStack {
            GlassPreviewBackground()
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Picker("Liquid Version", selection: $version) {
                    Text("v26").tag(LiquidGlassVersion.v26)
                    Text("v27").tag(LiquidGlassVersion.v27)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                
                // `glassEffect(in:)` is declared only in the Platform 26 SDK;
                // gate the reference at compile time, not just at runtime.
#if compiler(>=6.2)
                if #available(macOS 26.0, *) {
                    HStack(spacing: 24) {
                        Text("Native")
                            .opacity(0)
                            .frame(width: 200, height: 60)
                            .glassEffect(in: .capsule)
                        
                        Text("Native")
                            .opacity(0)
                            .frame(width: 100, height: 100)
                            .glassEffect(in: .circle)
                        
                        Text("Native")
                            .opacity(0)
                            .frame(width: 140, height: 140)
                            .glassEffect(in: .rect(cornerRadius: 16))
                        
                        Text("Native")
                            .opacity(0)
                            .frame(width: 140, height: 140)
                            .glassEffect(.regular.tint(.blue), in: .rect(cornerRadius: 16))
                    }
                    .safeAreaInset(edge: .bottom) {
                        Text("Native")
                    }
                }
#endif
                
                HStack(spacing: 24) {
                    LiquidGlass(shape: .capsule)
                        .frame(width: 200, height: 60)
                    LiquidGlass(shape: .circle)
                        .frame(width: 100, height: 100)
                    LiquidGlass(shape: .roundedRect(cornerRadius: 16))
                        .frame(width: 140, height: 140)
                    LiquidGlass(
                        shape: .roundedRect(cornerRadius: 16),
                        tintColor: .blue
                    )
                    .frame(width: 140, height: 140)
                }.safeAreaInset(edge: .bottom) {
                    Text("SwiftUI")
                }

                HStack(spacing: 24) {
                    AppKitGlass(shape: .capsule, style: style)
                        .frame(width: 200, height: 60)
                    AppKitGlass(shape: .circle, style: style)
                        .frame(width: 100, height: 100)
                    AppKitGlass(shape: .roundedRect(cornerRadius: 16), style: style)
                        .frame(width: 140, height: 140)
                    AppKitGlass(
                        shape: .roundedRect(cornerRadius: 16),
                        tint: NSColor.systemBlue.cgColor,
                        style: style
                    )
                    .frame(width: 140, height: 140)
                }
                .safeAreaInset(edge: .bottom) {
                    Text("AppKit")
                }
            }
            .padding(40)
        }
        .liquidGlassVersion(version)
        .font(.headline)
    }
}

#Preview("AppKit Glass Hover") {
    AppKitGlassHoverPreview()
}

/// Preview host for the AppKit-only pointer-hover fill.
private struct AppKitGlassHoverPreview: View {
    var body: some View {
        ZStack {
            GlassPreviewBackground()
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Text("Hover the glass")
                    .font(.headline)

                HStack(spacing: 24) {
                    AppKitGlass(
                        shape: .roundedRect(cornerRadius: 16),
                        hoverEffect: true
                    )
                    .frame(width: 180, height: 90)

                    AppKitGlass(
                        shape: .circle,
                        tint: NSColor.systemBlue.cgColor,
                        hoverEffect: true
                    )
                    .frame(width: 90, height: 90)
                }
            }
            .padding(40)
        }
    }
}

#Preview("AppKit Glass Clipping") {
    ClippingPreviewRepresentable()
}

/// SwiftUI wrapper around the AppKit-composed clipping preview.
private struct ClippingPreviewRepresentable: NSViewRepresentable {
    func makeNSView(context: Context) -> ClippingPreviewView {
        ClippingPreviewView()
    }

    func updateNSView(_ view: ClippingPreviewView, context: Context) {}
}

/// The clipping test composed entirely in AppKit: each ``LiquidGlassView`` fills
/// a container whose layer clips to its bounds, so any part of the outline that
/// spilled past the view bounds would be cut off. No marker border — the glass
/// edge itself is what you see against the clipping bounds.
private final class ClippingPreviewView: NSView {
    private struct Sample {
        let container: NSView
        let label: NSTextField
    }

    private let titleLabel = NSTextField(labelWithString: "Edge-to-edge in a clipping host")
    private let subtitleLabel = NSTextField(
        labelWithString: "Each glass fills a clipping container edge-to-edge"
    )
    private var samples: [Sample] = []

    /// Enough room for both style rows plus their labels, so the circle sample
    /// is never pushed below the preview's bounds.
    override var intrinsicContentSize: NSSize { NSSize(width: 580, height: 400) }

    override init(frame: NSRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        wantsLayer = true

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.alignment = .center
        subtitleLabel.font = .preferredFont(forTextStyle: .caption1)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.alignment = .center
        addSubview(titleLabel)
        addSubview(subtitleLabel)

        let shapes: [(LiquidGlassShape, String)] = [
            (.roundedRect(cornerRadius: 16), "rounded rect"),
            (.circle, "circle"),
            (.capsule, "capsule"),
        ]
        let styles: [(LiquidGlassRenderer.Style, String)] = [
            (.v26, "v26"),
            (.v27, "v27"),
        ]

        // One row per style, one column per shape — no marker border, so the
        // glass edge itself is what you see against the clipping bounds.
        for (style, styleName) in styles {
            for (shape, shapeName) in shapes {
                let container = NSView()
                container.wantsLayer = true
                container.layer?.masksToBounds = true

                let glass = LiquidGlassView(shape: shape, style: style)
                glass.translatesAutoresizingMaskIntoConstraints = false
                container.addSubview(glass)
                NSLayoutConstraint.activate([
                    glass.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                    glass.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                    glass.topAnchor.constraint(equalTo: container.topAnchor),
                    glass.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                ])

                let label = NSTextField(labelWithString: "\(styleName) · \(shapeName)")
                label.font = .preferredFont(forTextStyle: .caption2)
                label.textColor = .secondaryLabelColor
                label.alignment = .center

                addSubview(container)
                addSubview(label)
                samples.append(Sample(container: container, label: label))
            }
        }
    }

    override func layout() {
        super.layout()

        let padding: CGFloat = 24
        let spacing: CGFloat = 16
        let labelHeight: CGFloat = 16
        let labelGap: CGFloat = 4

        var y = bounds.maxY - padding

        let titleHeight = titleLabel.intrinsicContentSize.height
        titleLabel.frame = NSRect(
            x: padding, y: y - titleHeight,
            width: bounds.width - padding * 2, height: titleHeight
        )
        y -= titleHeight + 4

        let subtitleHeight = subtitleLabel.intrinsicContentSize.height
        subtitleLabel.frame = NSRect(
            x: padding, y: y - subtitleHeight,
            width: bounds.width - padding * 2, height: subtitleHeight
        )
        y -= subtitleHeight + spacing

        // Fit the grid to the available bounds so the preview never cuts a
        // sample off, however narrow or short the canvas is.
        let count = samples.count
        let availableWidth = max(1, bounds.width - padding * 2)
        let availableHeight = max(1, y - padding)

        let columns = max(1, min(3, Int((availableWidth + spacing) / (90 + spacing))))
        let rows = Int(ceil(Double(count) / Double(columns)))
        let cellWidth = min(150, (availableWidth - CGFloat(columns - 1) * spacing) / CGFloat(columns))
        let cellHeight = max(
            30,
            min(
                90,
                (availableHeight - CGFloat(rows) * (labelHeight + labelGap)
                    - CGFloat(rows - 1) * spacing) / CGFloat(rows)
            )
        )

        let rowWidth = CGFloat(columns) * cellWidth + CGFloat(columns - 1) * spacing
        let startX = (bounds.width - rowWidth) / 2

        for (index, sample) in samples.enumerated() {
            let row = index / columns
            let column = index % columns
            let rowTop = y - CGFloat(row) * (cellHeight + labelHeight + labelGap + spacing)
            let x = startX + CGFloat(column) * (cellWidth + spacing)
            let cell = NSRect(
                x: x, y: rowTop - cellHeight,
                width: cellWidth, height: cellHeight
            )
            sample.container.frame = cell
            sample.label.frame = NSRect(
                x: x, y: cell.minY - labelHeight - labelGap,
                width: cellWidth, height: labelHeight
            )
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let gradient = NSGradient(colors: [
            NSColor.systemPurple.withAlphaComponent(0.3),
            NSColor.systemBlue.withAlphaComponent(0.3),
        ])
        gradient?.draw(in: bounds, angle: -45)
    }
}

#endif
