# iOS Design System & Navigation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the iOS app a reusable design system (colors, typography, base components, light+dark) and replace the Spec-1 `MainPlaceholderView` with a real `TabView` navigation shell (5 tabs, special "+" sheet behavior), with every tab showing a generic placeholder screen until Specs 3/4/6/7 fill in real content.

**Architecture:** Design tokens live under `Core/DesignSystem/` (Asset Catalog Color Sets + a thin Swift wrapper, plus typography helpers) so every future feature spec consumes `Color.appX`/`AppTypography.x` instead of hardcoding hex values. Navigation logic that has a real decision to make (the "+" tab's intercept-and-sheet behavior) is extracted into a pure, unit-tested function, exactly like Spec 1's `SessionRouter` — everything else in this spec is SwiftUI view code with no independent logic to unit test.

**Tech Stack:** Swift 6, SwiftUI, XCTest, Asset Catalog Color Sets (light/dark), SF Symbols. No new external dependencies.

**Spec:** `docs/superpowers/specs/2026-08-19-ios-design-system-navigation-design.md`

## Global Constraints

- iOS 17.0 minimum deployment target — `@Observable`, `sensoryFeedback(_:trigger:)`, all already in use since Spec 1.
- Reuse the web app's existing palette and type choices (Georgia serif, SF Mono numerals) — do not invent a new visual identity.
- Every color is declared once as an Asset Catalog Color Set with both "Any" (light) and "Dark" appearances — never a hardcoded hex `Color(red:green:blue:)` in view code.
- All user-facing strings pt-BR, matching Spec 1's convention.
- No feature screens (dashboard, transactions, cards, debts, profile) get real content in this spec — every tab/sheet shows the shared `PlaceholderScreen`. Building real content here would be scope creep into Specs 3/4/6/7.
- Any navigation decision with actual logic (not just view layout) is a pure, unit-tested function — matches Spec 1's `SessionRouter` precedent.

---

## File Structure

```
ios/PainelFinanceiro/
├── Resources/
│   └── Assets.xcassets/
│       ├── Contents.json
│       ├── Ink.colorset/Contents.json
│       ├── Paper.colorset/Contents.json
│       ├── PaperDim.colorset/Contents.json
│       ├── TextPrimary.colorset/Contents.json
│       ├── TextDim.colorset/Contents.json
│       ├── Line.colorset/Contents.json
│       ├── OK.colorset/Contents.json
│       ├── OKBackground.colorset/Contents.json
│       ├── Alert.colorset/Contents.json
│       ├── AlertBackground.colorset/Contents.json
│       ├── Gold.colorset/Contents.json
│       └── GoldBackground.colorset/Contents.json
├── Core/
│   └── DesignSystem/
│       ├── Color+AppPalette.swift
│       ├── Font+AppTypography.swift
│       ├── PrimaryButtonStyle.swift
│       └── CardContainer.swift
├── App/
│   ├── TabSelection.swift          (enum, shared by AddTabRouter and MainTabView)
│   ├── AddTabRouter.swift          (pure function)
│   ├── MainTabView.swift           (replaces MainPlaceholderView as the `.main` destination)
│   └── PlaceholderScreen.swift
│   (Modify) RootView.swift          — `.main` case now renders `MainTabView(authState:)`
│   (Delete) MainPlaceholderView.swift — superseded by MainTabView + PlaceholderScreen
└── PainelFinanceiroTests/
    ├── AppPaletteTests.swift
    ├── AppTypographyTests.swift
    └── AddTabRouterTests.swift
```

---

### Task 1: Color palette (Asset Catalog + Swift wrapper)

**Files:**
- Create: `ios/PainelFinanceiro/Resources/Assets.xcassets/Contents.json`
- Create: 12 color sets under `ios/PainelFinanceiro/Resources/Assets.xcassets/<Name>.colorset/Contents.json`
- Create: `ios/PainelFinanceiro/Core/DesignSystem/Color+AppPalette.swift`
- Test: `ios/PainelFinanceiroTests/AppPaletteTests.swift`

**Interfaces:**
- Produces: `Color.appInk`, `.appPaper`, `.appPaperDim`, `.appTextPrimary`, `.appTextDim`, `.appLine`, `.appOK`, `.appOKBackground`, `.appAlert`, `.appAlertBackground`, `.appGold`, `.appGoldBackground` (all `Color`, `SwiftUI`).

**Color values** (light / dark, sRGB hex — dark values for OK/Alert reuse the web app's own existing dark-context accent tones from the Visão Geral hero card; Paper/Line/Text dark values are new warm-neutral tones chosen to match the palette's editorial feel):

| Name | Light hex | Dark hex |
|---|---|---|
| Ink | `#16302B` | `#16302B` (same — reads fine as a fill on both light and dark backgrounds given the cream/white text on top) |
| Paper | `#F7F3EA` | `#1C1B17` |
| PaperDim | `#EFE9DA` | `#242219` |
| TextPrimary | `#3A362C` | `#F0EAD6` |
| TextDim | `#8A8371` | `#A79C87` |
| Line | `#DDD4BE` | `#3A3830` |
| OK | `#4C7A5D` | `#A9D0B4` |
| OKBackground | `#E7EFE4` | `#1E2E25` |
| Alert | `#C4432B` | `#F0A98F` |
| AlertBackground | `#F7E4DF` | `#2E1E1A` |
| Gold | `#B8862E` | `#D9A94A` |
| GoldBackground | `#F3E9D2` | `#2E2515` |

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/AppPaletteTests.swift`:

```swift
import XCTest
import UIKit
@testable import PainelFinanceiro

final class AppPaletteTests: XCTestCase {
    func test_allColorSetsResolveInAppBundle() {
        let names = [
            "Ink", "Paper", "PaperDim", "TextPrimary", "TextDim", "Line",
            "OK", "OKBackground", "Alert", "AlertBackground", "Gold", "GoldBackground",
        ]
        for name in names {
            XCTAssertNotNil(
                UIColor(named: name, in: .main, compatibleWith: nil),
                "Color set '\(name)' not found in the app bundle"
            )
        }
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AppPaletteTests | tail -30`
Expected: FAIL — none of the color sets exist yet (or the test file doesn't compile without `Assets.xcassets` present — either failure is expected at this point).

- [ ] **Step 3: Create the Asset Catalog and all 12 color sets**

`ios/PainelFinanceiro/Resources/Assets.xcassets/Contents.json`:

```json
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

For **each** of the 12 names in the table above, create
`ios/PainelFinanceiro/Resources/Assets.xcassets/<Name>.colorset/Contents.json`
following this exact structure (worked example for `Ink`, light `#16302B` /
dark `#16302B`) — repeat for all 12 rows in the table, substituting that
row's light/dark hex pairs. Each hex byte becomes a `"0xRR"`-style string
per channel:

```json
{
  "colors" : [
    {
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "0x2B",
          "green" : "0x30",
          "red" : "0x16"
        }
      },
      "idiom" : "universal"
    },
    {
      "appearances" : [
        {
          "appearance" : "luminosity",
          "value" : "dark"
        }
      ],
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "0x2B",
          "green" : "0x30",
          "red" : "0x16"
        }
      },
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

Example for `Paper` (light `#F7F3EA` / dark `#1C1B17`), to make the
per-row substitution pattern unambiguous:

```json
{
  "colors" : [
    {
      "color" : {
        "color-space" : "srgb",
        "components" : { "alpha" : "1.000", "blue" : "0xEA", "green" : "0xF3", "red" : "0xF7" }
      },
      "idiom" : "universal"
    },
    {
      "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ],
      "color" : {
        "color-space" : "srgb",
        "components" : { "alpha" : "1.000", "blue" : "0x17", "green" : "0x1B", "red" : "0x1C" }
      },
      "idiom" : "universal"
    }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
```

Do this for the remaining 10 rows (`PaperDim`, `TextPrimary`, `TextDim`,
`Line`, `OK`, `OKBackground`, `Alert`, `AlertBackground`, `Gold`,
`GoldBackground`), converting each row's light/dark hex into the same
`red`/`green`/`blue` byte-pair structure (e.g. `#4C7A5D` → red `0x4C`,
green `0x7A`, blue `0x5D`).

Since `ios/project.yml`'s `PainelFinanceiro` target already declares
`sources: [PainelFinanceiro]`, XcodeGen will pick up the new
`Resources/Assets.xcassets` catalog automatically — no `project.yml`
change needed. Run `xcodegen generate` from `ios/` after creating these
files.

- [ ] **Step 4: Implement `Color+AppPalette.swift`**

`ios/PainelFinanceiro/Core/DesignSystem/Color+AppPalette.swift`:

```swift
import SwiftUI

extension Color {
    static let appInk = Color("Ink")
    static let appPaper = Color("Paper")
    static let appPaperDim = Color("PaperDim")
    static let appTextPrimary = Color("TextPrimary")
    static let appTextDim = Color("TextDim")
    static let appLine = Color("Line")
    static let appOK = Color("OK")
    static let appOKBackground = Color("OKBackground")
    static let appAlert = Color("Alert")
    static let appAlertBackground = Color("AlertBackground")
    static let appGold = Color("Gold")
    static let appGoldBackground = Color("GoldBackground")
}
```

- [ ] **Step 5: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AppPaletteTests | tail -30`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add ios/PainelFinanceiro/Resources/Assets.xcassets ios/PainelFinanceiro/Core/DesignSystem/Color+AppPalette.swift ios/PainelFinanceiroTests/AppPaletteTests.swift
git commit -m "feat(ios): add app color palette with light/dark Asset Catalog sets"
```

---

### Task 2: Typography helpers

**Files:**
- Create: `ios/PainelFinanceiro/Core/DesignSystem/Font+AppTypography.swift`
- Test: `ios/PainelFinanceiroTests/AppTypographyTests.swift`

**Interfaces:**
- Produces: `AppTypography.serifFontName: String`, `AppTypography.serif(size: CGFloat) -> Font`, `AppTypography.mono(size: CGFloat) -> Font`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/AppTypographyTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class AppTypographyTests: XCTestCase {
    func test_serifFontName_isGeorgia() {
        XCTAssertEqual(AppTypography.serifFontName, "Georgia")
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AppTypographyTests | tail -30`
Expected: FAIL — `AppTypography` does not exist.

- [ ] **Step 3: Implement `AppTypography`**

`ios/PainelFinanceiro/Core/DesignSystem/Font+AppTypography.swift`:

```swift
import SwiftUI

enum AppTypography {
    static let serifFontName = "Georgia"

    static func serif(size: CGFloat) -> Font {
        .custom(serifFontName, size: size)
    }

    static func mono(size: CGFloat) -> Font {
        .system(size: size, design: .monospaced).monospacedDigit()
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AppTypographyTests | tail -30`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Core/DesignSystem/Font+AppTypography.swift ios/PainelFinanceiroTests/AppTypographyTests.swift
git commit -m "feat(ios): add app typography helpers (Georgia serif, SF Mono numerals)"
```

---

### Task 3: `PrimaryButtonStyle` + `CardContainer`

**Files:**
- Create: `ios/PainelFinanceiro/Core/DesignSystem/PrimaryButtonStyle.swift`
- Create: `ios/PainelFinanceiro/Core/DesignSystem/CardContainer.swift`

**Interfaces:**
- Consumes: `Color.appInk`/`.appPaper`/`.appLine` (Task 1), `AppTypography.mono(size:)` (Task 2).
- Produces: `ButtonStyle` static member `.primary` (usable as `Button("x") {}.buttonStyle(.primary)`), `View.cardStyle() -> some View`.

No unit test — pure SwiftUI view/style code, verified by the app build succeeding (same policy as Spec 1's `LoginView`/`SignUpView`).

- [ ] **Step 1: Implement `PrimaryButtonStyle`**

`ios/PainelFinanceiro/Core/DesignSystem/PrimaryButtonStyle.swift`:

```swift
import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.mono(size: 16))
            .foregroundStyle(Color.appPaper)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background(Color.appInk)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, isPressed in
                isPressed
            }
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}
```

- [ ] **Step 2: Implement `CardContainer`**

`ios/PainelFinanceiro/Core/DesignSystem/CardContainer.swift`:

```swift
import SwiftUI

struct CardContainer: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color.appPaper)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.appLine, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardContainer())
    }
}
```

- [ ] **Step 3: Verify the app still builds**

Run: `xcodegen generate` from `ios/`, then:
`xcodebuild build -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20`
Expected: `BUILD SUCCEEDED`. Also run the full test suite to confirm nothing regressed:
`xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -30`

- [ ] **Step 4: Commit**

```bash
git add ios/PainelFinanceiro/Core/DesignSystem/PrimaryButtonStyle.swift ios/PainelFinanceiro/Core/DesignSystem/CardContainer.swift
git commit -m "feat(ios): add PrimaryButtonStyle and CardContainer view modifier"
```

---

### Task 4: `PlaceholderScreen`

**Files:**
- Create: `ios/PainelFinanceiro/App/PlaceholderScreen.swift`

**Interfaces:**
- Consumes: `Color.appPaper`/`.appTextPrimary`/`.appTextDim` (Task 1), `AppTypography.serif(size:)` (Task 2).
- Produces: `struct PlaceholderScreen: View { let title: String; let systemImage: String }`.

No unit test — pure SwiftUI view, verified by app build.

- [ ] **Step 1: Implement `PlaceholderScreen`**

`ios/PainelFinanceiro/App/PlaceholderScreen.swift`:

```swift
import SwiftUI

struct PlaceholderScreen: View {
    let title: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 40))
                .foregroundStyle(Color.appTextDim)
            Text(title)
                .font(AppTypography.serif(size: 20))
                .foregroundStyle(Color.appTextPrimary)
            Text("Em breve")
                .font(.subheadline)
                .foregroundStyle(Color.appTextDim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appPaper)
        .navigationTitle(title)
    }
}
```

- [ ] **Step 2: Verify the app still builds**

Run: `xcodegen generate` from `ios/`, then
`xcodebuild build -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20`
Expected: `BUILD SUCCEEDED`.

- [ ] **Step 3: Commit**

```bash
git add ios/PainelFinanceiro/App/PlaceholderScreen.swift
git commit -m "feat(ios): add generic PlaceholderScreen for not-yet-built tabs"
```

---

### Task 5: `TabSelection` + `AddTabRouter`

**Files:**
- Create: `ios/PainelFinanceiro/App/TabSelection.swift`
- Create: `ios/PainelFinanceiro/App/AddTabRouter.swift`
- Test: `ios/PainelFinanceiroTests/AddTabRouterTests.swift`

**Interfaces:**
- Produces: `enum TabSelection: Equatable, CaseIterable { case dashboard, transactions, add, accounts, profile }`, `enum AddTabRouter { static func handle(current: TabSelection, tapped: TabSelection) -> (selection: TabSelection, showAddSheet: Bool) }`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/AddTabRouterTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class AddTabRouterTests: XCTestCase {
    func test_tappingAdd_keepsCurrentSelectionAndShowsSheet() {
        for current in TabSelection.allCases where current != .add {
            let result = AddTabRouter.handle(current: current, tapped: .add)
            XCTAssertEqual(result.selection, current)
            XCTAssertTrue(result.showAddSheet)
        }
    }

    func test_tappingNonAddTab_changesSelectionAndHidesSheet() {
        let result = AddTabRouter.handle(current: .dashboard, tapped: .transactions)
        XCTAssertEqual(result.selection, .transactions)
        XCTAssertFalse(result.showAddSheet)
    }

    func test_tappingSameNonAddTab_keepsSelectionAndHidesSheet() {
        let result = AddTabRouter.handle(current: .profile, tapped: .profile)
        XCTAssertEqual(result.selection, .profile)
        XCTAssertFalse(result.showAddSheet)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AddTabRouterTests | tail -30`
Expected: FAIL — `TabSelection`/`AddTabRouter` do not exist.

- [ ] **Step 3: Implement `TabSelection` and `AddTabRouter`**

`ios/PainelFinanceiro/App/TabSelection.swift`:

```swift
enum TabSelection: Equatable, CaseIterable {
    case dashboard
    case transactions
    case add
    case accounts
    case profile
}
```

`ios/PainelFinanceiro/App/AddTabRouter.swift`:

```swift
enum AddTabRouter {
    // Dado o valor atual da seleção e o valor que o usuário tocou, decide
    // a seleção real (nunca `.add`) e se a sheet de "Adicionar" deve abrir.
    static func handle(current: TabSelection, tapped: TabSelection) -> (selection: TabSelection, showAddSheet: Bool) {
        if tapped == .add {
            return (current, true)
        }
        return (tapped, false)
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AddTabRouterTests | tail -30`
Expected: PASS, all 3 tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/App/TabSelection.swift ios/PainelFinanceiro/App/AddTabRouter.swift ios/PainelFinanceiroTests/AddTabRouterTests.swift
git commit -m "feat(ios): add TabSelection and AddTabRouter for the add-tab sheet intercept"
```

---

### Task 6: `MainTabView` and `RootView` wiring

**Files:**
- Create: `ios/PainelFinanceiro/App/MainTabView.swift`
- Modify: `ios/PainelFinanceiro/App/RootView.swift`
- Delete: `ios/PainelFinanceiro/App/MainPlaceholderView.swift`

**Interfaces:**
- Consumes: `TabSelection`/`AddTabRouter` (Task 5), `PlaceholderScreen` (Task 4), `AuthState` (Spec 1, unchanged — `MainTabView` takes the same `authState: AuthState` parameter `MainPlaceholderView` used to, so it can offer sign-out from the Perfil tab later; for this task it's only threaded through, not yet used for a real sign-out UI).

- [ ] **Step 1: Implement `MainTabView`**

`ios/PainelFinanceiro/App/MainTabView.swift`:

```swift
import SwiftUI

struct MainTabView: View {
    let authState: AuthState
    @State private var selection: TabSelection = .dashboard
    @State private var showAddSheet = false

    var body: some View {
        TabView(selection: Binding(
            get: { selection },
            set: { tapped in
                let result = AddTabRouter.handle(current: selection, tapped: tapped)
                selection = result.selection
                if result.showAddSheet {
                    showAddSheet = true
                }
            }
        )) {
            NavigationStack {
                PlaceholderScreen(title: "Visão Geral", systemImage: "chart.pie")
            }
            .tabItem { Label("Visão Geral", systemImage: "chart.pie") }
            .tag(TabSelection.dashboard)

            NavigationStack {
                PlaceholderScreen(title: "Lançamentos", systemImage: "list.bullet")
            }
            .tabItem { Label("Lançamentos", systemImage: "list.bullet") }
            .tag(TabSelection.transactions)

            NavigationStack {
                PlaceholderScreen(title: "Adicionar", systemImage: "plus.circle")
            }
            .tabItem { Label("Adicionar", systemImage: "plus.circle.fill") }
            .tag(TabSelection.add)

            NavigationStack {
                PlaceholderScreen(title: "Contas", systemImage: "creditcard")
            }
            .tabItem { Label("Contas", systemImage: "creditcard") }
            .tag(TabSelection.accounts)

            NavigationStack {
                PlaceholderScreen(title: "Perfil", systemImage: "person.circle")
            }
            .tabItem { Label("Perfil", systemImage: "person.circle") }
            .tag(TabSelection.profile)
        }
        .tint(Color.appInk)
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                PlaceholderScreen(title: "Adicionar", systemImage: "plus.circle")
            }
        }
    }
}
```

- [ ] **Step 2: Wire `MainTabView` into `RootView` and delete the placeholder**

In `ios/PainelFinanceiro/App/RootView.swift`, find the `.main` case in the
destination `switch` (currently `MainPlaceholderView(authState: authState)`)
and replace it with `MainTabView(authState: authState)`. Delete
`ios/PainelFinanceiro/App/MainPlaceholderView.swift` — it's fully
superseded.

- [ ] **Step 3: Run the full build and test suite**

Run: `xcodegen generate` from `ios/`, then:
```bash
xcodebuild build -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20
xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -40
```
Expected: `BUILD SUCCEEDED`; full suite (Tasks 1-5 of this spec plus all of Spec 1's tests) passes with 0 failures.

- [ ] **Step 4: Manual verification**

With `ios/Config/Secrets.xcconfig` pointed at a real Supabase project (or
still on placeholder values, since this task doesn't touch networking):
run the app in the simulator, sign in (or reach the `.main` destination
however Spec 1's flow gets you there), and confirm: the 5-tab bar shows
with correct icons/labels; tapping "Adicionar" opens a sheet instead of
switching tabs, and the tab bar still shows whichever tab was selected
before; dismissing the sheet returns to that same tab; toggling the
simulator's appearance (Settings → Developer → Dark Appearance, or
Xcode's Environment Overrides) switches all colors correctly with no
unreadable text.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/App/MainTabView.swift ios/PainelFinanceiro/App/RootView.swift
git rm ios/PainelFinanceiro/App/MainPlaceholderView.swift
git commit -m "feat(ios): wire MainTabView into RootView, replacing MainPlaceholderView"
```

---

## Self-Review Notes

- **Spec coverage:** color palette with light/dark ✓ (Task 1), typography ✓ (Task 2), base components (button/card) ✓ (Task 3), placeholder screen ✓ (Task 4), 5-tab navigation with special "+" sheet behavior ✓ (Task 5+6), `RootView` wiring replacing `MainPlaceholderView` ✓ (Task 6). `CAT_COLORS`/feature screens explicitly out of scope, matching the spec.
- **Placeholder scan:** none — every step has concrete code, exact file paths, or a fully worked example plus a complete data table for the 11 repeated color sets (not a vague "similar to above").
- **Type consistency:** `TabSelection` (Task 5) is consumed identically by `AddTabRouterTests` (Task 5) and `MainTabView` (Task 6). `Color.appX` names (Task 1) match usage in Tasks 3/4/6 exactly. `AppTypography.serif/mono` (Task 2) match usage in Tasks 3/4 exactly.
