# Three Daily Goals — Design System

> "The task manager that helps you let go"

This repository owns the design system. It is the source of truth for every visual rule in the app and on the website.

## How to use it

**Visual changes start here.** Change a colour, token, component look, icon meaning or new component in this folder first, then apply it to the Swift code in the same PR (title prefix `[Design]`). A layout fix that already follows these rules doesn't need a change here.

### What's binding

| Path | Status |
|------|--------|
| `README.md` (this file), `colors_and_type.css`, `preview/` | **Rules.** Follow them; the code must match. |
| `designs/` | **Proposals.** Build only when asked. Mark them shipped or rejected once decided. |
| `ui_kits/ios_app/` | **Reference mock** of the whole app. Don't copy its layout or structure into SwiftUI. |
| `assets/`, `images/`, `logo/`, `uploads/` | Raw material (logos, screenshots). |
| `_ds_bundle.js`, `_ds_manifest.json`, `manifest.json`, `CLAUDE-DESIGN-EXPORT.md` | Leftovers from the original Claude Design export. Not used. |

### Where the code mirrors it

| Design system | Swift |
|---------------|-------|
| Colour tokens in `colors_and_type.css` | `tdgCore/Sources/tdgCoreWidget/Helpers/ColorRelated.swift` (checked by `DesignSystemColorSyncTests`) |
| SF Symbol table below | `tdgCore/Sources/tdgCoreWidget/Helpers/IconsRelated.swift` |
| Tag chip (`.tdg-tag`) | `tdgCore/Sources/tdgCoreMain/Presentation/TagView.swift` |

The app uses SwiftUI Dynamic Type and HIG spacing. The px values in this folder describe the web and the previews; translate them into idiomatic SwiftUI rather than matching them pixel for pixel.

### Open proposals (not shipped)

- **Amber priority colour.** Change `--color-state-priority` from `#E8900A` / `#F5A623` (dark) to amber `#E6A012` / `#F5BB2E`, so priority reads further from the brand orange.
- **Tag chip v2.** Add a border and bump the padding and selected weight; see *Tags / Labels → Proposed v2* below and `preview/components-tags-macos.html`.

## Company & Product Overview

**Vithanco** is a one-person software company by Klaus Kneupner. The flagship product is **Three Daily Goals** — a productivity app for iPhone, iPad, and Mac (iOS 18+, macOS 15+) sold as a $19.99 one-time purchase on the App Store.

The core philosophy: instead of emptying an infinite "bucket" of tasks, treat your task list as a **river** — always flowing, with stale items naturally falling away. Tasks untouched for 30 days are automatically moved to the **Graveyard**. About 30% of tasks end there — and users never miss them.

### Key Concepts
- **Three Daily Goals**: Pick 3 priority tasks each day
- **Compass Check**: A daily review ritual of up to 10 steps, each of which can be switched on or off (noon-to-noon planning)
- **Graveyard**: Tasks auto-archived after 30 days of inactivity
- **Energy-Effort Matrix**: Categorize tasks by energy and effort (instead of Eisenhower urgency/importance)
- **Streak**: Gamified daily check-in counter
- **CloudKit Sync**: Seamless iPhone/iPad/Mac sync

### Task States
| State | Color | Icon (SF Symbol) |
|-------|-------|---------|
| Priority | Orange | `star.fill` |
| Open | Blue | `circle` |
| Pending Response | Yellow | `clock` |
| Closed | Green | `checkmark.circle.fill` |
| Graveyard (dead) | Brown | `archivebox` |

### Energy-Effort Matrix Quadrants
| Quadrant | Label | Color |
|----------|-------|-------|
| High Energy + Big Task | Deep Work | Soft lavender `#B4A5D5` |
| Low Energy + Big Task | Steady Progress | Soft teal `#7BB8BA` |
| High Energy + Small Task | Sprint Tasks | Soft coral `#F4A89A` |
| Low Energy + Small Task | Easy Wins | Soft mint `#A8D5BA` |

---

## Sources

