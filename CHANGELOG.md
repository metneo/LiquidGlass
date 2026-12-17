# Changelog

All notable changes to LiquidGlass will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.2.19] - 2026-12-17

### Changed

- **The v27 highlight peak now scales in dark appearance on all three stacks.** The straight-edge lens (bright at the middle, fading to the corner tangents) and a circle's bright top/bottom are composited additively, so the same stroke color reads hotter over the dark glass than over the light one. Dark appearance now scales the peak by `LiquidGlassMetrics.darkV27PeakScale` (0.6), applied to the SwiftUI `LiquidGlassV27` and the shared AppKit/UIKit `LiquidGlassRenderer`, so the bright band no longer becomes a hot line. Light appearance keeps the full peak.
- **The AppKit/UIKit v27 highlight is softened in light appearance too.** The SwiftUI renderer draws a genuinely blurred stroke, while the Core Graphics renderer approximates that blur with a tight additive tap kernel that stays essentially crisp — so its lens and circle peaks read hotter than SwiftUI's even over the light frosted material. The CG renderer now scales the light peak by `LiquidGlassMetrics.lightV27PeakScale` (0.6); only the CG renderer uses the light scale, and the SwiftUI renderer keeps its full peak and blur.
- **The v27 circle highlight now matches the straight-edge lens.** The circle's bright top/bottom used a higher peak than the lens center, so circles read hotter than rounded rectangles and capsules. Every stack now uses the lens center's peak (`StrokeFalloff.high` × the appearance's peak scale) for the circle, so the circle no longer outshines its straight edges.
- **The custom glass button grows while pressed.** `glassStyleButton` buttons now scale up to 105% with a spring animation while pressed, giving the custom fallback the size feedback the system glass buttons have.

### Fixed

- **A tinted glass button no longer loses its tint while pressed.** The custom fallback set its tint to `nil` while the button was pressed, so a tinted `glassStyleButton` (for example a prominent blue button) went colorless the instant it was clicked. The tint now stays constant while pressed — pressing gives the scale feedback, not a color flash.

## [2.2.14] - 2026-12-03

### Changed

- **Platform-view frosting now matches SwiftUI's material more closely.** AppKit uses `.popover` in both light and dark appearance (light previously used `.headerView`, which read bright and nearly opaque at full strength) and composites it at full opacity in both appearances instead of 65%. UIKit's `.systemUltraThinMaterial` likewise runs at full opacity in both appearances. The system materials are themselves translucent, so content behind the glass still shows through, blurred. README, the AppKit & UIKit DocC guide, Getting Started, and `UIRequirements.md` were updated to match.
- **Platform-view outlines are no longer clipped by a bounds-clipping host.** The AppKit/UIKit `LiquidGlassView`s drew the decoration in a 2 pt bleed margin outside their bounds, so a host container that clipped to its bounds cut the outline and left a transparent ring. The shape is now inset by `LiquidGlassRenderer.outlineInset` (0.5 pt) inside the view's bounds, so the centered 1 pt strokes (the v26 angular outline, the v27 lens and gray border) stay whole right up to the edge; the frosted material is inset the same way, and the decoration view is sized to the bounds.
- **v27 is simpler and softer.** `LiquidGlassV27` no longer draws the dark rim on the vertical edges of rounded rectangles. The full-outline border drops from black at `0.3` (dark) / `0.7` (light) to `0.15` / `0.4`, and the light-appearance lens blur drops from `0.5` to `0.2` pt. The AppKit/UIKit renderer's v27 border was brought to the same values so the stacks stay in parity.

### Added

- New `GlassOverScrollViewExample` previews show the glass floating over scrolling text, with pickers for the renderer (SwiftUI, AppKit, UIKit), the v26/v27 look, and light/dark appearance — the case where the frosted backdrop and outline are easiest to judge.
- A new **AppKit Glass Clipping** preview checks that the outline stays whole when the glass fills a host whose layer clips to its bounds.

### Removed

- **`frostingOpacity` on the UIKit `LiquidGlassView`**, and the `frostingOpacity:` argument on `UIView.addLiquidGlassBackground(shape:tint:opacity:style:)`. Alpha-blending a `UIVisualEffectView` breaks its blur, so UIKit has no meaningful opacity control; choose a different `blurStyle` to change the glass's density instead. The AppKit view keeps `frostingOpacity`.

## [2.2.13] - 2026-12-03

### Changed

- **Dark-appearance glass is blacker and more translucent.** The untinted neutral highlight was white at 0.55 × `opacity` (about 25% white at the default), which read as a milky gray over the dark material. It is now a translucent black veil at 0.45 × `opacity` (about 20% black), so the darker backdrop shows through and the body reads as a dark, see-through pane like the native glass. Because the black body makes the additive rim much more prominent, the dark edge highlight (`strokeBase`) drops from white at 0.5 to white at 0.18 in v26, with v27's lens at 0.28 because it is a narrow blurred band scaled by the `StrokeFalloff` peak. Applied to `LiquidGlassV26`, `LiquidGlassV27`, and the shared AppKit/UIKit `LiquidGlassRenderer`. The AppKit frosting now runs at 65% opacity in dark appearance (`.popover` is dense and gray next to SwiftUI's translucent material), and the UIKit frosting at 65% in dark, matching. `UIRequirements.md` was updated to match (§4.1, §5.1, §5.3, §5.5–5.6).
- **The v27 lens highlight is now a plain centered stroke in every stack.** `LiquidGlassV27` strokes the open `HorizontalEdges` path (and the circle) with a centered `.stroke` at 1 pt, with no half-line inset and no clipping. The AppKit/UIKit `LiquidGlassRenderer` no longer doubles the width and clips to the shape; it draws the same centered 1 pt stroke, with the host's 2 pt bleed margin keeping the outer half visible. This makes the v27 edge read like SwiftUI's — half the band outside the shape — on all three platforms.
- **Tinted glass now follows the native Liquid Glass tint design.** The tint was a 20% source-over wash drawn *under* a dark-appearance black sheen, so a vivid tint such as `Color.blue` collapsed to navy next to the native `glassEffect(...).tint(...)`. Tinted glass now uses the tint as its body color: 92% (light) / 72% (dark) of the tint's alpha, a 30% additive (`plusLighter`) lift in dark appearance for luminosity, and a faint white specular sheen on top. Untinted glass keeps a neutral white sheen, now white in dark appearance too (a black sheen made dark-mode glass darker than its backdrop, unlike the native glass). Applied to `LiquidGlassV26`, `LiquidGlassV27`, and the shared AppKit/UIKit `LiquidGlassRenderer`, so all three stacks stay in parity. `UIRequirements.md` was updated to match (revision 1.6).

