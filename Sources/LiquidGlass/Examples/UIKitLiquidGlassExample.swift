//
//  UIKitLiquidGlassExample.swift
//  LiquidGlass
//
//  Xcode previews for the SwiftUI-free UIKit LiquidGlassView.
//

#if canImport(UIKit) && !os(watchOS)

import SwiftUI
import UIKit

// MARK: - Wrappers

/// Hosts the UIKit ``LiquidGlassView`` inside SwiftUI so Xcode previews can
/// render the pure-UIKit glass implementation.
struct UIKitGlass: UIViewRepresentable {
    var shape: LiquidGlassShape
    var tint: Color?
    var opacity: CGFloat = 0.6
    var style: LiquidGlassRenderer.Style = .v26
    var appearsActive: Bool? = nil

    func makeUIView(context: Context) -> LiquidGlassView {
        let view = LiquidGlassView(
            shape: shape,
            tint: tint?.uiColor.cgColor,
            opacity: opacity,
            style: style
        )
        view.appearsActiveOverride = appearsActive
        return view
    }

    func updateUIView(_ view: LiquidGlassView, context: Context) {
        view.shape = shape
        view.tint = tint?.uiColor.cgColor
        view.opacity = opacity
        view.style = style
        view.appearsActiveOverride = appearsActive
    }
}

// MARK: - Previews

#Preview("UIKit Liquid Glass") {
    UIKitGlassPreview()
}

#Preview("UIKit Liquid Glass · Inactive") {
    UIKitGlassInactivePreview()
}

/// Compares the SwiftUI inactive stand-in with the pure-UIKit view pinned to
/// the inactive appearance.
private struct UIKitGlassInactivePreview: View {
    var body: some View {
        ZStack {
            GlassPreviewBackground()
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Text("Inactive appearance — SwiftUI (top) vs UIKit (bottom)")
                    .font(.headline)

                HStack(spacing: 24) {
                    InactiveGlass(shape: .capsule)
                        .frame(width: 200, height: 60)
                    InactiveGlass(shape: .roundedRect(cornerRadius: 16))
                        .frame(width: 140, height: 140)
                }

                HStack(spacing: 24) {
                    UIKitGlass(shape: .capsule, appearsActive: false)
                        .frame(width: 200, height: 60)
                    UIKitGlass(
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

/// Preview host that drives both the SwiftUI fallback and the pure-UIKit
/// ``LiquidGlassView`` from one version picker.
private struct UIKitGlassPreview: View {
    @State private var version: LiquidGlassVersion = .v26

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

                HStack(spacing: 24) {
                    LiquidGlass(shape: .capsule)
                        .frame(width: 200, height: 60)
                    LiquidGlass(shape: .roundedRect(cornerRadius: 16))
                        .frame(width: 140, height: 140)
                }

                HStack(spacing: 24) {
                    UIKitGlass(shape: .capsule, style: style)
                        .frame(width: 200, height: 60)
                    UIKitGlass(
                        shape: .roundedRect(cornerRadius: 16),
                        tint: .blue,
                        style: style
                    )
                    .frame(width: 140, height: 140)
                }
            }
            .padding(40)
        }
        .liquidGlassVersion(version)
    }
}

// MARK: - Helpers

private extension Color {
    /// Maps a SwiftUI color onto UIKit's color model for the wrappers.
    var uiColor: UIColor { UIColor(self) }
}

#Preview("UIKit Glass Clipping") {
    UIKitClippingPreviewRepresentable()
}

/// SwiftUI wrapper around the UIKit-composed clipping preview.
private struct UIKitClippingPreviewRepresentable: UIViewRepresentable {
    func makeUIView(context: Context) -> UIKitClippingPreviewView {
        UIKitClippingPreviewView()
    }

    func updateUIView(_ view: UIKitClippingPreviewView, context: Context) {}
}

/// The clipping test composed entirely in UIKit: each ``LiquidGlassView`` fills
/// a container that clips to its bounds, so any part of the outline that
/// spilled past the view bounds would be cut off.
private final class UIKitClippingPreviewView: UIView {
    private struct Sample {
        let container: UIView
        let label: UILabel
    }

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let gradientLayer = CAGradientLayer()
    private var samples: [Sample] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        gradientLayer.colors = [
            UIColor.systemPurple.withAlphaComponent(0.3).cgColor,
            UIColor.systemBlue.withAlphaComponent(0.3).cgColor,
        ]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        titleLabel.text = "Edge-to-edge in a clipping host"
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.textAlignment = .center

        subtitleLabel.text = "Each glass fills a clipping container edge-to-edge"
        subtitleLabel.font = .preferredFont(forTextStyle: .caption1)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.textAlignment = .center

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

        for (style, styleName) in styles {
            for (shape, shapeName) in shapes {
                let container = UIView()
                container.clipsToBounds = true

                let glass = LiquidGlassView(shape: shape, style: style)
                glass.translatesAutoresizingMaskIntoConstraints = false
                container.addSubview(glass)
                NSLayoutConstraint.activate([
                    glass.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                    glass.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                    glass.topAnchor.constraint(equalTo: container.topAnchor),
                    glass.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                ])

                let label = UILabel()
                label.text = "\(styleName) · \(shapeName)"
                label.font = .preferredFont(forTextStyle: .caption2)
                label.textColor = .secondaryLabelColor
                label.textAlignment = .center

                addSubview(container)
                addSubview(label)
                samples.append(Sample(container: container, label: label))
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds

        let padding: CGFloat = 24
        let spacing: CGFloat = 16
        let labelHeight: CGFloat = 16
        let labelGap: CGFloat = 4

        var y = padding

        let titleHeight = titleLabel.intrinsicContentSize.height
        titleLabel.frame = CGRect(
            x: padding, y: y,
            width: bounds.width - padding * 2, height: titleHeight
        )
        y += titleHeight + 4

        let subtitleHeight = subtitleLabel.intrinsicContentSize.height
        subtitleLabel.frame = CGRect(
            x: padding, y: y,
            width: bounds.width - padding * 2, height: subtitleHeight
        )
        y += subtitleHeight + spacing

        let count = samples.count
        let availableWidth = max(1, bounds.width - padding * 2)
        let availableHeight = max(1, bounds.height - y - padding)

        let columns = max(1, min(3, Int((availableWidth + spacing) / (90 + spacing))))
        let rows = Int(ceil(Double(count) / Double(columns)))
        let cellWidth = min(
            150,
            (availableWidth - CGFloat(columns - 1) * spacing) / CGFloat(columns)
        )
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
            let rowTop = y + CGFloat(row) * (cellHeight + labelHeight + labelGap + spacing)
            let x = startX + CGFloat(column) * (cellWidth + spacing)
            let cell = CGRect(x: x, y: rowTop, width: cellWidth, height: cellHeight)
            sample.container.frame = cell
            sample.label.frame = CGRect(
                x: x, y: cell.maxY + labelGap,
                width: cellWidth, height: labelHeight
            )
        }
    }
}

#endif