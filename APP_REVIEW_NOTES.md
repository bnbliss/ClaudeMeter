# App Review — Resolution Note (Guideline 4.3)

> Paste the section below into **Resolution Center** (reply to the rejection) and a
> condensed version into **App Store Connect → App Review Information → Notes**.

---

## Reply to the reviewer

Thank you for the review. The previous version was rejected under Guideline 4.3 as
too similar to other apps. We agree — the prior version was a simple menu-bar gauge
that showed a single usage percentage, which did not meaningfully stand out. We have
rebuilt the app around a different concept and a substantially larger feature set.

**What the app now does that the previous version (and similar apps) did not:**

- **Usage analytics dashboard.** A dedicated window with a daily spend-value chart
  (7 days / 30 days / all time), plus ranked breakdowns of usage by **project**,
  **model**, and **git branch** — none of which existed before.
- **API-equivalent value.** Instead of a raw percentage, the app calculates what the
  user's local activity would cost at published API list prices, with per-model
  pricing, and presents totals for value, tokens, messages, and sessions.
- **Budgets and forecasting.** Users set a monthly budget; the app tracks
  month-to-date progress and projects end-of-month spend from recent activity.
- **Threshold notifications.** Optional local alerts when usage approaches or passes
  the budget.
- **Home-screen widget.** A WidgetKit widget (small and medium) showing today /
  this week / this month and budget progress.
- **Configurable menu-bar metric** (today, 5-hour session, week, or month).

**Architecture change.** The app is now fully local. It reads usage data the user's
own tools already store on the device; it makes **no network requests** (the network
entitlement has been removed) and handles no credentials or API keys. This is a
different category of app from the previous network-based meter.

We believe these changes give the app a clear, distinct purpose and experience. The
attached screenshots show the dashboard, breakdowns, budget, forecast, and widget.

## Note on naming / trademarks (Guidelines 4.1, 5.2.5)

The app is named **TokenMeter** and uses "Claude Code" only descriptively to indicate
the developer tool it works with. It is an independent app, **not affiliated with or
endorsed by Anthropic**, and this disclaimer appears in the app (setup screen and
Settings → About) and in the App Store description.

---

## Condensed version (for the App Review Notes field)

TokenMeter is a fully local usage-analytics app for developers. It reads local
Claude Code session logs (with the user's permission) and shows a dashboard of
API-equivalent spend value, breakdowns by project/model/branch, monthly budgets,
forecasting, alerts, and a widget. It makes no network requests and handles no
credentials. This is a substantial rework addressing the prior 4.3 rejection.
Not affiliated with Anthropic; "Claude Code" is used descriptively.

---

## How to test (no setup required)

The app does not require any logs or accounts to evaluate. On a machine without
local Claude Code data, it displays clearly labeled **sample data** automatically.

1. Launch the app; click the **TokenMeter** icon in the menu bar.
2. On the welcome screen, click **Explore with sample data** (no file access
   needed). The dropdown immediately shows today / session / week / month values
   with a "Sample data" badge.
3. Click **Usage Analytics** to open the dashboard — daily chart, breakdowns by
   project / model / branch, budget, and forecast, all populated with sample data.
4. Open the gear menu → **Settings…** to set a monthly budget; this enables the
   budget bar, menu-bar coloring, and alerts.
5. To see real data instead, choose **Select ".claude" Folder…** (or "Use My
   Usage") and grant read-only access to the `~/.claude` folder, where the
   supported developer tool stores its local logs.

Sample data is illustrative only and is labeled as such throughout the app.
