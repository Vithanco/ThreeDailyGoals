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
| Window layout (`preview/window-macos.html`) | `RegularMainView.swift` and the views in its columns |
| Compass Check (`preview/compass-check.html`) | `Three Daily Goals/Presentation/Review/` |
| Settings (`preview/settings.html`) | `Three Daily Goals/Presentation/Preferences/` |
| Energy filter (`.tdg-energy-filter`) | `Three Daily Goals/Presentation/EnergyFilterView.swift` |

The app uses SwiftUI Dynamic Type and HIG spacing. The px values in this folder describe the web and the previews; translate them into idiomatic SwiftUI rather than matching them pixel for pixel.

### Open proposals (not shipped)

None at the moment.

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
| State | Icon (SF Symbol) | Icon color |
|-------|---------|-------|
| Priority | `star.fill` | Orange |
| Open | `circle` | Grey |
| Pending Response | `clock` | Grey |
| Closed | `checkmark.circle.fill` | Grey |
| Graveyard (dead) | `archivebox` | Grey |

### Energy-Effort Matrix Quadrants
| Quadrant | Label |
|----------|-------|
| High Energy + Big Task | Deep Work |
| Low Energy + Big Task | Steady Progress |
| High Energy + Small Task | Sprint Tasks |
| Low Energy + Small Task | Easy Wins |

Quadrants have no color. Icon, name and place in the grid tell them apart.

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
**Orange is today, green is done, red is due. Everything else in the app is grey.** A color answers a question at a glance; what an icon, a name or a position already says needs none. Don't add a fourth color.

| Meaning | Where | Swift | Light | Dark |
|---------|-------|-------|-------|------|
| **Today** | Today's Goals, the Compass Check, the streak flame | `Color.priority` | `#E8900A` | `#F5A623` |
| **Done** | the check once today's Compass Check is done, closing a task | `Color.closed` | `#3E8659` | `#5DC389` |
| **Due** | due dates within three days | `Color.dueSoon` | `#C23A32` | `#FF9C95` |

- **Today's Goals** sit on the only tinted area: `listBgPriority` with a `listBorderPriority` border.
- **Start Compass Check** is solid orange until it is done for today. Then it goes away on Mac and iPad (see Window Layout) and is outlined like New Task on iPhone. Text on solid orange is `onPriority` (near-black), never white.
- **Lists** (Open, Pending Response, Closed, Graveyard): grey icon, heading in the normal text color, neutral background, count as plain text. The selected list is filled with `neutralFill` and its name is semibold.
- **The open task** is filled with `neutral200` light / `neutral800` dark, a step quieter than the selected list, so a red due date stays readable on it. The empty squares of its energy grid turn white in light mode, or they would vanish.
- **Selected** tags and energy buttons: `selectedFill` with `onSelected` text, dark on light and light on dark.
- **Errors and deleting** use the system's red.
- **System controls** (links, switches, text buttons) keep the system tint.

Brand orange `#EA580C` (`--color-accent`) is for the logo, the website and marketing, not for the app's interface: it is too close to the due-date red.

- **Foreground**: `#000000` black
- **Background**: `#FFFFFF` white
- **Neutral scale**: #FAFAFA → #424242 (9-step Material-inspired scale)

### Typography
- **Website**: `ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto` — pure system stack, no custom fonts
- **App**: SwiftUI Dynamic Type — `.body`, `.headline`, `.callout`, `.caption`, `.subheadline` — no fixed px sizes
- **H1**: 40px / 45px line-height on web
- No display or serif fonts used anywhere

