# VanillaSmartLoot

Smart inventory management for the original World of Warcraft Vanilla 1.12.1 client (Interface 11200). Developed and tested with the Microbot server's native autoloot.

**Development version:** v0.5.4 (live validation pending). **Current validated version:** v0.5.2 (Microbot, 2026-12-06). **Previous validated version:** v0.5.1 (Microbot, 2026-12-05). **Previously validated baseline:** v0.4.3. See [CHANGELOG](CHANGELOG.md) for historical snapshots and test status.

## Installation

Download the addon ZIP from [Releases](https://github.com/Slyer25/VanillaSmartLoot/releases), extract it and copy the `VanillaSmartLoot` folder into `World of Warcraft/Interface/AddOns/`. Alternatively, download the source and copy only the `VanillaSmartLoot` directory. Restart the client or run `/reload`, then use `/vsl` or the minimap button.

## Features

- Vendor value filter using maximum stack size and optional cloth-to-bandage valuation (Density, Yield or Raw).
- Manual cleanup, New loot only, Entire inventory and Bags Full.
- Optional manual actual-stack valuation for end-of-session cleanup.
- Dry run for automatic cleanup, confirmed manual deletion, combat pause/resume and session statistics.
- Configurable rarity, Soulbound, recipe, scroll, lockbox and spell reagent protections; whitelist and blacklist.
- Spell reagents are protected by default across classes, using known Vanilla item IDs plus the Reagent item type. Toggle **Protect spell reagents** in Filters or `/vsl reagents on/off`. Custom server items may require the whitelist.
- Tabbed GUI, minimap button, compact movable status indicator with detailed hover tooltip and separate diagnostics.

## Safety and compatibility

**Deletion is irreversible.** Start in Manual or Dry Run and review candidates. Auto dry run resets at login/reload and on mode changes; it does not prevent confirmed manual Delete or Delete All. Whitelist, Hearthstone, containers and unreadable item metadata override blacklist. Explicit Always discard entries override generic protections (including spell reagents, Soulbound, quests, keys, rarity and missing vendor prices); they are prioritized among candidates. Non-blacklisted unpriced items remain protected. Unpriced explicit discards show N/A and are counted separately from known vendor totals. Review your existing blacklist before arming auto cleanup after upgrading. The vendor database may differ from your server. Actual stack value is manual-only; automatic cleanup always uses potential maximum stack value.

New Loot Only conservatively skips preexisting item IDs. English self-loot messages are required for new-loot identification. Bags Full has passed normal-bag in-game checks (free slots, freeing one slot when full, whitelist and protections). Specialist bags are not distinguished; the combat/capacity-change edge case has not been explicitly reconfirmed in the latest live checklist. Selective loot is experimental and did not work on Microbot; use native autoloot with cleanup. No modification of the executable or automation of loot rolls is provided.

See the [in-game documentation and commands](VanillaSmartLoot/README.txt).

## Development

The Git history reconstructs the original ZIP snapshots in version order; import commit dates are not original development dates. Source files live in `VanillaSmartLoot/`. The regression suite uses simulated game APIs and Lua 5.4; it does not replace tests on a real Lua 5.0 Vanilla client.

```sh
cd VanillaSmartLoot
lua5.4 ../tests/regression.lua
```

GitHub Actions validates each commit on main. A new version with a matching TOC, Lua version and changelog entry is automatically tagged and published as a pre-release after the tests pass. No local Git commands are required. Existing releases are never overwritten; bump the version for addon changes. The ZIP contains the addon folder at its root. Promote a pre-release to stable after live-client validation. For historical tags with missing releases only, use **Package historical releases** on main. See [RELEASING.md](RELEASING.md) for the full release policy.

## License and credits

GPL-3.0. See [LICENSE](LICENSE). `VendorData.lua` incorporates the database from [LootFilterTurtle](https://github.com/Firnblut/LootFilterTurtle/blob/main/database.lua) by Firnblut, distributed under GPL-3.0. The supplied database was modified for VanillaSmartLoot v0.2 by renaming its global table. Attribution and license are retained in the addon. Original upstream data provenance beyond the supplied source has not been independently audited. World of Warcraft is a trademark of Blizzard Entertainment; this is an unofficial addon.