- **App codebase**: https://github.com/Vithanco/ThreeDailyGoals (MIT licensed, Swift/SwiftUI/SwiftData)
- **Website**: https://github.com/Vithanco/www.threedailygoals.com
- **App Store**: https://apps.apple.com/us/app/three-daily-goals/id6474504409

---

## CONTENT FUNDAMENTALS

### Voice & Tone
- **First-person "I"** in founder/blog copy; **second-person "you"** in marketing + UI
- **Warm, honest, slightly philosophical** — not hustle-culture productivity speak
- **Conversational** — Klaus writes like he's talking to a friend who also struggles with task overload
- No em-dashes overdone; short punchy sentences mixed with longer reflective ones
- Occasional rhetorical questions: "How do others cope with runaway task lists?"

### Casing
- **Title case** for feature names: Compass Check, Three Daily Goals, Graveyard, Energy-Effort Matrix
- **Sentence case** for UI labels and nav items
- Nav items on website are **UPPERCASE** (CSS `text-transform: uppercase`)

### Emoji
- **No emoji** in UI, marketing copy, or branding — completely clean
- No decorative unicode either

### Key Phrases / Copy Patterns
- "Don't drown in your own to-dos" (hero headline)
- "The task manager that helps you let go"
- "The process-driven Task Manager"
- "A calmer way to get things done — without the guilt."
- "Rivers, not buckets" (philosophical metaphor from Oliver Burkeman)
- "30% of my tasks quietly move to the graveyard — and I've never missed one."
- Blockquotes used for social proof: short 1-sentence user quotes, attribution as **Name, role**

### Vibe
Calm, grounded, anti-anxiety. Productivity without pressure. Philosophical but practical. The writing acknowledges failure/frustration before offering a solution. Not slick SaaS copy — genuine indie-founder voice.

---

## VISUAL FOUNDATIONS

### Colors
- **Accent / Brand**: `#EA580C` — deep orange (Tailwind orange-600)
- **Foreground**: `#000000` black
- **Background**: `#FFFFFF` white
- **Neutral scale**: #FAFAFA → #424242 (9-step Material-inspired scale)

### Task State Colors (semantic)
Muted versions of the system colours, adaptive for light / dark:

| State | Swift | Light | Dark |
|-------|-------|-------|------|
| Priority | `Color.priority` | `#E8900A` | `#F5A623` |
| Open | `Color.open` | `#3B82C4` | `#5B9FE0` |
| Pending | `Color.pendingResponse` | `#B59A00` | `#D4B800` |
| Closed | `Color.closed` | `#4A9E6A` | `#5DC389` |
| Dead/Graveyard | `Color.dead` | `#8C7058` | `#A8896C` |
| Due Soon | `Color.dueSoon` | `#D94F47` | `#F06B63` |

### List Background Tints (light mode only)
Each state's list container gets a faint tint: `listBgPriority #FFF8EE`, `listBgOpen #EEF4FF`, `listBgPending #FFFBEE`, `listBgClosed #EEFFF3`, `listBgDead #F5F0EA`.

### Energy-Effort Matrix Colors (muted pastels)
- Deep Work: `#B4A5D5` (soft lavender)
- Steady Progress: `#7BB8BA` (soft teal)
- Sprint Tasks: `#F4A89A` (soft coral/peach)
- Easy Wins: `#A8D5BA` (soft mint)

### Typography
- **Website**: `ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto` — pure system stack, no custom fonts
- **App**: SwiftUI Dynamic Type — `.body`, `.headline`, `.callout`, `.caption`, `.subheadline` — no fixed px sizes
- **H1**: 40px / 45px line-height on web
- No display or serif fonts used anywhere

