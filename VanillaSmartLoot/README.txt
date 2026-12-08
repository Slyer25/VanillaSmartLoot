VanillaSmartLoot 0.5.4 - WoW Vanilla 1.12.1
Replace the VanillaSmartLoot folder under Interface/AddOns, restart WoW or /reload.
/vsl opens the configuration panel. Existing threshold and whitelist are retained; see upgrade notes.
On upgrading to 0.3 automatic loot is turned off. Green protection off, blue/epic on.
In Cloth mode green+ is always selected by design; quality toggles apply to value mode
and inventory cleanup. Cleanup is available even when loot mode is Off.
The client may have native autoloot enabled. For reversed clients, use Shift+right-click
and check Run only on Shift + loot. First test without VSL to verify the modifier.
Normal click will still use the client's autoloot. This addon cannot disable EXE patches.
Party/raid loot is blocked by default. Enable Allow party / raid in the GUI or
/vsl allowgroup on to permit both manual filtered loot and automatic selective loot.
Normal group loot rules and roll dialogs still apply; this does not automate rolls.
Upgrading from 0.3.0 preserves existing settings, including autoloot and Shift.
Other autoloot systems may bypass the filter.
Value = maximum stack vendor price. Density (default) includes the higher full stack
value of normal/heavy bandages; Yield uses equal quantities of input cloth; Raw ignores crafting.
Bandage valuation assumes recipes are learned and ignores crafting time and AH prices.
Scan bags lists below-threshold stacks, lowest potential first; Raw now = immediate vendor price.
Delete requires two clicks on the same row; item and count are rechecked, and occupied cursor blocks deletion.
Any client delete confirmation must be handled manually. No automatic selling.
Normally protect quest/key/container types, hearthstone, unknown/zero vendor values and whitelist. See 0.5.3 explicit discard exceptions below.
Recipes are protected by default; toggle Protect recipes or /vsl recipes on/off.
Other protections (rarity, soulbound, whitelist, unknown values) still apply.
Old API cannot recognize every quest starter or custom item. Known Vanilla spell reagents are protected by default.
Use caution; whitelist valuable or useful items. Vendor data may differ from your server.
Commands: /vsl value|cloth|off, /vsl auto on/off, /vsl shift on/off, /vsl price 50,
/vsl valuation raw|yield|density, /vsl bandages on/off, /vsl clothkeep on/off,
/vsl allowgroup on/off, /vsl green on/off, /vsl blue on/off, /vsl epic on/off, /vsl clothvalues,
/vsl preview, /vsl loot, /vsl keep ID or link, /vsl unkeep ID or link.
Database from LootFilterTurtle by Firnblut (GPL-3.0), provided by user; global renamed.
https://github.com/Firnblut/LootFilterTurtle/blob/main/database.lua
See LICENSE.txt. English item type strings assumed. Tested syntax and mocked APIs, not live client.

0.3.2: Debug loot checkbox, /vsl debug on/off, /vsl lootpreview (read-only),
Loot filtered button. Manual loot prints slot diagnostics even with debug off.
Debug tracks loot events and calls; a call does not confirm actual collection.
Historical 0.3.2 release had no automatic inventory deletion.

0.4.0 - Inventory cleanup
On upgrade, selective loot is switched off and cleanup starts in Manual. Existing
price, valuation, protections and whitelist are retained. The client's normal right
click autoloot remains unchanged. /vsl opens the GUI.
Cycle the cleanup mode button: Manual -> New loot only -> Bags full -> Entire inventory.
Auto dry run is ON after login/reload and every mode change. Uncheck it explicitly to
arm automatic deletion. It applies ONLY to automatic cleanup, not Delete or Delete All.
Automatic cleanup is evaluated 0.8 seconds after LOOT_CLOSED, not at every bag change.
New loot only requires an English self-loot CHAT_MSG_LOOT message, an item ID absent
from all bags at LOOT_OPENED, and the exact quantity received in the inventory. It
conservatively skips all items of an ID already present, including merged/new stacks.
If native autoloot delivers items before LOOT_OPENED or no matching chat message
is emitted, no such item is automatically removed. Keep debug on for testing.
Bags full: when all normal scanned slots (bags 0-4) are occupied, discard at most
one eligible stack per completed loot window, lowest potential value first.
Does not distinguish special bag types or replace an item still on the corpse.
Entire inventory: all below-threshold eligible stacks after a completed loot window;
may remove preexisting consumables/materials/equipment. Use with extreme caution.
Delete All: two clicks, snapshot and total value logged to chat; each candidate
revalidated before deletion. A changed inventory/cursor or unconfirmed deletion
stops the queue. Client confirmation prompts are not bypassed. Stop switches to
Manual and cancels pending operations; cannot undo a deletion already requested.
Automatic/bulk cleanup is blocked in combat and while merchant/trade/bank frames
are open. Session statistics count only observed inventory decreases with an empty
cursor, reset on reload. Keep protects an item ID from the candidate row. Whitelist
button lists protected IDs in chat; use Remove or /vsl unkeep ID to edit.
Commands: /vsl cleanup manual|new|full|all, /vsl dryrun on|off, /vsl stop.
New functionality tested with simulated game APIs and Lua 5.3 (Vanilla-compatible
syntax); actual Microbot event ordering and automatic deletion need in-game testing.