### Backgrounds & Surfaces
- Clean white backgrounds plus one faint tint behind Today's Goals; no gradients in the app
- Website uses white background only
- Cards use `neutral50` (#FAFAFA) light / `neutral800` (#424242) dark
- **No full-bleed imagery**, no textures, no patterns
- Screenshot galleries use `border-radius: 12px` + subtle box-shadow

### Window Layout (Mac and iPad)
The column layout is calm because size, boxes and edges are used sparingly. See `preview/window-macos.html`.

- **One size for names:** list names, goals and tasks share the body size. Only the open task's title is larger. Weight, not size, marks headings and the selected list.
- **One box:** Today's Goals is the only bordered, tinted area. Lists, tasks and energy buttons are plain rows without card, border or shadow; space and thin `border-subtle` lines separate the rest.
- **Shared edges:** in each column, icons share one left edge and names another.
- **The open task is always highlighted** in its list. The details never show a task that isn't in the list or in Today's Goals.
- **One strong button:** Start Compass Check, until it is done. Then a green check and "Checked" next to the streak replace it, and the menu bar can start it again.
- **New Task** sits above the task list, next to search. The column's title is the list's name.
- **Task details show what's there:** due date, energy and the task's own tags as plain lines. Empty fields collapse into "Link", "Attachment" and "Comment" buttons. The full tag picker appears only while editing tags.
- **Rare actions live in the menu bar** on the Mac: import, export, statistics, undo, redo. iPad keeps them in the toolbar.
- Rows are at least 44pt high on iPad.

### Compass Check
A calm daily ritual, one question at a time. See `preview/compass-check.html`.

- **One question per step** as the title, in the normal text color, with one short line below it. Left-aligned; only the welcome and the finish are centered.
- **The dial** shows progress: one segment per step, and a needle that comes full circle at the finish. Orange while the check runs, green once it is done.
- **One strong button** at the bottom: Start, Next, Finish. It is solid orange, except on the finish screen, where the check is done and Done is outlined.
- **Later** leaves the check. Progress is kept.
- **Visible actions:** a circle closes a task, a star makes it a goal. Swiping and the context menu are shortcuts, never the only way.
- **Closed tasks stay in place**, struck through, until the step ends, so a slip can be undone.
- **Sorting shows one task at a time** above the four energy tiles.
- **Three goal slots** stay visible while choosing. A fourth goal is possible, but no slot invites it.
- **Narrow column**, about 520pt at most. Choosing goals puts tasks and goals side by side where there is room. iPad shows a sheet, Mac its own window.

### Settings
Plain rows in the system's grouped form. See `preview/settings.html`.

- **One topic per screen:** General, Compass Check, Tags and, on the Mac, AI clients. The Mac shows them as tabs; iPhone and iPad as one list that opens into details, with General directly in the list.
- **No headers in orange, no boxes in boxes.** The window or navigation title names the screen. The only orange is the streak flame.
- **A setting says what it does**, in the words of the feature: the Compass Check steps carry the questions the check asks. A second line only where the name isn't enough.
- **Steps** are what the check asks. **Done for you** is what the app does by itself.
- **A setting stays visible** as long as anything uses it. The time belongs to opening the check and to the reminder, so it doesn't hide with either.
- **Deleting a tag asks first** and says how many tasks it comes off. An existing name merges two tags, and the button says so before.
- **Built-in tags** can't be renamed or deleted.
- When the system blocks something a switch needs, a row right below the switch says so in secondary text and links to the system settings. No alert.
- **The next reminder** is shown below its switch, with the reason when today is left out. Silence would look like a fault.

### Cards
On iPhone, in widgets and on the website. Mac and iPad use plain rows instead.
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
- App cards (iPhone): `radius: 3, x:0, y:2`
- App lists (iPhone): `radius: 2, x:0, y:1`
- None on Mac and iPad

### Borders
- Radius: 6px (buttons, selected rows), 8px (streak widget), 10–12px (Today's Goals, cards/lists)
- Nav items on website: `border-radius: 2px`
- Tags: `border-radius: 4px` (see Tags / Labels)

### Tags / Labels
One canonical chip everywhere tags appear (task labels, the macOS label picker, and filter bars). **Always a small rounded rect (radius 4px) — never a pill.** Pills (radius ~20px) are reserved for buttons. Two states only, both grey, so tags don't compete with today's orange.

`TagView.swift`, `.tdg-tag`:

| State | Background | Text | Weight |
|-------|-----------|------|--------|
| **Default** | `Color.neutralFill` | normal text color | medium |
| **Selected** | `Color.selectedFill` | `Color.onSelected` | medium |

Padding 2pt vertical × 8pt horizontal, radius 4, no border, `.caption` font. On macOS the chip scales to 1.02 on hover. In the label picker, selected means the label is already on the task.

A box of tags is only as tall as its tags need, up to 100pt; then it scrolls.

### Energy Filter
Filters a list by Energy-Effort Matrix quadrant. It sits below the list, directly above the tag chips, and replaces the `high-energy`, `low-energy`, `big-task` and `small-task` chips there.

- **Layout:** a 2×2 grid like the matrix: high energy left, low energy right, big tasks on top. Where height is short, one row of four, and the tag chips scroll in a single row.
- **Button:** grey quadrant icon, name, task count. A plain row on Mac and iPad; on iPhone a card with the icon on a `neutralFill` tile, radius 8px. At least 44pt high on touch devices.
- **Selected:** filled with `selectedFill`, `onSelected` text and icon.
- **Combining:** several quadrants widen the filter ("or"). Quadrants and tags narrow each other ("and").
- **Unsorted tasks:** while a quadrant is selected on an active list, a line says how many tasks aren't sorted yet, so they don't disappear silently.

See `preview/components-energy-filter.html`.

### Animations
- No custom animations in the app (SwiftUI system animations). The Compass Check needle turns with a system animation, and not at all with Reduce Motion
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
- App sidebar: 260pt at least, ideally 300pt (Mac and iPad)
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
| `imgMakePriority` | `star` | Make a task a goal |
| `imgRemove` | `xmark` | Take a task off Today's Goals |
| `imgCompassCheck` | `safari` | Compass Check nav |
| `imgStreak` | `flame` | Streak display |
| `imgStreakActive` | `flame.fill` | Active streak |
| `imgSearch` | `magnifyingglass` | Search |
| `imgPlus` | `plus.circle.fill` | Add task |
| `imgAdd` | `plus` | Add something to a task (link, attachment, comment) |
| `imgTrash` | `trash` | Delete |
| `imgPreferences` | `gearshape` | Settings, and their General tab |
| `imgTag` | `tag` | Tags |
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
  components-energy-filter.html ← Energy filter below a list
  components-streak.html     ← Streak & compass check widgets
  compass-check.html         ← Every Compass Check step on iPhone and Mac, clickable
  settings.html              ← Every settings screen on Mac and iPhone, dark mode
  window-macos.html          ← The Mac window: during the day, before the Compass Check, dark
  logo-usage.html            ← Logo usage guidelines

ui_kits/
  ios_app/
    README.md                ← iOS app kit notes
    index.html               ← Main app prototype (iOS)
    components.jsx           ← Shared UI components
```
