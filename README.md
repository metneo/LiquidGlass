# LiquidGlass

Fallback support for the Liquid Glass effect on older Apple platforms.

Apple introduced the native `glassEffect(in:)` API on **Platform 26+** (iOS 26 / macOS 26). This project gives your SwiftUI views the similar frosted-glass look on **older platforms** (before Platform 26) via a pure-SwiftUI implementation. On Platform 26+ it automatically switches to the system's native effect, so the same API works everywhere.

![Liquid Glass Preview](Sources/LiquidGlass/Documentation.docc/Resources/LiquidGlass.png)

## Features

- Frosted-glass backgrounds with highlights, shadows, and edge lighting
- Built-in shapes: rounded rectangle, circle, capsule
- Customizable color tints, opacity, and light angle
- Optional shape-matched hover effects (macOS)
- Ready-made glass button, toggle, and icon label styles
- Automatic use of the system `glassEffect(in:)` API on Platform 26+; pure-SwiftUI fallback on older platforms
- SwiftUI-free AppKit (macOS) and UIKit (iOS/tvOS) `LiquidGlassView` renderers — pure Core Graphics, no SwiftUI required
- Minimal dependencies, dark mode support

## Requirements

- iOS 15.0+ / macOS 12.0+ / tvOS 15.0+ / watchOS 8.0+ (the OS versions the package runs on)
- SDK 26 or later (Xcode 26+) to build — requires Swift 6.3+ (`swift-tools-version: 6.3`)

## Installation

### Swift Package Manager

Add LiquidGlass to your project using Xcode:

1. File > Add Package Dependencies...
2. Enter the repository URL:

   ```text
   https://github.com/metneo/LiquidGlass.git
   ```

3. Select the version or branch you want to use
4. Click "Add Package"

Or add it to your `Package.swift` file:

```swift
dependencies: [
    .package(url: "https://github.com/metneo/LiquidGlass.git", from: "2.2.19")
]
```

Then add `LiquidGlass` to your target dependencies:

```swift
targets: [
    .target(
        name: "YourTarget",
        dependencies: ["LiquidGlass"]
    )
]
```

## Quick Start

Import LiquidGlass and apply the glass effect to any SwiftUI view:

```swift
import SwiftUI
import LiquidGlass

struct ContentView: View {
    var body: some View {
        Text("Hello, Glass!")
            .padding()
            .liquidGlass(shape: .roundedRect(cornerRadius: 16))
    }
}
```

> **Tip:** glass needs something behind it to blur. Layer the glass over a gradient, image, or busy content, or the effect will look flat.

### Target a platform version

On Platform 26+ the effect is always the system's native `glassEffect(in:)`. Below Platform 26, the `liquidGlassVersion(_:)` modifier (default `.v26`) picks the **custom fallback look**:

```swift
// App-wide: use the v27 custom fallback look below Platform 26
ContentView()
    .liquidGlassVersion(.v27)

// Per-view: on a LiquidGlass view
LiquidGlass(shape: .roundedRect(cornerRadius: 14))
    .liquidGlassVersion(.v27)
```

`.v26` matches the original look (45° diagonal highlight); `.v27` is a dedicated style (gray full-outline border, horizontal lens highlight), whose bright edge softens in dark appearance so it never reads as a hot line.

### Force custom Liquid Glass

On Platform 26+ the effect uses the system's native `glassEffect(in:)` by default. Call `forceToCustomLiquidGlass()` to always use the custom `LiquidGlass` renderer — handy for previewing the fallback look older platforms get, or for keeping one consistent custom style everywhere:

```swift
Text("Hello, Glass!")
    .padding()
    .liquidGlass(shape: .roundedRect(cornerRadius: 16))
    .forceToCustomLiquidGlass()  // always use the custom renderer
```

It also applies to glass controls, such as `Button.glassStyleButton(shape:prominent:tint:opacity:)`. Pass `forceToCustomLiquidGlass(false)` to let the native API be used where available. The previous `liquidGlassUsesSystemImplementation(_:)` name is deprecated.

