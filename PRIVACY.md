# Privacy Policy for TokenMeter

**Last Updated: May 20, 2026**

## Overview

TokenMeter is a macOS app that turns your local Claude Code logs into usage analytics. It is built to be completely private: it runs entirely on your Mac and makes no network connections.

## Data Collection

TokenMeter does **not** collect, store, or transmit any personal data to us or any third party. There are no analytics, advertising, or tracking services, and there is no account to create.

## What Stays on Your Device

- **Usage logs**: TokenMeter reads the session log files Claude Code writes inside your `~/.claude` folder. You explicitly grant read-only access to this folder using the standard macOS folder picker. TokenMeter never modifies these files.
- **Computed analytics**: Token counts and API-equivalent value are calculated on your Mac and shown in the app. A small cache of these computed results is stored in the app's own sandbox container to speed up loading.
- **Preferences**: Your budget, alert, and display settings are stored locally in standard macOS preferences.
- **Widget data**: A small summary (today/week/month value and your budget) is shared with the bundled widget through a private App Group container on your device.

## Network Access

TokenMeter makes **no network requests**. It does not contact Anthropic, the developer, or anyone else. The app's sandbox does not include the network entitlement.

## Notifications

If you enable budget alerts, TokenMeter posts local notifications on your Mac. These are generated and delivered entirely on-device.

## Data Sharing

We do not share any data with third parties because we do not collect any data.

## Children's Privacy

TokenMeter does not collect personal information from anyone, including children under 13.

## Affiliation

TokenMeter is an independent app and is **not affiliated with, or endorsed by, Anthropic**. "Claude" and "Claude Code" are trademarks of Anthropic.

## Changes to This Policy

If we make changes to this privacy policy, we will update the "Last Updated" date above.

## Contact

Questions? Please open an issue at:
https://github.com/bnbliss/ClaudeMeter/issues

## Your Rights

Since we don't collect any personal data, there is no data for us to access, modify, or delete. You can revoke TokenMeter's folder access at any time in System Settings › Privacy & Security, or by deleting the app.
