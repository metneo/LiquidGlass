# AppKit & UIKit

Render the Liquid Glass effect without SwiftUI.

## Overview

`LiquidGlassView` brings the same frosted-glass design to apps built directly with AppKit (macOS) and UIKit (iOS/tvOS). The view hosts a system material clipped to a ``LiquidGlassShape`` and paints the accent layers — tint wash, highlight, and outline — with ``LiquidGlassRenderer``. No SwiftUI dependency is required.

The platform views always render the custom effect; there is no native `glassEffect(in:)` counterpart to switch to. Both adapt to light and dark appearance automatically, and both are decorative: they never intercept pointer or touch events.

## Active and inactive appearance

Like the SwiftUI renderers, both platform views swap the frosted treatment for a flat, opaque neutral fill with a 1 pt hairline border while their host is inactive — the same stand-in SwiftUI's `InactiveGlass` draws. The fill is fully opaque, so content stacked underneath does not show through; `tint`, `opacity`, and `style` are ignored while inactive.

The state is tracked automatically:

- **AppKit** follows the host window's key status (`NSWindow.isKeyWindow`), mirroring SwiftUI's `appearsActive` on macOS.
- **UIKit** follows the scene's `UITraitCollection.activeAppearance`, the trait SwiftUI's `appearsActive` bridges to.

Set `appearsActiveOverride` to `true` or `false` to pin the appearance — useful for previews and snapshot tests. `nil` (the default) resumes automatic tracking. Read `appearsActive` for the appearance currently in effect.

```swift
glass.appearsActiveOverride = false   // pin the inactive stand-in
glass.appearsActiveOverride = nil     // follow the window/scene again
```

## AppKit

```swift
import AppKit
import LiquidGlass

let glass = LiquidGlassView(shape: .roundedRect(cornerRadius: 16))
glass.tint = NSColor.systemBlue.cgColor
glass.style = .v27          // or .v26
glass.hoverEffect = true    // shape-matched pointer hover
glass.frame = NSRect(x: 0, y: 0, width: 200, height: 100)
container.addSubview(glass)
```

Use the AppKit view as a background behind existing content:

```swift
let glass = container.addLiquidGlassBackground(shape: .capsule)
glass.tint = NSColor.systemIndigo.cgColor
```

### Material and transparency

The AppKit frosting follows an appearance-matched default chosen to match SwiftUI's `.ultraThinMaterial`:

- **Light appearance:** `.popover`, composited at full opacity.
- **Dark appearance:** `.popover`, also composited at full opacity.

Assigning `material` pins a specific `NSVisualEffectView.Material` and restores the default opacity. Use `frostingOpacity` to fine-tune the material view's transparency; lower values let more of the backdrop through. Pass `nil` (the default) to keep the material at full opacity. Note that the system materials are themselves translucent, so content behind the glass shows through, blurred.

```swift
glass.material = .popover       // pins the material
glass.frostingOpacity = 0.6     // optional: lower = more transparent
```

### Hover

Set `hoverEffect` to show a shape-matched fill while the pointer is over the glass. The fill sits behind the frosting: opaque white in light appearance, a faint white wash in dark. Hover is macOS-only, matching the SwiftUI `hoverEffect` option.

## UIKit

```swift
import UIKit
import LiquidGlass

let glass = LiquidGlassView(shape: .capsule, tint: UIColor.systemBlue.cgColor)
glass.style = .v27
glass.translatesAutoresizingMaskIntoConstraints = false
view.addSubview(glass)
// pin the edges with constraints as usual…
```

Or insert it as a background:

```swift
view.addLiquidGlassBackground(shape: .roundedRect(cornerRadius: 16))
```

### Material and transparency

The UIKit view uses `UIBlurEffect.Style.systemUltraThinMaterial` by default, which matches SwiftUI's `.ultraThinMaterial`. Set `blurStyle` to a thinner or thicker system material to change the glass's density. The effect view is never alpha-blended: setting `alpha` below 1 on a `UIVisualEffectView` breaks its blur, so UIKit has no `frostingOpacity` control.

```swift
glass.blurStyle = .systemMaterial
```

## Shapes

``LiquidGlassShape`` mirrors ``BackgroundShape`` with the same three cases:

```swift
LiquidGlassShape.roundedRect(cornerRadius: 16)
LiquidGlassShape.circle
LiquidGlassShape.capsule
```

## Convenience backgrounds

Both platforms provide `addLiquidGlassBackground(shape:tint:opacity:style:...)`, which inserts a `LiquidGlassView` at the back of the receiver's subview stack and returns it for further tuning. The AppKit variant also takes `hoverEffect:`.

## Styles

``LiquidGlassRenderer/Style`` selects the decorative outline, matching the SwiftUI target version:

- `.v26` (default) — the original look: a full angular-gradient outline.
- `.v27` — a horizontal lens highlight along the straight top and bottom edges, brightest at the middle of each edge and fading to nothing where it meets the rounded corner, plus a full-outline gray border. Circles keep a full-outline highlight.

The v27 highlight samples the same edge-falloff curve as the SwiftUI renderer, so the SwiftUI, AppKit, and UIKit glass fade identically. The peak is scaled by appearance: dark appearance scales the lens center and a circle's bright top/bottom on every stack, and the Core Graphics renderer also scales the light peak — its crisp additive stroke approximates SwiftUI's blurred one and would otherwise read hotter. A circle uses the same scaled peak as the lens, so it never reads hotter than its straight edges.

Set `style` directly on the view; the platform views do not read the SwiftUI `liquidGlassVersion(_:)` environment.

The v27 border is a centered stroke, so its outer half renders just outside the shape; the decoration insets the shape by `outlineInset` inside the host bounds, so the stroke stays visible without covering the lens highlight and cannot be clipped by a host that clips to its bounds.

## Layer model

The platform views share one fixed layer stack with the SwiftUI renderer:

1. System material, clipped to the shape
2. Untinted glass: neutral white sheen (light and dark appearance)
   Tinted glass: the tint as the body color (`tint × 0.92` light, `× 0.72` dark), a `plusLighter` tint lift in dark appearance (`× 0.3`), and a faint white specular sheen on top (`× 0.06` light, `× 0.18` dark, scaled by `opacity`)
3. Outline (`.v26` or `.v27`)

The SwiftUI renderer adds one more layer — a soft drop shadow behind the composite. The platform views deliberately omit it: they are normally embedded edge-to-edge in a host container, and the container's clipping would cut a shadow drawn outside the view's bounds. Apply elevation on the host container instead:

```swift
let shape = LiquidGlassShape.roundedRect(cornerRadius: 16)

// AppKit (y-up layer coordinates: negative height = shadow below)
container.layer?.shadowColor = NSColor.black.cgColor
container.layer?.shadowRadius = 15
container.layer?.shadowOffset = CGSize(width: 0, height: -6)
container.layer?.shadowOpacity = 0.05
container.layer?.shadowPath = shape.path(in: container.bounds)

// UIKit (y-down layer coordinates: positive height = shadow below)
container.layer.shadowColor = UIColor.black.cgColor
container.layer.shadowRadius = 15
container.layer.shadowOffset = CGSize(width: 0, height: 6)
container.layer.shadowOpacity = 0.05
container.layer.shadowPath = shape.path(in: container.bounds)
```