### Fixed

- **The v27 lens highlight now renders in SwiftUI.** `LiquidGlassV27` stroked its open `HorizontalEdges` path with `strokeBorder`, which insets, strokes, and then clips to the shape's *fill* region — empty for an open path — so the entire lens highlight was clipped away, leaving only the gray border. The renderer now strokes the open edges directly with a centered `.stroke`.
- **AppKit/UIKit glass fills now actually render.** `LiquidGlassRenderer.drawShapeFill` clipped to the shape path and then called `fillPath()`, but `CGContext.clip()` resets the current path — so the tint wash and highlight fill were never painted in the platform renderers. The tinted AppKit/UIKit glass was effectively untinted (and the neutral highlight missing). Fills now draw the path directly.
- **Dark-appearance edge highlight is clearly visible.** The dark `strokeBase` was a mid-gray at 0.2–0.3 alpha (about 10% effective), so the glass rim nearly disappeared against the dark body. It is now white — v26 at `0.18` alpha, and v27 at `0.28` for its lens — applied to all three renderer stacks.

## [2.2.9] - 2026-12-02

### Changed

- **The package requirement is now SDK 26 or later (Xcode 26+, Swift 6.3+).** Building LiquidGlass requires the Platform 26 SDK toolchain; `swift-tools-version: 6.3`. The runtime deployment targets are unchanged, so the fallback still supports iOS 15 / macOS 12 / tvOS 15 / watchOS 8.

## [2.2.8] - 2026-11-30

### Changed

- **v27 lens highlight stops at the rounded corners.** The horizontal highlight now covers only the straight top and bottom edges, fading to zero where each edge meets the corner, instead of wrapping around the corner arcs. The shared `StrokeFalloff` curve is fitted to the straight span, so the SwiftUI, AppKit, and UIKit renderers still fade identically.

## [2.2.7] - 2026-11-26

### Fixed

- **The SwiftUI renderers build on the package's minimum deployment targets again.** `LiquidGlassV26` and `LiquidGlassV27` referenced the system `appearsActive` environment value unguarded, but that key exists only on iOS 18 / macOS 15 / tvOS 18 / watchOS 11 while the package supports iOS 15 / macOS 12 / tvOS 15 / watchOS 8. Both now read a new back-deployed `EnvironmentValues.liquidGlassAppearsActive` accessor: on iOS 18 / macOS 15 and later it tracks the system value and swaps to `InactiveGlass` when inactive, and on earlier runtimes it reports `true`, so the glass keeps its active treatment.
- Referencing Platform 26 SDK APIs (`glassEffect(in:)`, `.glass` / `.glassProminent` button styles) is now gated at compile time as well as at runtime, so the package builds against SDKs that predate Platform 26.