### Backgrounds & Surfaces
- Clean white backgrounds plus the faint state tints on list containers; no gradients in the app
- Website uses white background only
- Cards use `neutral50` (#FAFAFA) light / `neutral800` (#424242) dark
- **No full-bleed imagery**, no textures, no patterns
- Screenshot galleries use `border-radius: 12px` + subtle box-shadow

### Cards
- `border-radius: 10–12px` (app: `clipShape(.rect(cornerRadius: 10))`)
- Light border: `neutral200` light mode / `neutral700` dark mode  
- Subtle shadow: `rgba(0,0,0,0.15) 0px 3px` (app) / `rgba(149,157,165,0.2) 0px 8px 24px` (web)
- `.padding(.horizontal, 8).padding(.vertical, 8)` inside cards

### Blockquotes (website)
- Background `#f7f7f7`, 10px orange left-border, 1px orange-tinted right/top/bottom border
- Italic text, centered, `#333` color

### Shadows
- Web sidebar widgets: `rgba(100,100,111,0.2) 0px 7px 29px 0px`
- Web header: `rgba(149,157,165,0.2) 0px 8px 24px`
- App cards: `radius: 3, x:0, y:2`
- App lists: `radius: 2, x:0, y:1`

### Borders
- Radius: 6px (buttons), 8px (streak widget), 10–12px (cards/lists)
- Nav items on website: `border-radius: 2px`
- Tags: `border-radius: 4px` (see Tags / Labels)

### Tags / Labels
One canonical chip everywhere tags appear (task labels, the macOS label picker, and filter bars). **Always a small rounded rect (radius 4px) — never a pill.** Pills (radius ~20px) are reserved for buttons. Two states only, both in the brand-orange family — **never blue** (blue is the Open task-state color; reusing it for tags is a semantic collision).

**Shipped** (`TagView.swift`, `.tdg-tag`):

| State | Background | Border | Text | Weight |
|-------|-----------|--------|------|--------|
| **Default** | `Color.accent.opacity(0.1)` | none | `#B84509` light / accent at 90% dark | medium |
| **Selected** | `Color.accent` (solid) | none | white | medium |

Padding 2pt vertical × 8pt horizontal, radius 4, `.caption` font. On macOS the chip scales to 1.02 on hover.

**Proposed v2** (not shipped):

| State | Use | Background | Border | Text | Weight |
|-------|-----|-----------|--------|------|--------|
| **Default** | resting label / available in picker / inactive filter | `rgba(234,88,12,0.09)` | `1px rgba(234,88,12,0.28)` | `#B4500F` | 500 / medium |
| **Selected** | applied to this task / active filter | `#EA580C` (brand, solid) | `1px #EA580C` | `#FFFFFF` | 600 / semibold |

- Box is identical in both states: `padding: 4px 11px`, `border-radius: 4px`, `font-size: 12px`. Only fill, text color, and weight change.
- Color carries meaning: in the macOS label picker, **solid = already on the task**, tint = available — so you can see a task's labels at a glance instead of a wall of identical grey chips (the current shipping default to fix).
- SwiftUI: `Color.accent` (`#EA580C`); default fill `.opacity(0.09)`, border `.opacity(0.28)`; selected fill solid. See `preview/components-tags-macos.html` for a drop-in `TagChip` view.


### Animations
- No custom animations in the app (SwiftUI system animations)
- Website screenshot slider: `transition: transform 0.3s ease, box-shadow 0.3s ease`
- Hover: `translateY(-4px)` on screenshot cards; `scale(105%)` on social icons; `scale(102%)` on tags

### Hover / Press States
- Buttons: opacity shift or slightly darker background (e.g. `rgba(234,88,12,0.95)` on newsletter CTA hover)
- Slider arrows: `scale(1.1)` on hover, `scale(0.95)` on active
- Nav items: orange gradient background + white text when `.selected`

### Iconography
- Exclusively **SF Symbols** in the app (all declared as string constants with `img` prefix in `IconsRelated.swift`)
- Social media: custom SVGs (LinkedIn, Bluesky, RSS)
- No icon fonts in the app; Font Awesome used only on the website (for star ratings)

### Layout Rules
- Website max content width: 700px article + 300px sidebar
- App sidebar: `minWidth: 350, idealWidth: 500, maxWidth: 1000` (macOS)
- Spacing: 8px base grid; common paddings: 8, 12, 16px
- Header: fixed, 100px tall on desktop, responsive on mobile

### Color Vibe of Imagery
- App screenshots: clean iOS/macOS default system UI — white/light mode + system colors
- No grain, filters, or color grading
- Warm-neutral system feel

### Marketing Screenshot Background Palette
- Warm cream: `#FFF9F1` (base background)
- Brand orange: `#EA580C` (geometric fill, lower-left)
- Near black: `#111111` (geometric accent, lower-right)
- Arranged as geometric shapes behind device frames

---

## ICONOGRAPHY

The app exclusively uses **Apple SF Symbols** — no external icon libraries, no SVG icons, no PNG icons. All SF Symbol names are declared as string constants (with the `img` prefix) in `tdgCore/Sources/tdgCoreWidget/Helpers/IconsRelated.swift`.

### Key SF Symbol Assignments

| Constant | SF Symbol | Usage |
|----------|-----------|-------|
| `imgOpen` | `circle` | Open task state |
| `imgClosed` | `checkmark.circle.fill` | Closed task |
| `imgGraveyard` | `archivebox` | Graveyard/dead state |
| `imgPendingResponse` | `clock` | Waiting state |
| `imgPriority` | `star.fill` | Priority/today |
| `imgCompassCheck` | `safari` | Compass Check nav |
| `imgStreak` | `flame` | Streak display |
| `imgStreakActive` | `flame.fill` | Active streak |
| `imgSearch` | `magnifyingglass` | Search |
| `imgPlus` | `plus.circle.fill` | Add task |
| `imgTrash` | `trash` | Delete |
| `imgPreferences` | `gearshape` | Settings |
| `imgAIClients` | `app.connected.to.app.below.fill` | Connecting AI clients |
| `imgCopy` | `doc.on.doc` | Copy to the clipboard |
| `imgStats` | `chart.bar.fill` | Stats |
| `imgEemDeepWork` | `brain.head.profile` | Deep Work quadrant |
| `imgEemSteadyProgress` | `tortoise.fill` | Steady Progress quadrant |
| `imgEemSprintTasks` | `bolt.fill` | Sprint Tasks quadrant |
| `imgEemEasyWins` | `checkmark.circle.fill` | Easy Wins quadrant |

### Web / Social Icons
Located in `assets/icons/`: `linkedin.svg`, `bluesky.svg`, `rss.svg` — used only in website footer.

### Logo Assets
Located in `assets/`:
- `logo.svg` — primary SVG logo
- `logo.png` / `logo1024.png` — PNG variants
- `Wordmark.png` — text wordmark
- `logo-white.png` — white variant (dark bg)
- `logo-black.png` — black variant

---

## File Index

```
README.md                    ← This file
SKILL.md                     ← Agent skill (symlinked from .agents/skills/three-daily-goals-design)
colors_and_type.css          ← CSS design tokens (colors, type, spacing)

designs/
  Add & Done Proposals.html  ← Proposal, shipped (33194e1)
  hover-preview.html/.jsx    ← Proposal, shipped (4604b11)

assets/
  logo.svg                   ← Primary logo SVG
  logo.png                   ← Logo PNG
  logo1024.png               ← 1024px logo
  Wordmark.png               ← Text wordmark
  logo-white.png             ← White logo variant
  logo-black.png             ← Black logo variant
  icons/
    linkedin.svg             ← LinkedIn social icon
    bluesky.svg              ← Bluesky social icon
    rss.svg                  ← RSS icon
  screenshots/
    ios-1.png … ios-3.png    ← iPhone app screenshots
    macos-1.png … macos-2.png ← macOS app screenshots

preview/
  colors-brand.html          ← Brand + accent color swatches
  colors-state.html          ← Task state colors
  colors-eem.html            ← Energy-Effort Matrix colors
  colors-neutral.html        ← Neutral scale
  type-scale.html            ← Typography scale
  type-specimens.html        ← Type specimens
  spacing-tokens.html        ← Spacing + radius + shadow tokens
  components-tasks.html      ← Task row components
  components-states.html     ← State badges + indicators
  components-buttons.html    ← Button variants
  components-tags-macos.html ← Proposed tag chip v2 on macOS (label picker, filter bar) + SwiftUI TagChip
  components-streak.html     ← Streak & compass check widgets
  logo-usage.html            ← Logo usage guidelines

ui_kits/
  ios_app/
    README.md                ← iOS app kit notes
    index.html               ← Main app prototype (iOS)
    components.jsx           ← Shared UI components
```