### Shapes, tint, opacity, hover

```swift
.liquidGlass(shape: .roundedRect(cornerRadius: 16))
.liquidGlass(shape: .circle)
.liquidGlass(shape: .capsule)

.liquidGlass(
    shape: .capsule,
    opacity: 0.7,          // 0–1, density of the glass (default 0.6)
    tint: .blue,           // optional glass body color
    hoverEffect: true,     // shape-matched hover fill (macOS only)
    angle: .topLeading     // LightAngle: .topLeading, .bottomTrailing, .none, .all
)
```

### Using the glass view directly

```swift
VStack {
    Text("Custom Glass")
        .padding()
}
.background(
    LiquidGlass(shape: .roundedRect(cornerRadius: 20))
        .tint(.purple)
)
```

## Component Styles

### Glass button

```swift
Button("Primary") { /* action */ }
    .glassStyleButton(shape: .capsule, prominent: true, tint: .blue, opacity: 0.8)
```

Uses the system `.glass` / `.glassProminent` button styles on Platform 26+, and falls back to a custom `LiquidGlass`-backed button on older platforms. Shape, prominence, tint, and opacity are all customizable; the custom button keeps its tint while pressed and grows slightly with a spring animation for press feedback.

### Glass toggle

```swift
Toggle("Wi-Fi", systemImage: "wifi", isOn: $isOn)
    .toggleStyle(GlassToggleStyle().tint(.blue))
```

### Glass icon label

```swift
Label("Settings", systemImage: "gear")
    .labelStyle(GlassIconLabel(size: 32).tint(.blue).iconFont(.title2))
```

## AppKit & UIKit Versions (No SwiftUI)

LiquidGlass also ships SwiftUI-free renderers for **AppKit** (macOS) and **UIKit** (iOS/tvOS), backed entirely by AppKit/UIKit + Core Graphics. Use them when your UI is built without SwiftUI.

The pieces, all part of the `LiquidGlass` module:

- **`LiquidGlassShape`** – SwiftUI-free shape model (`roundedRect`, `circle`, `capsule`) producing `CGPath`s
- **`LiquidGlassRenderer`** – Quartz drawing of the whole effect: neutral highlight / tinted body, v26/v27 outline strokes, gray border
- **`LiquidGlassView`** – the platform host: an `NSView` on macOS and a `UIView` on iOS/tvOS that clips a system material to the shape and paints the renderer on top

### AppKit (macOS)

```swift
import AppKit
import LiquidGlass

let glass = LiquidGlassView(shape: .roundedRect(cornerRadius: 16))
glass.tint = NSColor.systemBlue.cgColor
glass.style = .v26          // or .v27
glass.hoverEffect = true    // shape-matched pointer-hover fill
glass.frame = NSRect(x: 0, y: 0, width: 200, height: 100)
container.addSubview(glass)

// Or as a glass background behind existing content:
container.addLiquidGlassBackground(shape: .capsule, tint: nil)
```

### UIKit (iOS/tvOS)

```swift
import UIKit
import LiquidGlass

let glass = LiquidGlassView(shape: .capsule, tint: UIColor.systemBlue.cgColor)
glass.opacity = 0.7
view.addSubview(glass)
glass.translatesAutoresizingMaskIntoConstraints = false
// pin the edges with constraints as usual…

// Or as a glass background:
view.addLiquidGlassBackground(shape: .roundedRect(cornerRadius: 16))
```

While the host window or scene is inactive, both platform views replace the material treatment with the same flat, opaque neutral fill and hairline border the SwiftUI renderers use. AppKit tracks the key window and UIKit tracks `UITraitCollection.activeAppearance`; set `appearsActiveOverride` to pin the appearance for previews or snapshots.

