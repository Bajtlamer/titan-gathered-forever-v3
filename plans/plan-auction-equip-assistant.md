# Plan for Titan Gathered Forever Equip Assistant

> **Superseded in part (2026-12-02, 0.6.83).** After the live tests the owner chose a small panel docked beside the Auction House: one stat, one slot, Find upgrades, and a list of item, gain and price. The All gear mode, the All slots choice, the armor type choice, Search more and the full price scan consumer below were removed; the level comes from the character and the armor type from the worn item. Search live learns which bonus each browse row stands for (WoW Forever gives random items their stats through a bonus ID in the listing link) and saves it in equipLinks. On 2026-12-03 (0.6.89) the chosen stat gave way to one damage score from the Titan Approx DPS rules (weapon DPS plus attack power / 14 by class, spell damage for casters), weapon slots compare the worn weapon type only, and only worn slots are offered. The rest of this plan is kept as the original design record.

## Goal

Help players find auction listings that upgrade their equipped gear in WoW Forever 1.60.1 (interface 16001). Equip Assistant is an optional addon in the Titan Gathered Forever family. The player searches from the Auction House and reviews the listing in the game's Buy tab.

## Release 1: upgrade one stat

- Add a **Gear Upgrades** button to the Auction House Buy tab. Open a companion panel using the existing TGF auction panel spacing, dropdowns, item tooltips, scrollable rows and native coin formatting. Match the panel behavior when the Auction House is resized or closed.
- Ask for one stat. Start with Agility, Stamina, Strength, Intellect, Spirit and Armor where the live client confirms readable values. Search every equipped slot, with an optional slot filter for searches such as Head only.
- Show a listing when the character can equip it now and replacing the applicable equipped item strictly increases the selected stat. A Head item with 12 Agility replacing one with 8 shows a gain of 4. Show the incoming item and the equipped item so the player can inspect trade-offs.
- Show the slot, both items, current and replacement stat values, net gain, required character level, item level and buyout. Default to largest gain with lowest buyout as the tiebreaker. Also support sorting by buyout.
- Show the scan age and a count of candidates still waiting for item data. Distinguish a missing or stale scan, a scan in progress, incomplete item data and a completed search with zero matches.
- Clicking a row opens the native Buy search for that item. Verify that navigation can identify the exact random variant. If the native search only opens the base item's listings, keep the target variant visible so the player can match the tooltip and price. Buying and equipping remain player actions.

## Release 2: find upgrades for all gear

- Add **Find upgrades for all gear** alongside the single-stat search. Group results by slot or replacement and show a compact list of the verified gains.
- Include a candidate when it improves at least one tracked stat and preserves every other tracked stat across the entire replacement. For example, 4 more Agility with equal Stamina and Armor qualifies. A loss of 3 Stamina disqualifies that listing from this mode, while the Agility search can still show it.
- Label this comparison as a direct-stat upgrade. Proc effects, set bonuses, role weights and loadout optimization are outside the comparison. Require known values for every tracked stat used in this mode. Evaluate each listing against current equipment so the results stay independent of the other suggested purchases.

## Eligibility and replacement rules

- Use the live character's required level, class, armor and weapon proficiencies, and applicable item restrictions. Use item level as context. The required character level determines whether the player can use the item now.
- Compare against occupied, compatible slots. For rings and trinkets, evaluate each legal replacement and show the one with the biggest gain for the selected stat, or list the eligible replacement in the all-gear view. Check unique-equipped restrictions against the item that would stay equipped.
- Handle main-hand, off-hand, two-handed and ranged slots according to the Forever client. A two-handed weapon replacing a main-hand weapon and an off-hand item must beat the combined selected stat of the displaced gear. Evaluate other multi-slot changes the same way. Leave a pairing out of the verified results when the client cannot establish that it is legal.
- Resolve readable item data asynchronously. Treat a confirmed absent stat as zero and unavailable, restricted or still-loading data as unknown. Exclude unknown comparisons from confirmed results and explain incomplete coverage.
- Refresh comparisons on equipment, level or proficiency changes relevant to eligibility. Retain the market scan timestamp when only the player state or filter changes.

## Module and scan integration

- Candidate folder and manifest: `TitanGatheredForever_EquipAssistant`. Use the shared core dependency and the existing module grouping and generated manifest conventions. The panel requires the Auction house module at runtime. Guard the integration so either optional module can be disabled without breaking the core or the existing auction tools.
- Keep the existing Auction house price snapshot and its per-item ID aggregation for sell tools and crafting. Add an opt-in consumer for Equip Assistant to the existing replicated scan. Read only equipment candidates where classification is available, retain the exact public auction item links and buyouts, and publish the completed gear snapshot atomically. Preserve the scanner's throttle, frame budget and failure behavior.
- Cache candidate metadata by a variant key that preserves all stat-bearing item-link fields. Multiple listings may share a verified variant summary and its lowest known buyout. An item ID alone cannot distinguish random suffixes or other stat-bearing variants.
- Keep the gear snapshot and item metadata in memory for the session. Reuse them for stat, equipment and sort changes. Persist only small preferences such as the last selected stat. Reuse the Auction house scan button and its readiness and cooldown rules when a new snapshot is needed.
- Treat a snapshot as observed market data. Before a purchase, the native Buy results provide the current listing and price. An expired or sold listing should return the player to the Buy results without an error.
- Keep comparison and eligibility logic testable with replaceable client APIs. Follow the optional module package path for an individually installable ZIP and the full collection when the release is approved. The standalone Discovery module's packaging and version line remain independent.

## Implementation and verification order

1. Confirm the Buy-tab attachment point, `GetReplicateItemLink`, `C_Item.GetItemStats`, equip slot and eligibility evidence, and native Buy search routing in the Forever client. Start with a fixed-stat helmet and two listings of a shared item ID with distinct random suffixes, including an Agility suffix such as “of the Monkey”. Verify direct stats and Armor against the item tooltips and record exactly which checks the client supports.
2. Build the opt-in gear snapshot and single-stat comparison. Add focused Lua tests for variant separation, missing stats, equal and improved values, levels and proficiencies, legal ring and trinket swaps, two-handed replacements, and recomputing after an equipment change without a new scan. Cover interrupted scans and a disabled Equip Assistant. Verify the existing pricing, undercut, Market history and purchase flows still work.
3. Build the Buy-tab entry and the panel using the existing TGF styling and money formatting. Test sorting, no results, loading and stale snapshots. In game, compare the shown gain and buyout to the native tooltip and Buy results, verify row navigation, and measure scan and filter responsiveness on a busy auction house.
4. Implement the all-gear mode after the single-stat version proves variant data and eligibility. Test a strict improvement, equality, a mixed gain and loss, incomplete stat data, and multi-slot replacements.
5. For each completed runtime update, use the repository's version, generation, packaging and local-install workflow. Run `python3 tools/check.py` and record live validation separately from automated results. A new addon folder or manifest needs a full client restart.

## Review

This proposal is ready for design review before implementation. The live client probes decide which stats and replacement rules can be presented as verified.