0.4.1 - Combat pause fix
Pending cleanup queues pause without advancing during combat and resume on the
next update outside combat, after any open loot window settles. Existing settings
are preserved on upgrade from 0.4.0; dry run is rearmed and statistics reset.
If a new loot changes the expected count or slot identity, deletion still stops
conservatively. Manual bulk queues are still cancelled by opening a new loot window.
Bags full rechecks free slots before deletion.

0.4.2: Protect soulbound (default on) checks the actual bag-slot tooltip before
listing or deleting below-threshold items. If the tooltip cannot be read,
the item is retained while protection is enabled. Applies to all cleanup modes,
including manual and bulk deletion; does not protect unbound BoE items.
/vsl soulbound on/off toggles the setting. Existing settings are preserved.

0.4.3: Adds configurable recipe protection, default on. Existing settings retained.

0.5.0 - UI, lists, and notifications
Cleanup: mode, dry run, status, threshold, candidate list, Scan bags, Delete All, Stop.
Filters: rarity, cloth, Soulbound and recipe protections and cloth valuation.
Lists: Always keep (whitelist) and Always discard (blacklist); add an ID or
item hyperlink, browse pages, remove an entry. Unknown names can remain uncached.
Blacklist bypasses the economic threshold only; whitelist, enabled quality/type
protections, Soulbound, unknown/zero vendor values and mandatory protections win.
Blacklist entries are still limited by the selected cleanup mode, evidence of
new loot, combat restrictions, and dry run; they also appear in manual candidates.
[D] marks a blacklist candidate. A blacklist entry alone never triggers deletion.
Advanced: experimental selective loot (not working on Microbot in previous tests),
confirmed deletion notifications, separate loot/cleanup debug, minimap and status
visibility. The minimap button opens/closes the GUI. Status displays MANUAL,
DRY RUN, ACTIVE or PAUSED (combat); it does not imply a deletion is underway.
The minimap button is anchored at the upper left and status below the minimap;
these may overlap third-party UI and can be independently hidden.
Commands: /vsl discard ID or link, /vsl undiscard ID or link,
/vsl cleanupdebug on/off, /vsl notify on/off, /vsl minimap on/off,
/vsl indicator on/off. Existing commands retained.
Existing 0.4.3 settings retained, blacklist starts empty, notifications default on.
Old debug setting initially copied to cleanup debug; can change independently.
Dry run rearms on every login/reload and on mode changes. The safety checks
and cleanup engine are retained. The candidate selection now includes blacklist.
Bags Full still requires live client validation. Consumable protections, profiles
and persistent stats are deferred to a later version.

0.5.1: Scrolls cycles Rank IV only (default), All ranks, Off. /vsl scrolls max/all/off.
All 24 standard stat/protection scroll IDs are explicit. Protection wins over blacklist.
Protect lockboxes is off by default. /vsl lockboxes on/off. Covers standard lockboxes, junkboxes and locked fishing chests.
Other protections and thresholds still apply. New options are saved per character; dry run rearms on reload.
Drag the status indicator or main panel to move; position is saved.
Food/bandage/tool filters, profiles and persistent statistics remain planned.

Manual Actual stack value: check the box on Cleanup, or /vsl actual on/off.
Manual candidate list, Delete and Delete All then use unit vendor price times the quantity in each bag slot. Max slot and Raw now are both displayed. No crafting assumption in actual mode. Equality with threshold is retained. All enabled protections and blacklist precedence remain. Automatic cleanup ALWAYS uses max slot value. The manual option resets to off on login/reload. Delete All still requires two clicks and rechecks every stack.
Potion ranks, elixir protection, other consumable filters, profiles and persistent statistics are deferred.

0.5.2: Compact movable status indicator (14px high, fitted width, 9pt font).
MAN = Manual, DRY = dry run, AUTO = armed, PAUSE = combat pause. Hover for
full status, cleanup mode, auto dry run, threshold, filter and cloth valuation.
Existing positions and settings are retained; dry run rearms as before.
No cleanup or item protection logic changed.

0.5.3: Always discard now overrides generic inventory protections (Soulbound,
rarity, recipes, scrolls, lockboxes, quest/key types and unknown vendor prices).
Whitelist, Hearthstone, containers and unreadable item metadata still win.
Explicit discard candidates are sorted first. Unpriced stacks display N/A;
known vendor totals exclude them and report their count separately.
All cleanup modes, confirmations and final safety checks remain unchanged.
Existing blacklist entries are retained; review them before arming auto cleanup.

0.5.4 - Spell reagent protection
Protect spell reagents (Filters) defaults to on, including Shaman Ankhs, Fish Oil,
Shiny Fish Scales, and common Mage, Priest, Druid, Paladin, Rogue and Warlock spell
reagents. Recognizes known Vanilla IDs and the Reagent item type, for all classes.
/vsl reagents on/off toggles protection. All cleanup modes and selective loot use it;
Always discard overrides this filter in value/cleanup mode, while Always keep wins.
Custom server items not recognized by ID or type may still need the whitelist.
Existing settings retained; auto dry run rearms on reload.
