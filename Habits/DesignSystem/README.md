# Design system

Every screen is built from the tokens and components in this folder. The rules below keep the app consistent and let one change here restyle every screen.

## Rules

### 1. Tokens only

Screens never use raw values. Colors, fonts, spacing, corner radii, animations and haptics all come from a token:

| Need | Use | Not |
| --- | --- | --- |
| Color | `Color.ds.text`, `Color.ds.primary` | `Color(red:…)`, `.white`, hex |
| Text style | `Font.ds.headline` | `.font(.system(size: 17))` |
| Padding, stack spacing | `Spacing.lg` | `.padding(16)` |
| Corner radius | `Radius.section`, `Radius.pill` | `cornerRadius: 20` |
| Animation | `.dsAnimation(.quick, value:)` | `.animation(.spring(…))` |
| Haptic | `.dsHaptic(.setLogged, trigger:)` | `UIImpactFeedbackGenerator` |

Two SwiftLint rules fail the build when this slips:

- `no_raw_colors`: hex values, `Color(red:)` and `UIColor(white:)` outside `Tokens/Palette.swift` and `Core/Spaces/SpaceTheme.swift`.
- `no_raw_layout_numbers`: number literals in `.padding()`, `spacing:` and `cornerRadius:` outside `Tokens/`. Zero is allowed.

Numbers that change in place (timer, reps, weight) add `.monospacedDigit()` so they don't jitter.

### 2. Add a token before using a new value

If no token fits, add one to the right file in `Tokens/`, with a doc comment saying what it's for, and use it. Don't put a one-off number in a screen. If a new token is close to an existing one, use the existing one.

### 3. Glass on the navigation layer only

Liquid Glass (`.dsGlass()`, `GlassIconButton`) is for things that float above content: top bar buttons, the tab bar and floating actions. Content (rows, sections, cards, steppers) uses the `fill` colors and is never glass.

With Reduce Transparency on, glass falls back to a solid `surface` (or solid `primary` for tinted glass) automatically. Don't build your own fallback.

### 4. One tinted action per screen

Each screen has at most one `TintedButton` (`.dsGlassTinted()`): its main action, such as Finish or +. Secondary actions use `PillButton`, and navigation actions use `GlassIconButton`.

### 5. Sheets use `SheetScaffold`

It gives every sheet a title, Cancel and swipe down to close. Pass `hasChanges:` when the sheet holds unsaved edits and both ways of closing ask "Discard changes?" first. A screen that edits in place uses `.discardChangesDialog` on its Cancel button.

### 6. Space colors come from the environment

`Color.ds.primary`, `accent`, `primaryFill` and `accentFill` take the current space's colors from `\.spaceTheme`, so a component looks right in every space without taking a theme parameter. Neutrals (`bg`, `surface`, `text`, …) are shared by every space.

### 7. Accessibility is part of done

- Everything tappable is at least `Spacing.minTapTarget` (44 pt) in both directions.
- Icon-only buttons take an accessibility label. The components require it.
- Every screen works at the largest Dynamic Type size, with Reduce Transparency and with Reduce Motion. Motion tokens fall back to a short fade under Reduce Motion.

## What's here

```
DesignSystem/
├── Tokens/
│   ├── Palette.swift      Color.ds: 5 base colors (asset catalog) + derived tokens
│   ├── Typography.swift   Font.ds: 7 Dynamic Type styles
│   ├── Spacing.swift      Spacing: xs 4 … section 28, minTapTarget 44, rowIcon 28
│   ├── Radius.swift       Radius: section 26, control 12, pill; concentric(in:padding:)
│   ├── Motion.swift       Motion: standard, quick, bounce, pressed state; .dsAnimation, withMotion
│   └── Haptics.swift      Haptic: setLogged, finish, warning; .dsHaptic
├── Materials/
│   └── Glass.swift        .dsGlass(), .dsGlassTinted()
├── Components/
│   ├── GroupedSection.swift     rows on a fill with separators, header, footer and error
│   ├── ErrorNote.swift          one line on what to fix; .needsFixing tints the row
│   ├── SectionHeader.swift      footnote header with optional accessory
│   ├── ListRow.swift            title, subtitle, icon, value, chevron, accessory
│   ├── EmptyState.swift         icon, title, message, optional action
│   ├── GlassIconButton.swift    icon-only navigation button (glass)
│   ├── TintedButton.swift       the one main action per screen (tinted glass)
│   ├── PillButton.swift         secondary content action, primary or accent role
│   ├── DSPressButtonStyle.swift shared pressed and disabled states
│   ├── SearchBar.swift          floating search field with clear and optional cancel (glass)
│   ├── NoteField.swift          growing text field for notes
│   ├── TextFieldRow.swift       text field as a section row, one line or growing
│   ├── SwipeToRemove.swift      swipe a section row left to remove it
│   ├── SheetScaffold.swift      every sheet's title, Cancel and discard-changes prompt
│   ├── ValueStepper.swift       − value + for reps and weight
│   └── NumberEntryStepper.swift − value + where the number can also be typed
└── DesignSystemCatalogView.swift   every token and component on one screen (Debug menu)
```

Base colors live in `App/Assets.xcassets/Colors`. Space colors live in `Core/Spaces/SpaceTheme.swift`.

## Nested shapes

Rounded shapes inside rounded shapes are concentric: the inner radius is the outer radius minus the padding between them. Use `Radius.concentric(in: Radius.section, padding: Spacing.lg)` rather than picking a number.

## Checking changes

Open the Debug menu (ladybug button) → **Design catalog** on the phone. It shows every token and component. Change a base color in the asset catalog and the catalog, and every screen, should change with it.
