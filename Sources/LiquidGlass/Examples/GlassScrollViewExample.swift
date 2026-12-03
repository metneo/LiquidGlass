//
//  GlassScrollViewExample.swift
//  LiquidGlass
//
//  SwiftUI previews showing the glass effect floating above scrolling text.
//

import SwiftUI

#if canImport(AppKit)
import AppKit
#endif

#if canImport(UIKit) && !os(watchOS)
import UIKit
#endif

// MARK: - Implementation

/// Which renderer draws the glass in the demo.
enum GlassImplementation: String, CaseIterable, Hashable {
    /// The SwiftUI fallback renderer (``LiquidGlass``).
    case swiftUI = "SwiftUI"
    /// The SwiftUI-free AppKit ``LiquidGlassView``.
    case appKit = "AppKit"
    /// The SwiftUI-free UIKit ``LiquidGlassView``.
    case uiKit = "UIKit"

    /// The renderers compiled for the current platform.
    static var availableCases: [GlassImplementation] {
        var cases: [GlassImplementation] = [.swiftUI]
        #if canImport(AppKit)
        cases.append(.appKit)
        #endif
        #if canImport(UIKit) && !os(watchOS)
        cases.append(.uiKit)
        #endif
        return cases
    }
}

/// A scroll view packed with text, with glass panels pinned over it.
///
/// The text scrolls underneath the glass, so the frosted backdrop, highlight,
/// and outline can be judged against moving content — the case where a glass
/// effect is easiest to see and hardest to get right.
struct GlassOverScrollViewExample: View {
    /// The style the glass renders: v26 (angular outline) or v27 (lens
    /// highlight + gray border).
    @State private var version: LiquidGlassVersion

    /// The appearance the demo renders in, so the light/dark glass palettes can
    /// be compared without changing the system setting.
    @State private var colorScheme: ColorScheme

    /// The renderer that draws the floating glass panels.
    @State private var implementation: GlassImplementation

    init(
        initialVersion: LiquidGlassVersion = .v26,
        initialColorScheme: ColorScheme = .light,
        initialImplementation: GlassImplementation = .swiftUI
    ) {
        _version = State(initialValue: initialVersion)
        _colorScheme = State(initialValue: initialColorScheme)
        _implementation = State(initialValue: initialImplementation)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(0..<40, id: \.self) { index in
                    Text(Self.paragraph(index))
                        .font(.body)
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, 24)
            // Start below the floating header and clear the floating footer.
            .padding(.top, 96)
            .padding(.bottom, 96)
        }
        .background {
            GlassPreviewBackground()
                .ignoresSafeArea()
        }
        .overlay(alignment: .top) { header }
        .overlay(alignment: .bottom) { footer }
        .liquidGlassVersion(version)
        .preferredColorScheme(colorScheme)
    }

    // MARK: - Floating glass

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.title3)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Liquid Glass")
                        .font(.headline)
                    Text("Scroll the text underneath")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                Picker("Version", selection: $version) {
                    Text("v26").tag(LiquidGlassVersion.v26)
                    Text("v27").tag(LiquidGlassVersion.v27)
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                Picker("Appearance", selection: $colorScheme) {
                    Text("Light").tag(ColorScheme.light)
                    Text("Dark").tag(ColorScheme.dark)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Picker("Renderer", selection: $implementation) {
                ForEach(GlassImplementation.availableCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background {
            glassBackground(for: .roundedRect(cornerRadius: 20))
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.up.and.down")
            Text("The text passes behind the glass")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background {
            glassBackground(for: .capsule)
        }
        .padding(.bottom, 12)
    }

    // MARK: - Glass renderer

    /// The glass backing for `shape`, drawn by the selected renderer.
    @ViewBuilder
    private func glassBackground(for shape: BackgroundShape) -> some View {
        switch implementation {
        case .swiftUI:
            LiquidGlass(shape: shape)
                .liquidGlassVersion(version)
        case .appKit:
            #if canImport(AppKit)
            AppKitGlass(shape: shape.liquidShape, style: rendererStyle)
            #else
            EmptyView()
            #endif
        case .uiKit:
            #if canImport(UIKit) && !os(watchOS)
            UIKitGlass(shape: shape.liquidShape, style: rendererStyle)
            #else
            EmptyView()
            #endif
        }
    }

    /// Maps the selected version onto the platform renderers' style.
    private var rendererStyle: LiquidGlassRenderer.Style {
        version == .v27 ? .v27 : .v26
    }

    // MARK: - Content

    private static let sentences: [String] = [
        "Liquid Glass renders a frosted backdrop that samples whatever sits behind it.",
        "Scroll the text and watch each line blur as it passes under the floating glass.",
        "The effect is built from system materials, gradients, and shadows — no Metal or shaders.",
        "On Platform 26 and later the library can hand the work to the native glassEffect API.",
        "Below that, a pure-SwiftUI fallback draws the same look with adjustable opacity and tint.",
        "The same drawing core powers the AppKit and UIKit LiquidGlassView hosts.",
    ]

    private static func paragraph(_ index: Int) -> String {
        let count = 3 + index % 3
        return (0..<count)
            .map { sentences[(index + $0) % sentences.count] }
            .joined(separator: " ")
    }
}

// MARK: - Shape bridging

private extension BackgroundShape {
    /// The equivalent shape for the SwiftUI-free platform renderers.
    var liquidShape: LiquidGlassShape {
        switch self {
        case .roundedRect(let cornerRadius):
            return .roundedRect(cornerRadius: cornerRadius)
        case .circle:
            return .circle
        case .capsule:
            return .capsule
        }
    }
}

// MARK: - Previews

#Preview("Glass over Scrolling Text") {
    GlassOverScrollViewExample()
        .forceToCustomLiquidGlass()
}

#Preview("Glass over Scrolling Text · v27") {
    GlassOverScrollViewExample(initialVersion: .v27)
        .forceToCustomLiquidGlass()
}

#Preview("Glass over Scrolling Text · Dark") {
    GlassOverScrollViewExample(initialColorScheme: .dark)
        .forceToCustomLiquidGlass()
}
