# LiquidGlass — UI Requirements

| | |
|---|---|
| **Document** | LiquidGlass UI Requirements |
| **Version** | 1.8 |
| **Date** | 2026-12-17 |
| **Status** | Proposed |
| **Author** | LiquidGlass maintainers |
| **Applies to** | v2.2.4+ (SwiftUI renderers, AppKit & UIKit renderers) |

This document specifies the **visual design requirements**, **parameter semantics**, **platform behavior**, and **acceptance criteria** for the LiquidGlass frosted-glass effect. It is the reference for both the SwiftUI implementation and the SwiftUI-free AppKit/UIKit implementation, which must render to the same visual spec apart from the documented drop-shadow difference.

> **Revision 1.1** aligns the specification with the current SwiftUI renderers (`LiquidGlassV26` / `LiquidGlassV27`, `GlassEffectModifier`, and the component styles). Values that previously diverged from the code — the v26 stroke alignment, the v27 lens/border colors, the hover fill, the `lightAngle` semantics, and the conic-fan segment count — have been corrected to match what the library actually draws.
>
> **Revision 1.2** removes the drop shadow from the AppKit/UIKit host views. They are embedded edge-to-edge in host containers, whose clipping cut any shadow drawn outside the view's bounds; elevation now belongs to the host container. The SwiftUI renderer keeps its shadow unchanged.
>
> **Revision 1.3** adds the inactive appearance (§5.8) and brings the AppKit/UIKit hosts to parity with the SwiftUI `InactiveGlass` stand-in, including automatic tracking of the host's active state.
>
> **Revision 1.4** stops the v27 lens highlight at the rounded corners: it now covers only the straight top and bottom edges, fading to zero at the corner tangents instead of wrapping around the corner arcs. The falloff curve is fitted to the straight span, so it still starts and ends at zero (REQ-UI-036/037).
>
> **Revision 1.5** aligns tinted glass with the native Liquid Glass design. The neutral sheen is now **white in both appearances** (the native glass reads lighter than its backdrop, including in dark mode, where a black sheen inverted that relationship), and tinted glass no longer uses that sheen as its body: the tint itself is the body color, painted at 92% (light) / 72% (dark) of the tint's alpha, with a 30% additive (`plusLighter`) lift in dark appearance and a faint white specular sheen on top (REQ-UI-002/026/028).
>
> **Revision 1.6** makes the dark-appearance edge highlight readable. The dark `strokeBase` was a mid-gray at 0.2–0.3 alpha (≈10% effective after the v26 gradient stops), which read as almost no edge over the dark body; it is now **white** (v26 alpha `0.5`, v27 alpha `0.9`). Revision 1.6 also records the v27 lens fix: the SwiftUI renderer used `strokeBorder` on the open `HorizontalEdges` path, which clips to the (empty) fill region and erased the whole highlight; it now insets the path and uses a centered `.stroke` at the original `1.2` pt width (REQ-UI-033/036/037).
>
> **Revision 1.7** records the v2.2.14 platform-view changes. The AppKit/UIKit hosts use `.popover` / `.systemUltraThinMaterial` at full opacity in both appearances, and inset the shape by `LiquidGlassRenderer.outlineInset` (0.5 pt) inside their bounds instead of drawing in a bleed margin, so a host that clips to its bounds cannot cut the outline. The v27 vertical rim is removed, and the full-outline border is black at `0.4` (light) / `0.15` (dark) on all three stacks.
>
> **Revision 1.8** records the v2.2.19 v27 highlight changes (REQ-UI-037/038). The lens center and the circle's bright top/bottom are scaled in dark appearance by `LiquidGlassMetrics.darkV27PeakScale` (0.6) on all three stacks, because the additive highlight reads hotter over the dark glass. The AppKit/UIKit renderer additionally scales the light appearance peak by `lightV27PeakScale` (0.6), since its crisp additive tap kernel reads hotter than SwiftUI's 0.2 pt blurred stroke; the SwiftUI renderer keeps the full light peak. The circle highlight now uses the same peak as the lens center (`StrokeFalloff.high` × the appearance's peak scale) in every stack, so a circle does not read hotter than its straight edges.

Every requirement has an identifier (`REQ-*`) and an acceptance test so it can be verified during development and review.

---

## 1. Introduction

### 1.1 Purpose

LiquidGlass provides a frosted-glass ("Liquid Glass") background effect on Apple platforms before **Platform 26** (iOS 26 / macOS 26), where the native `glassEffect(in:)` API is unavailable. On Platform 26+ it automatically uses the system-native effect. The custom implementation must:

- Render a realistic frosted-glass surface using **system materials, gradients, and shadows only** — no Metal, shaders, or external dependencies.
- Adapt to **light and dark** system appearances.
- Provide the effect through **three interchangeable renderer stacks** that must all produce a visually equivalent result:
  1. **SwiftUI fallback** (`.liquidGlass(...)`, `LiquidGlass` router → `LiquidGlassV26`/`LiquidGlassV27`),
  2. **AppKit** (`LiquidGlassView` for macOS),
  3. **UIKit** (`LiquidGlassView` for iOS/tvOS).

### 1.2 Audience

UI/UX reviewers, maintainers, and implementers of the renderer stacks. It also serves as a test plan for visual regressions.

### 1.3 Related documents

- `README.md` — usage.
- `CHANGELOG.md` — release history.
- `Package.swift` — supported platforms.

---

## 2. Scope

### 2.1 In scope

- The glass **background effect**: frosted material, tint wash, highlight, decorative outline strokes, and drop shadow (the drop shadow is SwiftUI-only — see §5.4).
- The three **shape** types: rounded rectangle, circle, capsule.
- **Customization parameters**: tint, opacity, target platform version (v26/v27). (`lightAngle` remains in the API for compatibility but does not affect the current renderers.)
- **Platform-adaptive behavior** (native vs. custom renderer) and **light/dark adaptation**.
- **AppKit/UIKit parity** with the SwiftUI renderer.
- The **v26** and **v27** outline styles (see §5.5, §5.6).

### 2.2 Out of scope (non-goals)

- Pixel-for-pixel equality with Apple's native Liquid Glass hardware effect.
- Match-finding a real background photo (no motion parallax, no lens distortion).
- New shape types beyond `roundedRect`, `circle`, `capsule` (future work).
- Recreating the AppKit/UIKit views as drop-in replacements for SwiftUI `Material`/`ShapeStyle` compositing.

---

## 3. Terminology

| Term | Meaning |
|---|---|
| **Platform 26** | iOS 26 / macOS 26 (also tvOS/watchOS 26), where the native `glassEffect(in:)` exists. |
| **Custom renderer** | The `LiquidGlass`-based implementation used below Platform 26 (or forced via `forceToCustomLiquidGlass()`; deprecated alias `liquidGlassUsesSystemImplementation(false)`). |
| **Backdrop** | The system material or blur that produces the frosting. |
| **Tint wash** | The tint used as the glass body color (near-opaque in light appearance, luminous in dark). |
| **Tint lift** | An additive (`plusLighter`) pass of the tint, used in dark appearance so the tinted body stays luminous. |
| **Specular sheen** | A faint white lift over tinted glass, keeping it reading as glass. |
| **Highlight fill** | A white sheen (light) or translucent black veil (dark) over the material; the dark veil keeps untinted glass black and see-through. |
| **Outline / stroke** | The decorative edge lighting around the shape (`v26` angular gradient or `v27` lens highlight + gray border). |
| **LightAngle** | `topLeading`, `bottomTrailing`, `none`, `all` — retained for API compatibility. The current v26/v27 renderers accept it but derive their highlight geometry from the shape, so it does not change the rendered look. |
| **Version** | `.v26` (original look) or `.v27` (dedicated look), selected via `liquidGlassVersion(_:)` (default `.v26`). It selects the **custom fallback** look; Platform 26+ still prefers the native effect unless the custom renderer is forced. |

---

## 4. Functional Requirements

### 4.1 Effect primitives

The glass effect is produced by a fixed layer stack. The stack MUST be rendered in this order so the appearance is deterministic:

```
1. Backdrop      — system material (frost), clipped to the shape

   Untinted glass:
2. Highlight     — white sheen (light) / translucent black veil (dark), clipped to the shape

   Tinted glass (the tint is the body color instead of the neutral sheen):
2. Tint wash     — tint × 0.92 (light) / × 0.72 (dark) alpha, clipped to the shape
3. Tint lift     — dark appearance only: tint × 0.3 alpha, `plusLighter`
4. Specular      — white × 0.06 (light) / × 0.18 (dark) alpha × opacity, on top

5. Outline       — v26: angular-gradient stroke
                   v27: horizontal lens stroke, then a full-outline gray border
6. Shadow        — soft black drop shadow behind the whole composite
                   (SwiftUI renderer only; the AppKit/UIKit hosts omit it — §5.4)
```

When the host is inactive, the entire stack is replaced by the opaque stand-in in §5.8.

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-001 | The effect MUST be drawn with system materials, gradients, and shadows; no Metal/shader code is permitted. | Source review: no `MTKView`, `MTL*`, or `.layer` `CALayer` shader source in the render stack. |
| REQ-UI-002 | The layer stack in §4.1 MUST be composited in the listed order: untinted glass veils the material with the neutral sheen (white in light, black in dark); tinted glass uses the tint as its body color. | Visual test: tinted glass reads as a saturated, near-opaque colored body, while untinted glass reads as a lifted neutral surface in light appearance and a dark, translucent pane in dark appearance. |
| REQ-UI-003 | Each renderer stack (SwiftUI, AppKit, UIKit) MUST implement the same stack, except that the platform hosts omit the drop shadow (§5.4). | Side-by-side screenshots of all three renderers at the same size/params differ only by implementation tolerance (see §11.2) and the platform views' missing shadow. |

### 4.2 Shapes

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-004 | `roundedRect(cornerRadius:)` draws a rounded rectangle with the given corner radius, clamped to half the smaller dimension. | Corner radius renders at the requested value; a radius larger than half the smaller side caps gracefully. |
| REQ-UI-005 | `circle` draws a circle centered in the available bounds, sized to the smaller dimension. | Non-square frames center the circle without distortion. |
| REQ-UI-006 | `capsule` draws a pill whose corner radius equals half the smaller dimension. | Any aspect ratio produces a stadium with fully rounded ends. |
| REQ-UI-007 | Empty or zero/negative bounds MUST render nothing (no crash, no artifacts). | Unit test: zero-size and negative-size frames return empty geometry. |
| REQ-UI-066 | SwiftUI rounded rectangles use **continuous** corner curves (`Path(roundedRect:cornerRadius:style:.continuous)`). The AppKit/UIKit shape model approximates them with circular arcs (`addRoundedRect`). | Side-by-side shapes read equivalently at outline widths ≤ 1.5 pt (see §11.2 tolerance). |

### 4.3 Customization parameters

| Param | Default | Semantics |
|---|---|---|
| `opacity` | `0.6` | Gloss density. Range `0…1`. Scales the highlight fill (see REQ-UI-010). |
| `tint` | `nil` | Optional glass body color, matching the native `Glass.tint` design (§5.2). When `nil` the glass stays neutral. Also colors the outline base when set (§5.5). |
| `lightAngle` | `.topLeading` | Accepted for API compatibility. The current v26/v27 renderers ignore it; their highlight geometry is derived from the shape. |
| `version` | `.v26` | Selects the custom fallback look: `.v26` angular outline, `.v27` lens + gray border. On Platform 26+ the native `glassEffect(in:)` is used unless the custom renderer is forced. |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-008 | All rendering parameters (`shape`, `tint`, `opacity`, `version`) MUST be adjustable per instance and reflected on redraw. `lightAngle` is API-compatibility only and does not alter the current renderers' output. | Change each rendering parameter at runtime; the effect updates without recreating the view. |
| REQ-UI-009 | A `tint == nil` MUST render a neutral glass with no color cast. | White background sample: neutral glass has no hue offset (gray-scale samples). |
| REQ-UI-010 | Increasing `opacity` MUST increase highlight strength monotonically. | Compare `opacity = 0.2` vs `0.8` on a fixed background: `0.8` shows a stronger sheen. |
| REQ-UI-011 | Invalid parameter values (`opacity` outside `0…1`, negative corner radius) MUST be clamped, not crash. | Unit tests pass with `opacity = 2.0`, `opacity = -1`, `cornerRadius = -5`. |

### 4.4 Platform-adaptive behavior

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-012 | On Platform 26+, `.liquidGlass(...)` MUST prefer the native `glassEffect(in:)`. | Run on iOS/macOS 26+: rendering uses the native API (verified via implementation-selection flag). |
| REQ-UI-013 | Below Platform 26, `.liquidGlass(...)` MUST fall back to the custom renderer. | Run on an OS older than 26: custom look renders without crashing. |
| REQ-UI-014 | `forceToCustomLiquidGlass()` (deprecated alias: `liquidGlassUsesSystemImplementation(false)`) MUST force the custom renderer even on Platform 26+. It applies to `.liquidGlass(...)` and to the glass controls. | With the flag set on Platform 26+, the custom look renders. |
| REQ-UI-015 | The AppKit/UIKit `LiquidGlassView` MUST render the custom look unconditionally (there is no native equivalents there). | It renders the same visuals on any supported OS version. |
| REQ-UI-067 | Below Platform 26, the `\.liquidGlassVersion` environment value MUST select `LiquidGlassV26` or `LiquidGlassV27`. On Platform 26+ it only applies when the custom renderer is forced. | `.v27` shows the V27 outline below 26, and the V27 look under `forceToCustomLiquidGlass()` on 26+. |

### 4.5 Light/dark adaptation

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-016 | The effect MUST switch palettes automatically with the system light/dark appearance. | Toggle system appearance; the highlight and outline palettes update (values per §5), as does the SwiftUI renderer's shadow palette. |
| REQ-UI-017 | The AppKit/UIKit views MUST repaint on appearance change. | `viewDidChangeEffectiveAppearance` (AppKit) and `traitCollectionDidChange` (UIKit) trigger redraws (verified by hook instrumentation or visual test). |
| REQ-UI-018 | In dark mode the glass reads as a dark, translucent pane over its surroundings — blacker and more see-through than a gray frosted fill; in light mode it reads like a thin bright surface (original v26-style behavior). | Visual review against §5 reference values. |

### 4.6 AppKit/UIKit parity

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-019 | The AppKit view (`NSView`) and UIKit view (`UIView`) MUST expose the same shape/tint/opacity/style parameters with the same defaults as the SwiftUI renderer. | API comparison: `shape`, `tint`, `opacity` (default `0.6`), `style` (`v26`/`v27`). |
| REQ-UI-020 | Both platform views MUST render the same geometry for the same shape/parameters. | Same-size screenshot at 1× and 2× scale: shapes align within 1 pt. |
| REQ-UI-021 | The platform views MUST provide a shape-conforming hit surface (interaction not required through the glass itself). | Glass views are non-interactive; they do not block interaction when configured as backgrounds. |
| REQ-UI-022 | The v26 angular-gradient outline MAY be approximated by a finite conic fan (Core Graphics has no native conic gradient); it MUST read as smooth at typical outline widths (≤1.5 pt). | No visible banding/seams on a 200×100 sample at 2× scale. |

---

## 5. Visual Design Specification

All values below are authoritative for both the SwiftUI and AppKit/UIKit implementations.

### 5.1 Frosted backdrop

| Mode | SwiftUI | AppKit | UIKit |
|---|---|---|---|
| Backdrop | `.ultraThinMaterial` | Appearance-matched `NSVisualEffectView` default: `.headerView` (light) / `.popover` (dark) — the closest SwiftUI match | `UIVisualEffectView` `.systemUltraThinMaterial` (default) |
| Clipping | Shape's `fill` | `CAShapeLayer` mask on the material's container | Effect view corner-radius clipping (`clipsToBounds`) |
| Blending | In-stack | `.withinWindow` | In-stack (system) |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-023 | The frosting MUST be confined to the shape — nothing renders outside the shape boundary. | Screenshot: no blur rectangle visible beyond shape edges. |
| REQ-UI-024 | The backdrop MUST remain a system material (live blur of the content behind). | Place a moving background behind a large glass view: the region in front of it stays blurred. |
| REQ-UI-025 | AppKit/UIKit material choices MUST be configurable (`.material`/`.blurStyle` properties). Assigning an AppKit material pins it; the default follows the appearance-matched mapping above. | Changing the property updates the backdrop without recreating the view. |

> **Known caveat:** masked visual-effect views are slightly version-fragile on some macOS releases; the container-view + mask technique is the mitigation. If a specific macOS version ignores the mask, the frosting may appear rectangular — tracked as risk R-1 (§13).
>
> **UIKit clipping note:** masking a `UIVisualEffectView` through an ancestor `CAShapeLayer` can render the backdrop black on recent iOS versions. The UIKit view therefore clips the effect view with its own corner radius (`clipsToBounds`), which is exact for rounded rectangles, capsules, and circles. The host, container, and decoration views are also explicitly non-opaque so the blur never samples a black backing store.
>
> **Material parity note:** no public `NSVisualEffectView.Material` reproduces SwiftUI's `.ultraThinMaterial` exactly. The AppKit default is chosen by measurement — `.popover` in both appearances — and the frosting is composited at full opacity in both appearances. The system materials remain translucent, so content behind the glass shows through, blurred. `frostingOpacity` overrides this per view. Assigning a material explicitly pins it and restores the default opacity. UIKit's `.systemUltraThinMaterial` matches SwiftUI at full opacity. The AppKit view exposes `frostingOpacity` for override; the UIKit view is tuned through `blurStyle` because a `UIVisualEffectView` must not be alpha-blended. The residual difference is a slight desaturation of the AppKit backdrop; exact parity would require the private SwiftUI material recipe. Note that the system materials are themselves translucent: content behind the glass still shows through, blurred.

### 5.2 Tint wash

| Step | Value |
|---|---|
| Fill | `tint` at alpha `tint.alpha × 0.92` (light) / `tint.alpha × 0.72` (dark) |
| Composition | direct (source-over), over the material; the neutral §5.3 sheen is omitted for tinted glass |
| Dark-appearance lift | `tint` at alpha `tint.alpha × 0.3`, `plusLighter`, drawn after the wash |
| Specular sheen | White at alpha `0.06 × opacity` (light) / `0.18 × opacity` (dark), drawn on top |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-026 | With a tint set, the tint MUST be the glass body color — vivid and near-opaque in light appearance, luminous in dark appearance — not a subtle cast: 92% of the tint's alpha in light and 72% in dark, a 30% additive lift in dark, and a faint white specular on top. | Color-pick the interior over a neutral background: the hue matches the tint, the channel spread is clearly saturated, and in dark appearance the body reads brighter than the neutral backdrop rather than collapsing into it. |
| REQ-UI-027 | The wash MUST be independent of `opacity` (per the SwiftUI implementation); only the specular sheen scales with `opacity`. | Changing `opacity` alone does not alter the wash. |

### 5.3 Highlight fill (untinted glass)

Tinted glass uses the tint as its body color instead (§5.2); its only white overlay is the faint specular sheen.

| Mode | Alpha formula |
|---|---|
| Light | `highlightAlpha = (1.0 × opacity) × 0.75` → white fill |
| Dark | `highlightAlpha = (0.45 × opacity) × 0.75` → black fill |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-028 | For untinted glass at default `opacity = 0.6`, the highlight renders white at ~0.45 alpha in light appearance and black at ~0.20 alpha in dark appearance. | Sample matches within ±0.05 alpha. |
| REQ-UI-029 | The highlight MUST be clipped to the shape (no sheen beyond the shape's edges). | Screenshot review. |

### 5.4 Soft shadow

**SwiftUI renderer only.** The values below apply to `LiquidGlassV26` / `LiquidGlassV27`.

| Property | Value |
|---|---|
| Color | Black |
| Radius | 15 pt |
| Offset | (0, –6) in the renderers' y-up space (i.e., shadow falls below the shape on screen) |
| Alpha | light `0.05`, dark `0.1` |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-030 | In the SwiftUI renderer, a soft drop shadow of radius 15 pt and 6 pt downward offset MUST render behind the composite (below the material, per §4.1 order). | Screenshot over a plain background: a subtle dark plane lifts the glass off the background. |
| REQ-UI-031 | The shadow MUST follow the shape outline. | Shadow path mirrors the shape for all three shapes. |
| REQ-UI-032 | The shadow's darkness MUST scale with appearance (darker in dark mode). | Light vs. dark screenshots differ by the alpha above. |
| REQ-UI-072 | The AppKit/UIKit host views MUST NOT draw a drop shadow. | Source review: no `shadow…` layer properties set by either host view. |
| REQ-UI-073 | Test fixtures that compare the SwiftUI renderer against the platform hosts MUST account for the missing platform shadow. | The visual comparison in §11.2 excludes the shadow region. |

> **Why the platform hosts omit the shadow:** a platform glass view is normally embedded edge-to-edge in a host container (for example via `addLiquidGlassBackground` or Auto Layout edge constraints). Any shadow drawn outside the view's bounds is clipped by that container — on AppKit a layer-backed parent clips by default — so the shadow would render as a hard-edged sliver or not at all. Elevation therefore belongs to the host container, which can also expand its bounds to make room for it. See the [AppKit & UIKit guide](Sources/LiquidGlass/Documentation.docc/AppKitAndUIKit.md) for per-platform `layer.shadow…` snippets.

### 5.5 v26 outline (default, `style = .v26`)

The v26 outline is the **original look**: a 5-stop angular gradient stroked around the full shape.

| Property | Value |
|---|---|
| Stroke | Full shape path, **centered** `.stroke(...)` (half of the 1 pt line falls outside the shape), blend mode `plusLighter`, not clipped by SwiftUI |
| Base color `strokeBase` | `tint` set in light appearance: `tint` at alpha `0.3`; light untinted: white; **dark: white at alpha `0.18`** (both tinted and untinted) |
| High stop | `strokeBase` at alpha `× 0.7` |
| Low stop | `strokeBase` at alpha `× 0.1` |
| Cross-stack parity | SwiftUI keeps its centered stroke unclipped. AppKit/UIKit draw the same centered stroke at `2 ×` width and clip it to the shape, so the visible 1 pt sits fully inside. Stop alphas are identical across stacks (no scaling). |
| Stop layout | `high@0`, `low@mid1`, `high@0.5`, `low@mid2`, `high@1` |
| Angles | Circle: `startAngle = π+π/4`, `mid1 = 0.25`, `mid2 = 0.75`. Rounded rect / capsule: geometry-derived (`v26AngleParameters`) |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-033 | The full outline MUST follow the shape edge with gradient stops exactly as specified. | Visual/regression test against the reference implementation. |
| REQ-UI-034 | The highlight of the outline MUST be brighter top-leading and fade through the geometry-derived angles (45° diagonal character). | Screenshot shows a bright diagonal emphasis on the upper-left of rounded rect/capsule shapes. |
| REQ-UI-035 | The `plusLighter` (additive) blend MUST be used for the outline. | On a bright background the outline brightens rather than darkens. |

### 5.6 v27 outline (`style = .v27`)

The v27 outline is a **dedicated look**: a horizontal "lens" highlight on the straight top/bottom edges plus a full-outline gray border.

| Property | Value |
|---|---|
| Lens stroke | Line width `1` pt, **centered** `.stroke` on the shape edge (half the band outside), blend mode `plusLighter`, not clipped to the shape |
| Lens gradient (rounded rect / capsule) | Left→right, fitted to the straight span: transparent at both corner tangents, peaking mid-edge at `strokeBase × StrokeFalloff.high`, scaled by the appearance's peak scale (v2.2.19: dark `0.6` on all stacks; AppKit/UIKit light also `0.6`, SwiftUI light `1`). Sampled from the shared `StrokeFalloff` curve |
| Lens geometry | Only the straight top and bottom segments, stopping at the corner tangents (`HorizontalEdges` path). The highlight fades to zero where each edge meets the rounded corner and does not extend into it. SwiftUI strokes the open path with a plain centered `.stroke` — no inset, no shape clipping; `strokeBorder` must not be used because it clips to the shape's fill region, which is empty for an open path and erases the highlight |
| Circle outline | Full circle, line width `1` pt: top→bottom `strokeBase`, transparent `@ 0.5`, `strokeBase`. Since v2.2.19 the bright ends use the lens center's peak (`StrokeFalloff.high` × the appearance's peak scale) so a circle does not read hotter than the straight edges |
| Dark border | Full outline, **centered** `.stroke(...)`, line width `0.1` pt, `Color.black`; alpha light `0.4`, dark `0.15`. Drawn outside the `plusLighter` group |
| Platform-view note | AppKit/UIKit draw the lens as the same centered `1 pt` stroke, with the shape inset inside the host bounds so both halves are visible exactly as in SwiftUI and a clipping host cannot cut them. The gray border is likewise a centered stroke drawn in that inset. Border and lens colors match SwiftUI exactly (border `0.4`/`0.15`; the lens curve is fitted to the straight span in both). |
| Base color `strokeBase` | Light appearance: same as v26 (`tint × 0.3` when tinted, else white). **Dark appearance: white at alpha `0.18`**, matching v26 — the lens's additive blend and `StrokeFalloff` peak lift it on their own, and a higher base read as too bright |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-036 | The lens highlight MUST appear only along the straight top and bottom edges — NOT along the vertical sides and NOT extending into the rounded corners. It fades to zero where each edge meets a corner tangent. | Screenshot: vertical sides and corner arcs show only the faint gray border. |
| REQ-UI-037 | The lens gradient MUST brighten toward the horizontal center and fade to zero before the corners. | The center stop reaches `strokeBase`; the stops at both corner tangents are transparent. |
| REQ-UI-038 | Circles use the full-outline highlight (no straight edges). | Circle in v27 shows a full bright top/bottom ring. |
| REQ-UI-039 | The full-outline gray border MUST be present around the entire shape in v27 only. | v26 shapes have no full border; v27 shapes do. |

### 5.7 Coordinate conventions

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-040 | All three stacks MUST use a shared coordinate origin/top meaning so the highlight orientation is identical (top of the shape = screen top). | The AppKit/UIKit renderer normalizes to a y-up context and mirrors the conic start angle and sweep; the SwiftUI renderer uses its native flipped coordinates. Screenshots align. |

### 5.8 Inactive appearance

When the host is inactive, all three renderer stacks replace the visual effect with the flat stand-in inactive system controls use.

| Property | Value |
|---|---|
| Fill | Opaque neutral gray: light `white 0.94`, dark `white 0.21` |
| Border | Centered hairline stroke, line width `1` pt: light `white 0.78`, dark `white 0.11` |
| Ignored | `tint`, `opacity`, and `style` — the stand-in is identical for v26 and v27 |
| Composition | Fully opaque: content stacked underneath MUST NOT show through |
| Trigger (SwiftUI) | `appearsActive == false` |
| Trigger (AppKit) | Host window resigns key (`NSWindow.isKeyWindow == false`) |
| Trigger (UIKit) | Scene trait `UITraitCollection.activeAppearance == .inactive` |

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-074 | When the host window (SwiftUI/AppKit) or scene (UIKit) is inactive, every renderer stack MUST replace the material, tint wash, highlight, and outline with the opaque stand-in above. | Inactive screenshots of SwiftUI, AppKit, and UIKit agree; no frosting or accent layers are visible. |
| REQ-UI-075 | The stand-in MUST use the fill and border values in the table and ignore `tint`, `opacity`, and `style`. | Changing those parameters does not alter the inactive appearance. |
| REQ-UI-076 | The inactive fill MUST be fully opaque so underlying content cannot show through. | Place colored content behind an inactive glass: no color bleeds through the shape. |
| REQ-UI-077 | AppKit/UIKit MUST track the inactive state automatically and expose an override that pins the appearance for previews and snapshots. | Deactivate the window/scene: the view switches to the stand-in; `appearsActiveOverride` pins either state, and `nil` resumes automatic tracking. |

---

## 6. Layout & Sizing

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-041 | The effect MUST scale to any non-empty frame; strokes keep their point thickness regardless of size. | Same code at 50×25 and 400×200: strokes remain 1 pt, geometry recalculates. |
| REQ-UI-042 | The glass must not impose layout on surrounding content (AppKit view exposes a sane intrinsic size of 100×60 points). | No constraint ambiguity when embedding. |
| REQ-UI-043 | The glass background MUST sit behind content without capturing pointer/touch events (background usage). | Interaction targets behind the glass remain hittable (backgrounds are non-interactive). |

---

## 7. Component Styles

The library also provides ready-made **SwiftUI** styles that reuse the glass look. The AppKit/UIKit stacks currently expose only the `LiquidGlassView` primitive; control counterparts are future work.

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-044 | `Button.glassStyleButton(shape:prominent:tint:opacity:)` renders a glass button. Defaults: `shape = .roundedRect(cornerRadius: 12)`, `prominent = false`, `tint = nil`, `opacity = 0.8`. The label receives 5 pt padding over the glass, using `.buttonStyle(.plain)`. | Button looks glassy on both paths; parameters take effect. |
| REQ-UI-045 | `GlassToggleStyle` renders an animated glass toggle. Defaults: `height = 25`, horizontal `padding = 8`, glass `opacity = 0.6`, all customizable via `.height/.padding/.tint/.glassOpacity`. | Toggle animates and honors customization. |
| REQ-UI-046 | `GlassIconLabel` renders a circular glass platter behind its icon. The platter uses `tint ?? .accentColor` at glass opacity `0.2`, sized `size × size`; the icon uses `iconFont` and `iconTint ?? tint ?? .primary`. `.iconOnly()` hides the title. | Label renders with the glass platter. |
| REQ-UI-047 | Component styles MUST not crash or distort at minimum content sizes. | Run each at zero/one-char content. |
| REQ-UI-068 | On Platform 26+ the glass button MUST use the native `.glass` / `.glassProminent` styles (`.borderedProminent` on visionOS) unless the custom renderer is forced, mapping the `BackgroundShape` to `buttonBorderShape` on macOS 14+ / iOS 17+. | Native path selected on 26+; shape mapping visible. |
| REQ-UI-069 | In the custom glass button, the tint MUST be `nil` while pressed and `prominent ? (tint ?? .accentColor) : nil` otherwise; hover feedback MUST be enabled only while not pressed. | Pressed state clears the tint; prominent buttons show the accent/tint color. |
| REQ-UI-070 | `GlassToggleStyle` MUST show the full label when on — title plus a filled symbol (icon tinted when `tint` is set) in a capsule with horizontal padding and the configured height — and only the symbol in a `height × height` circle when off. It animates `0.3 s` ease-in-out with an opacity (+ symbol-effect where available) transition; tapping toggles the state. | Toggle expands/collapses smoothly and matches the capsule/circle shapes. |

---

## 8. Interaction & Feedback

The hover highlight is the shared `GlassHoverEffect` modifier. It draws a shape-matched fill **behind** the glass background (the modifier is applied after the glass background), gated to macOS `onHover`. Light mode uses an opaque white fill; dark mode uses `.quinary` (on OS versions without hierarchical styles it falls back to `gray × 0.3`). The fill animates in and out with an explicit animation, and is off entirely when `hoverEffect` is `false`.

The AppKit ``LiquidGlassView`` exposes the same behavior through its `hoverEffect` property, drawing a shape-clipped fill *below* the frosting (opaque white in light appearance, a faint white wash in dark). UIKit has no hover, matching SwiftUI's macOS-only behavior.

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-048 | `.liquidGlass(..., hoverEffect: true)` — and `LiquidGlassView.hoverEffect` on AppKit — MUST show a subtle shape-matched fill on pointer hover (macOS only): white in light mode, `.quinary` in dark mode. | Hover shows the fill; leaving clears it, animated with an explicit duration. |
| REQ-UI-049 | Hover feedback MUST NOT be active on non-hover-capable platforms or when `hoverEffect` is off. | Check iOS (no hover) and macOS with the flag off. |
| REQ-UI-050 | The hover fill MUST match the shape (rounded rect/circle/capsule), not a rectangle. | Screenshot during hover. |
| REQ-UI-071 | Hover highlighting MUST be non-destructive: it adds a separate background fill and MUST NOT alter the glass renderer's tint, highlight, or outline. | Toggling hover changes only the fill behind the glass; the glass layers render identically. |

---

## 9. Accessibility

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-051 | The glass MUST NOT be presented as an accessibility element on its own; it is decorative. | VoiceOver does not announce the glass views/elements. |
| REQ-UI-052 | Foreground content over glass MUST remain legible at the default contrast ratio with `opacity = 0.6` over a mid-tone background. | Measure contrast of sample text over glass ≈ over the raw background (degradation < 10%). |
| REQ-UI-053 | Concise titles/captions MUST not be duplicated; ephemeral status changes SHOULD use existing system announcements only. | No duplicate accessibility labels added. |

---

## 10. Performance & Rendering

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-054 | The SwiftUI renderer MUST reuse path geometry across frames (no per-frame shape allocation during animation). | `CustomShape.path` builds paths directly; no throwaway system-shape allocations (source review + instruments). |
| REQ-UI-055 | The AppKit/UIKit renderers MUST redraw only when parameters, bounds, or appearance change — not continuously. | CPU is idle when the view is static (Instruments: no continuous display cycle). |
| REQ-UI-056 | A static glass view MUST not animate or re-render unless animated explicitly by the caller. | Screen capture over 2 s shows identical composited frames. |
| REQ-UI-057 | The conic-fan approximation MUST use a fixed segment count adequate for the stroke thickness (`240` wedges in the platform renderer). | No performance regression on mid-rate devices at typical sizes. |

---

## 11. Testing & Acceptance Criteria

### 11.1 Unit tests

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-058 | Shape geometry MUST be covered by unit tests (all three shapes, corner-radius clamping, degenerate bounds). | Test suite passes. |
| REQ-UI-059 | Parameter clamping MUST be covered (opacity/radius ranges). | Tests pass for out-of-range inputs (REQ-UI-011). |
| REQ-UI-060 | Defaults MUST match the specification (§4.3). | Tests assert `opacity == 0.6`, version `.v26`. |

### 11.2 Visual regression

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-061 | Each renderer stack MUST have a golden sample per mode (light/dark), shape, and style. | Diff of a fresh render vs. golden ≤ small tolerance (anti-aliased pixels allowed ±1). |
| REQ-UI-062 | SwiftUI vs. AppKit vs. UIKit MUST agree at 1× within tolerance, excluding the SwiftUI-only shadow region (§5.4). | Pixel diff passes inside the shape and its outline; the v26 fan approximation reads equivalent (REQ-UI-022). |

### 11.3 Manual QA checklist

- [ ] Frosting clips exactly to the shape (REQ-UI-023). 
- [ ] Tint wash present only with tint set (REQ-UI-026).
- [ ] Highlight brightens with opacity (REQ-UI-010).
- [ ] SwiftUI shadow sits below and follows the shape (REQ-UI-030/031); platform hosts draw no shadow (REQ-UI-072).
- [ ] v26 diagonal outline; v27 lens top/bottom + gray border (REQ-UI-033/036/039).
- [ ] Hover fill is white (light) / `.quinary` (dark), shape-matched, and animated (REQ-UI-048/050).
- [ ] Light/dark switch repaints all stacks (REQ-UI-016).
- [ ] Inactive window/scene shows the opaque neutral stand-in across all stacks (REQ-UI-074→077).
- [ ] Native vs. custom selection works (REQ-UI-012→014).
- [ ] AppKit/UIKit sample apps render all three shapes in both styles.

---

## 12. Constraints & Dependencies

| ID | Requirement | Acceptance |
|---|---|---|
| REQ-UI-063 | Zero runtime dependencies; the effect is built from platform primitives. | `Package.swift` lists no runtime `dependencies` (only dev-only DocC/SwiftLint plugins). |
| REQ-UI-064 | The implementation MUST support the package's deployment floors: iOS 15+, macOS 12+, tvOS 15+, watchOS 8+. | The package builds at each floor (CI matrix). |
| REQ-UI-065 | Where a newer SDK API is unavailable at the deployment floor, an equivalent older API MUST be used. | e.g., `CGColor` conversion uses the API available at the floor (see change notes in CHANGELOG). |

---

## 13. Risks & Open Questions

| ID | Risk / Question | Mitigation / Status |
|---|---|---|
| R-1 | Masked `NSVisualEffectView` can ignore its mask on some macOS releases, showing a rectangular blur. | Container-view + layer-mask technique is the mitigation. Verify on target OS matrix; fallback: internal content clipping. |
| R-2 | Conic-fan approximation is not pixel-identical to SwiftUI `AngularGradient`. | Acceptance tolerance defined (REQ-UI-022/062); no functional impact. |
| R-3 | The two outline styles (v26/v27) intentionally differ; adding more styles is future work. | `LiquidGlassRenderer.Style` is an enum — extensible without breaking callers. |
| R-4 | ~~The platform v27 lens used `×0.1` end stops and a black 0.10 border.~~ | Resolved: the renderer now uses SwiftUI's lens stops and the same black `0.4`/`0.15` border. |
| Q-1 | Should AppKit/UIKit `LiquidGlassView` gain hover/pointer feedback and control counterparts matching the SwiftUI `glassHoverEffect` and component styles? | Resolved for the effect view: AppKit `LiquidGlassView.hoverEffect` matches §8; UIKit has no hover. Control counterparts remain out of scope and SwiftUI-only (§7). |
| Q-2 | Should the UI requirement doc live in DocC for discoverability? | Currently a repo-root markdown; can be re-homed if desired. |
