# Tokenly - App Store Metadata

## App Name
Tokenly

## Subtitle (30 characters max)
Anthropic API cost & cache

## Category
Developer Tools (primary), Utilities (secondary)

## Keywords (100 characters max, comma-separated)
anthropic, api, cost, usage, cache, monitor, tokens, menu bar, developer, throttle

## Description

Tokenly is the only Mac menu bar monitor for the Anthropic API that doesn't just show you what you spent — it shows you how to spend less.

**Cache Advisor (unique to Tokenly):**
Tokenly analyzes your usage report and surfaces the prompt-cache opportunities other monitors miss. See your cache hit ratio per API key, find which automations are spending the most on uncached input, and get a clear estimate of what you could save by adding cache_control to the right prompts.

**Cost Dashboard:**
- Spend grouped by your named API keys (your real automations, not just workspace IDs)
- Spend by model with the authoritative billed amounts from Anthropic's Cost API
- Selectable ranges: last 7 days, last 30 days, month to date
- Friendly labels you can rename inline

**Live Rate-Limit Gauge:**
- Session (5h) and weekly (7d) utilization in the menu bar
- Countdown to reset on both windows
- Throttle warning when you're being rate limited
- One-time setup: extract your Claude Code OAuth token via a Terminal command (Tokenly copies it to your clipboard), paste it in. Stored in your app's Keychain from then on.

**Privacy First:**
Your credentials are stored in the macOS Keychain and never leave your device. Tokenly only communicates with Anthropic's official API endpoints. No analytics, no telemetry, no third parties.

**Designed for:**
- Developers running automations against the Anthropic API
- Teams trying to bring cost down without throttling output
- Anyone who has ever wondered "where is all this Sonnet spend coming from?"

## What's New in Version 1.0.0
- Initial release
- Menu bar rate-limit gauge (5h + 7d)
- Cost dashboard grouped by API key and model
- Cache Advisor — the first per-key prompt-cache efficiency analyzer for the Anthropic API
- Secure Keychain storage

## Support URL
https://github.com/bnbliss/tokenly/issues

## Marketing URL (optional)
https://github.com/bnbliss/tokenly

## Privacy Policy URL
https://github.com/bnbliss/tokenly/blob/main/PRIVACY.md

## Age Rating
4+ (No objectionable content)

## Price
Free

---

## Screenshot Captions

1. **Menu Bar View**: "See your Anthropic rate-limit headroom at a glance"
2. **Cost Dashboard**: "Spend broken down by your named API keys, not just workspace IDs"
3. **Cache Advisor**: "Find the prompts you should be caching — and how much it would save"
4. **Rate Limited**: "Get warned the moment a session hits the wall"