## [2.2.4] - 2026-11-25

### Added

- **Inactive appearance for the AppKit/UIKit `LiquidGlassView`s.** While the host is inactive, both platform views now swap the frosted treatment for the same flat, opaque neutral fill and 1 pt hairline border the SwiftUI renderers use (drawn by `LiquidGlassRenderer`). AppKit tracks the host window's key status (`NSWindow.isKeyWindow`); UIKit tracks `UITraitCollection.activeAppearance`. Set `appearsActiveOverride` to pin the appearance for previews and snapshots, and read `appearsActive` for the state in effect. New inactive comparison previews were added for both platform views.

### Fixed

- **AppKit/UIKit `LiquidGlassView` no longer draws a drop shadow.** The shadow was painted outside the view's bounds, so when the glass was embedded edge-to-edge in a host container the container's clipping cut it off (on AppKit, a layer-backed parent clips by default). Elevation now belongs to the host container — see the AppKit & UIKit DocC guide for per-platform `layer.shadow…` setup. The SwiftUI renderer's shadow is unchanged.

## [2.2.0] - 2026-11-24

### Added

- **SwiftUI-free AppKit & UIKit renderers.** New `LiquidGlassView` for AppKit (macOS) and UIKit (iOS/tvOS) that render the Liquid Glass effect with AppKit/UIKit + Core Graphics only — no SwiftUI involved. The UIKit host (built as `Sources/LiquidGlass/UIKit/LiquidGlassViewUIKit.swift` to satisfy SwiftPM's unique-basename rule) and the AppKit host share the same drawing core.
- New `LiquidGlassShape` — a SwiftUI-free shape model (`roundedRect`, `circle`, `capsule`) producing `CGPath`s, mirroring `BackgroundShape` without importing SwiftUI.
- New `LiquidGlassRenderer` — Quartz-only renderer for the whole effect (tint wash, highlight fill, v26 angular outline, v27 lens outline + dark border), including a Core Graphics approximation of SwiftUI's `AngularGradient` (conic fan of wedge fills) and a port of the v27 `HorizontalEdges` outline.
- `addLiquidGlassBackground(shape:tint:opacity:style:)` convenience on `NSView`/`UIView` to drop a glass background behind existing content.
- New [UI Requirements](UIRequirements.md) document detailing the visual spec, parameter semantics, parity expectations, and acceptance criteria for the effect.
- README section covering AppKit/UIKit usage and per-platform material configuration.
- New `forceToCustomLiquidGlass(_:)` view modifier (defaults to `true`) to force the custom `LiquidGlass` renderer on Platform 26+. It also applies to `glassStyleButton(...)` controls.

### Deprecated

- `liquidGlassUsesSystemImplementation(_:)` is deprecated in favor of `forceToCustomLiquidGlass(_:)`.

### Fixed

- SwiftUI-free renderers now compile cleanly against the Platform 26 SDK surface: replaced `package`-restricted `CGRect.isFinite` with stdlib `CGFloat.isFinite`, and updated `CGColor` color-space conversion to `converted(to:intent:options:)`.
- Resolved a SwiftPM duplicate-filename error by renaming the UIKit host file to `LiquidGlassViewUIKit.swift`.

## [2.1.0] - 2026-11-04

### Added

- New `liquidGlassUsesSystemImplementation(_:)` view modifier to control which renderer is used on Platform 26+: the library still defaults to Apple's native `glassEffect(in:)`, but passing `false` forces the custom ``LiquidGlass`` renderer even where the native API is available — handy for previewing the fallback look older platforms get, or keeping one consistent custom style. Apply it app-wide at a root view or scope to a subtree.
- New `GlassPreviewBackground` example view, replacing the inline gradient background in the `LiquidGlass` gallery preview.

### Changed

- `glassStyleButton(shape:prominent:tint:)` now also accepts an `opacity` parameter for glass button customization.
- Example previews now pin the custom renderer (and the `.v27` style where relevant) so the fallback look is previewed consistently.
- Docs and README updated to cover the new implementation-selection modifier.

## [1.4.1] - 2025-12-03

### Changed

- **Performance**: Optimized `GlassToggleStyle` by removing intermediate variables and streamlining view hierarchy
- **Code Quality**: Cleaned up commented code and improved property naming consistency (`mHeight` → `toggleHeight`, `mPadding` → `horizontalPadding`)
- **Animation**: Enhanced toggle animations with explicit `.easeInOut(duration: 0.3)` timing and platform-aware transitions
- **API**: Improved fluent interface documentation with parameter descriptions and return value details

### Fixed

- **Critical Bug**: Fixed `height(_:)` and `padding(_:)` methods in `GlassToggleStyle` that were returning `self` instead of the modified copy
- **Transition Logic**: Simplified platform-specific transition handling with cleaner availability checking
- **Label Styling**: Optimized `ToggleLabelStyle` conditional logic for better performance

## [1.4.0] - 2025-12-03

### Added

- New `tint(_:)` modifier method for `GlassButtonStyle` to customize accent colors
- Enhanced color customization with dedicated `prominentColor` property

### Changed

- **Breaking**: Removed unused `id` and `namespace` parameters from `GlassButtonStyle` initializer
- Optimized `GlassButtonStyle` performance by eliminating intermediate variables
- Simplified API surface by removing unused matched geometry effect properties
- Improved memory efficiency with reduced property storage
- Enhanced tint color logic for better prominent button styling
- Streamlined view building for better SwiftUI performance
- Updated implementation to use `.liquidGlass()` modifier instead of direct `LiquidGlass` instantiation

### Fixed

- Improved code consistency and maintainability through SwiftLint optimizations


## [1.3.0] - 2025-12-02

### Added

- New `GlassIconLabel` `LabelStyle` for icon-first UI elements with glass backgrounds
- Additional DemoApp examples demonstrating label styles and component usage

### Changed

- Continued performance and readability refinements across core views
- Consolidated Color assets and clarified asset-based color usage
- Improved DocC pages with extra examples and a Getting Started walkthrough

### Fixed

- Minor API docs and example code fixes
- Cleaned up legacy helper functions and removed unused code

---

## [1.2.0] - 2025-11-28

### Added

- Published improved DocC site with a new "Getting Started" page
- Added more examples and updated the DemoApp sample views

### Changed

- Continued documentation improvements and README alignment with DocC
- Small API clarifications in doc comments and example usage
- Major performance optimizations across core components
- Simplified view hierarchy in GlassEffectModifier for better rendering performance
- Streamlined BackgroundShape path generation with reduced complexity
- Enhanced animation timing for hover effects with explicit duration controls

### Fixed

- Minor markdown formatting and link fixes
- Optimized gradient calculations with precomputed constants

---

## [1.1.1] - 2025-11-16

### Fixed

- Minor documentation corrections and formatting
- Updated README links and symbol references
- Small improvements to DocC and markdown consistency

## [1.1.0] - 2025-11-08

### Changed

- Major overhaul of DocC documentation for Swift best practices
- Improved module-level summary, symbol links, and organized topics
- Updated README for consistency with DocC and best practices
- Enhanced documentation clarity and completeness
- Minor formatting and structure improvements

## [1.0.3] - 2025-11-08

### Changed

- Improved documentation comments for opacity API
- Added missing API doc comments for fluent methods
- Minor code cleanup and comment consistency

---

## [1.0.2] - 2025-11-08

### Changed

- Maintenance release, workflow and documentation improvements
- Added MIT license headers to all source files
- Updated CI to use swiftlang action
- Minor markdown and DocC documentation fixes

---

## [1.0.0] - 2025-11-08

### Added

- Initial release of LiquidGlass
- `GlassStyle` view for creating frosted glass backgrounds
- `BackgroundShape` enum with support for rounded rectangles, circles, and capsules
- `.liquidGlass()` view modifier for easy integration
- Custom tint colors with `.tint()` modifier
- Hover effect support for macOS and iPadOS
- Platform 26+ integration with system `glassEffect` API
- Automatic dark mode adaptation
- Multi-colored gradient strokes for enhanced visual depth
- Comprehensive test suite with 18+ tests
- Full API documentation
- Swift Package Manager support

### Features

- ✨ Beautiful frosted glass effects with realistic materials
- 🎨 Customizable color tints
- 🔷 Three built-in shapes (rounded rect, circle, capsule)
- 🖱️ Optional hover interactions
- 🌓 Automatic light/dark mode support
- ⚡ Performance-optimized path generation
- 📦 Lightweight, zero dependencies

---

## Future Releases

### [Unreleased]

- Additional shape support (polygons, custom paths)
- Animation presets for glass transitions
- Accessibility improvements
- More customization options
- Enhanced performance optimizations

---

[1.0.0]: https://github.com/metneo/LiquidGlass/releases/tag/1.0.0
