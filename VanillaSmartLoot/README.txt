VanillaSmartLoot 0.3.2 - WoW Vanilla 1.12.1
Replace the VanillaSmartLoot folder under Interface/AddOns, restart WoW or /reload.
/vsl opens the configuration panel. Existing threshold, mode and whitelist are retained.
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
Any client delete confirmation must be handled manually. No automatic inventory deletion or selling.
Always protect quest/key/recipe/container types, hearthstone, unknown/zero vendor values and whitelist.
Old API cannot recognize every quest starter, useful reagent, custom item, or soulbound item.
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
No automatic inventory deletion. Existing 0.3.1 settings retained.
