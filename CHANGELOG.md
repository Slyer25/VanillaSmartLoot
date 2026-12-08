# Changelog

Reconstructed from the original versioned ZIP files and development notes. Live test status is distinguished from mocked API tests.

## v0.5.4 — development / validation pending
- Default-on spell reagent protection across classes, using Vanilla item IDs plus the Reagent item type; includes Ankh, Fish Oil and Shiny Fish Scales.
- Add Protect spell reagents in Filters and /vsl reagents on/off; applies to every cleanup mode and selective loot.
- Preserve settings and list priority: explicit Always discard still overrides reagent protection, while whitelist wins. Dry run rearms at login.
- Add regression coverage for reagent IDs, item type fallback, manual and automatic cleanup, overrides and migration.

## v0.5.3 — development / validation pending
- Always discard overrides generic protections and missing vendor prices, including quest beacons (8623) and Relic Coffer Keys (11078).
- Whitelist, Hearthstone, containers and unreadable metadata remain protected. Existing scope, confirmation, dry run and final checks remain.
- Prioritize explicit discard; display N/A for unpriced stacks and count them separately from known vendor totals.
- Preserve settings and warn on upgrade when a blacklist exists; update UI and regression tests.

## v0.5.2 — validated on Microbot (2026-12-06)
- Compact status indicator: 14 UI units high, 9pt font, width fitted to the short status text (MAN, DRY, AUTO, PAUSE).
- Detailed tooltip updates on status, cleanup mode, threshold, dry run and filter changes.
- Preserve saved positions and settings, including 0.5.1 upgrade and 0.5.2 reload; dry run rearms as before.
- All 91 simulated checks passed locally (82 previous + 9 new); GitHub CI succeeded.
- Live-client checklist passed; screenshots confirm compact MAN, DRY and AUTO labels and detailed tooltip. PAUSE, drag/reload, settings preservation and absence of Lua errors confirmed by the user checklist.
- No cleanup or protection logic changes.

## v0.5.1 — validated on Microbot (2026-12-05)
- Add manual actual-stack value filter without changing automatic maximum-stack valuation.
- Scroll protections: rank IV only (default), all ranks, off. Optional lockbox protection, off by default.
- Movable status indicator, saved GUI/indicator positions, improved opacity.
- Regression suite: 82 simulated checks passed; GitHub CI and release packaging succeeded.
- In-game checklist completed: manual actual-stack valuation and deletion, independent automatic valuation, scroll/lockbox protections and persistence, movable GUI/status indicator and saved positions, reset of actual-stack valuation, and normal Bags Full scenarios.
- Remaining limitations: specialist bags are not distinguished; combat/capacity-change edge case not explicitly reconfirmed in this live checklist. Selective loot remains experimental and did not work on Microbot.

## v0.5.0
- Tabbed Cleanup, Filters, Lists, Advanced GUI; minimap icon and status indicator.
- Graphical whitelist/blacklist; protections and whitelist override blacklist.
- Independent deletion notifications and debug switches.
- UI tested in-game; status overlap identified. Not every test was independently confirmed.

## v0.4.3 — validated baseline (except noted limitations)
- Configurable recipe protection, default on. Soulbound and recipe protections tested in Microbot.
- Bags Full still untested; selective loot does not work on Microbot.

## v0.4.2
- Add configurable Soulbound protection based on bag-slot tooltip.

## v0.4.1
- Preserve cleanup queue during combat and resume outside combat; revalidate candidates and bag capacity.

## v0.4.0
- New Loot Only, Entire Inventory, Bags Full, dry run and Stop.
- Confirmed Delete All, Keep button, item tooltip, rarity colors and session statistics.

## v0.3.2
- Add debug loot, manual loot button and loot preview.

## v0.3.1
- Optional party/raid loot handling.

## v0.3.0
- Add graphical configuration, manual inventory deletion, rarity protections and Density valuation.

## v0.2.0
- Bundle vendor database and evaluate cloth conversion to bandages.

## v0.1.0
- Initial selective loot and inventory preview prototype; vendor database stub.

## Planned
- Add optional food/bandage/profession tool protection, elixir protection (default on) and potion rank options.
- Farming profiles and persistent statistics.
- Do not depend on other addons' recipe-known status; that feature was explicitly excluded.
