# TokenMeter — App Store Screenshot Shot-List

Goal: make it instantly clear this is a **usage-analytics app**, not a generic meter.
Lead with the dashboard and breakdowns (the things competitors don't have).

## Before you capture (set up once)

1. Launch the app → menu bar icon → **Explore with sample data**.
   (Use sample data, not your real logs — it's consistent, looks full, and avoids
   exposing your real project names/paths in public screenshots.)
2. Gear menu → **Settings…** → set **Monthly budget = 300**. This turns on the
   budget card, budget bar, and menu-bar color.
3. Pick **one appearance** and keep it across all shots (Dark mode recommended for
   a dev-tool look). System Settings › Appearance.
4. Capture on a **Retina display** so images are @2x.
5. Tidy your **menu bar and desktop** (hide unrelated icons / personal files) for
   any shot that includes context.

## The shots (in listing order)

| # | Screen / state | What must be in frame | Caption |
|---|----------------|-----------------------|---------|
| 1 | **Dashboard — overview** (range = **30 Days**, scrolled to top) | Title, the 4 stat cards (API Value, Tokens, Messages, Sessions), Budget card, daily spend chart | "See the API-equivalent value of your Claude Code usage" |
| 2 | **Dashboard — breakdowns** (scroll to Breakdown; **Project** tab) | The ranked bars + the Project/Model/Branch segmented toggle | "Know which projects, models, and branches spend the most" |
| 3 | **Dashboard — budget + forecast** (scroll to those two cards) | Budget card (e.g. 47% of budget) + Forecast card (today / daily avg / projected per month) | "Set a budget and forecast your monthly spend" |
| 4 | **Menu bar dropdown** | The popover: Today/Session/Week/Month values, budget bar, Refresh + Usage Analytics buttons, "Usage for Claude Code" subtitle | "A live, glanceable readout — fully local, no login" |
| 5 | **Widget** (medium) | Today / Week / Month + budget progress; the "Sample" tag is fine | "Today, this week, and this month at a glance" |
| 6 | **Settings / privacy** (Settings window) | Budget, menu-bar metric, alerts, and the "Not affiliated with Anthropic" / local-only About text | "Private by design — fully local, nothing leaves your Mac" |

5 shots is enough; 6 is better. Don't include the old "paste your token" screen.

## How to capture each type (macOS)

- **A window** (Dashboard, Settings): `⌘⇧4` then **Space**, click the window →
  clean shot with shadow, saved to Desktop.
- **The dropdown popover**: open it, then `⌘⇧4` + **Space**, hover the popover and
  click — it captures as its own window. (If it dismisses, use `⌘⇧5` → "Capture
  Selected Portion" and drag a tight box.)
- **The widget**: add it to the desktop (Sonoma: right-click desktop → Edit
  Widgets) or open Notification Center, then `⌘⇧4` and drag a box around it.

## Finishing (automated)

Mac screenshots must be **exactly** 16:10 (e.g. `2560×1600`). Don't hand-size them —
use the included script, which frames each raw capture on a consistent gradient,
adds the caption (native SF font), and exports at 2560×1600:

1. Save your raw captures as `1.png` … `6.png` (shot-list order) in
   `~/Desktop/tokenmeter-shots/`.
2. From the project folder, run:

   ```
   swift make_screenshots.swift
   ```

3. Finished images appear in `~/Desktop/tokenmeter-shots/out/` — upload those to
   App Store Connect.

Captions are baked into the script (and mirror `AppStoreMetadata.md`); edit the
`captions` array there to tweak wording. The script never upscales, so for crisp
results make the **Dashboard window wider** before capturing shots 1–3.
