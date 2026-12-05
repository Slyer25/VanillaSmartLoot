VanillaSmartLoot 0.2.0 - experimental, original WoW 1.12.1
Extract the VanillaSmartLoot folder into Interface/AddOns, replacing v0.1 files.
Disable other autoloot addons and do not hold the native autoloot modifier.
Solo only. Default mode off; auto off. On upgrade, auto is reset to off.
No inventory deletion, vendor selling or automatic bandage crafting.
/vsl cloth : raw cloth, green+, money, quest/key/recipe/container and unknown items.
/vsl value : filter by potential max stack vendor value. Green+, protected types,
             whitelist and unknown items/prices remain protected.
/vsl price 50 : threshold in silver; 50 is the initial default.
/vsl bandages on/off : include normal/heavy bandage conversion (default on).
/vsl clothkeep on/off : always keep raw cloth in value mode (default off).
/vsl clothvalues : show raw and effective values of the six standard cloth types.
/vsl preview : inventory candidates under the value rule; no changes.
/vsl auto on : apply active rule when a loot window opens (solo only).
/vsl auto off : report loot decisions only.
/vsl loot : apply rule to current loot window manually.
/vsl off : turn off filtering.
/vsl keep 1234 : protect item ID (or shift-click link).
/vsl unkeep 1234 : remove custom protection.
Bandage valuation assumes recipes are learned; it ignores crafting time and AH prices.
Uses equal input cloth quantities: one cloth per normal bandage, two per heavy.
If the client supplies a valid max stack size it takes precedence over the database.
The bundled database comes from LootFilterTurtle by Firnblut (GPL-3.0), as provided
by the user. Only the global name was changed. Source:
https://github.com/Firnblut/LootFilterTurtle/blob/main/database.lua
See LICENSE.txt. Server-specific prices and item coverage may differ.
Test in dry run first and check realm addon rules. No live client test was possible.
English item type strings are assumed; standard raw cloth IDs work across locales.
Some quest starters can be ordinary items in old API; manually whitelist if necessary.
Skipped items remain on the corpse; the loot window is not automatically closed.
