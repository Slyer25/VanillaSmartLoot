VanillaSmartLoot 0.1.0 - experimental, original WoW 1.12.1
Extract the VanillaSmartLoot folder into Interface/AddOns.
Disable other autoloot addons and do not hold the native autoloot modifier.
Solo only. Default mode off; auto off. No inventory deletion or vendor selling.
/vsl cloth : cloth, green+, money, quest/key/recipe/container and unknown items.
/vsl value : same protections plus vendor max stack threshold for other items.
/vsl price 50 : threshold in silver; 50 is the initial default.
/vsl preview : inventory candidates under the value rule; no changes.
/vsl auto on : apply active rule when a loot window opens (solo only).
/vsl auto off : report loot decisions only.
/vsl loot : apply rule to current loot window manually.
/vsl off : turn off filtering.
/vsl keep 1234 : protect item ID (or shift-click link).
/vsl unkeep 1234 : remove custom protection.
Unknown prices are never discarded under value rule.
Price database not bundled. Download https://raw.githubusercontent.com/Firnblut/LootFilterTurtle/main/database.lua and place it in this folder as VendorData.lua, replacing the empty stub. Do not install/enable LootFilterTurtle itself at the same time. Restart client. Source is GPL-3.0; database remains separate.
Test in dry run first, and check realm addon rules. No client runtime test was possible. English item type strings are assumed; standard raw cloth IDs work across locales. Some quest starters can be ordinary items in old API; manually whitelist if necessary. The filter leaves skipped items on the corpse and does not close the loot window.