The platform views mirror the SwiftUI fallback layer for layer — a system material clipped to the shape, a neutral highlight (or, with a tint, the tint as the glass body color), then the v26 angular outline or the v27 lens highlight + gray border — all adapting to light/dark appearance. They intentionally draw **no drop shadow**: they are normally embedded edge-to-edge in a host container, whose clipping would cut a shadow extending past the view's bounds. Apply elevation on the container instead (see the [AppKit & UIKit guide](Sources/LiquidGlass/Documentation.docc/AppKitAndUIKit.md)). AppKit uses `.popover` in both appearances, chosen to best match SwiftUI's `.ultraThinMaterial`, composites the frosting at full opacity in both appearances; UIKit uses `.systemUltraThinMaterial` at full opacity. The AppKit view exposes `glass.frostingOpacity` for finer control (`nil` = default, lower = more see-through), and assigning an AppKit material pins it; on UIKit, choose a different `blurStyle` instead. The AppKit view also supports the macOS pointer-hover fill (`hoverEffect`), matching the SwiftUI `hoverEffect` option; UIKit has no hover, like SwiftUI on iOS.

> **Note:** Core Graphics has no native conic gradient, so the v26 angular outline is drawn as a fine fan of gradient wedges. It reads as smooth on thin outlines, but won't be pixel-identical to SwiftUI's `AngularGradient`.

## Platform Behavior

- On **Platform 26+** (iOS 26+ / macOS 26+), `.liquidGlass` renders with the system's native `glassEffect(in:)`.
- On **earlier OS versions**, it automatically falls back to the custom SwiftUI implementation, whose look is chosen by the `liquidGlassVersion(_:)` modifier (`.v26` default, `.v27` dedicated) — same API, no extra work on your side.

## Color Scheme Adaptation

LiquidGlass automatically adapts to light and dark color schemes:

![Light Mode](Sources/LiquidGlass/Documentation.docc/Resources/LiquidGlassShape.png) ![Dark Mode](Sources/LiquidGlass/Documentation.docc/Resources/LiquidGlassShape~dark.png)

## Documentation

Full API documentation is available online in the [LiquidGlass API Reference](https://metneo.github.io/LiquidGlass/documentation/liquidglass/), and via Swift DocC.

## Skill for AI Coding Agents

This repository ships a skill — [`skills/liquidglass/SKILL.md`](skills/liquidglass/SKILL.md) — that teaches AI coding agents (such as Claude Code) how and when to use LiquidGlass: adding the dependency, applying `.liquidGlass(shape:)`, choosing a version with `liquidGlassVersion(_:)`, customizing tint, opacity, and angle, and using the built-in button, toggle, and icon label styles.

Install it by copying the `skills/liquidglass` folder into your agent's skills directory:

```sh
# Claude Code (user-level) — or use .claude/skills/ inside a project
cp -R skills/liquidglass ~/.claude/skills/liquidglass
```

Once installed, the agent picks the skill up automatically whenever you ask for a glass effect in SwiftUI code.

## Architecture

- **`BackgroundShape`** – Enum defining available shapes (`roundedRect`, `circle`, `capsule`) with optimized path generation
- **`LiquidGlass`** – Core view that renders the glass effect with materials and gradients
- **`GlassEffectModifier`** – ViewModifier with Platform 26+ native support and custom fallback
- **`LiquidGlassVersion`** – Target platform selector, configurable via the `.liquidGlassVersion(_:)` view modifier
- **`View+LiquidGlass`** – Convenient view modifier extension (`.liquidGlass`)
- **`GlassToggleStyle` / `GlassIconLabel`** – Ready-made toggle and icon label styles
- **`LiquidGlassShape` / `LiquidGlassRenderer`** – SwiftUI-free shape model and Core Graphics renderer, shared by the AppKit/UIKit host views
- **`LiquidGlassView`** – AppKit (`NSView`, with macOS hover) and UIKit (`UIView`) hosts that render the same effect without SwiftUI

## Contributing

Contributions are welcome! Please submit a Pull Request or open an issue to discuss major changes.

## License

LiquidGlass is available under the MIT license. See the [LICENSE](LICENSE) file for more info.
