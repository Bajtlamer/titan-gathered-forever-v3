# Herb sparkle: design

Status: approved by the owner 2026-12-07; live check done, approach 2 confirmed (see Live check).

## Intent

Herbs are hard to see in dark zones and at night. The owner wants herbs to stand out on the main screen, in the 3D view, not on the minimap: a sparkle around the herb, plus the client's icon and label (screenshot: "Briarthorn / Herbalism 70" over the plant). The reference is the "Forever Loot Sparkles" addon, which keeps the client's quest loot sparkle switched on.

## Constraint

An addon cannot draw in the 3D world or read where an object is. The client does show a soft-target label (icon, name, profession line) over the one interactable object it currently soft-targets: the nearest one in front of the player within interact range. The design builds on that label. As a result, the feature marks one herb at a time, the one the client picked, and never every herb on screen.

## Goals

- When the client soft-targets a herb node, show an animated gold sparkle and glow around and under it on the main screen.
- Keep the client's object icon and label switched on, so a graphics preset or a reset cannot remove them.
- Mark herbs only: no sparkle on mailboxes, chests, doors or ore.

## Non-goals

- Marking several herbs at once or herbs outside the client's soft-target range.
- Ore and other gathering (possible later on the same mechanism).
- Any change to the minimap or world map pins.

## Anti-goals

- Permanently overwriting the player's own client settings: original values are saved and restored when the feature is switched off.
- Lua errors or a dead frame when the Herbalism module is missing or the client lacks the label frame.
- Changing settings during combat.

## Approaches

1. Client settings only (keep the icon and label on). Cheap and reliable, but it uses the client's look and covers every object.
2. Settings plus our own sparkle attached to the client's object label, herbs only. **Chosen by the owner.** It depends on the label being an attachable frame in 1.60.1, so a live check comes first.
3. Minimap pulse. Rejected: the owner wants the herb to be visible in the world, not on the minimap.

## Decided

- Approach 2, herbs only, on the main screen.
- If the live check shows no attachable label frame, the feature still keeps the client icon and label on (approach 1) and sparkles nothing. That fallback is automatic.

## Proposed by Claude (owner may correct)

- Runtime lives in the core (new `TitanGatheredForever/HerbSparkle.lua`), because profession folders only publish catalogue data. It runs only when the Herbalism catalogue module is registered.
- An options panel toggle "Herb sparkle", on by default.
- Client settings handled: `SoftTargetInteract` (the owner already has 3), the object icon setting (`SoftTargetIconGameObject` / `SoftTargetIconInteract`) and the object label setting (`SoftTargetNameplateInteract`). Interact range (`SoftTargetInteractRange`) is raised only if the live check shows the client accepts a larger value, because a longer reach is the biggest help in the dark.
- Herb detection: the soft target's tooltip profession line ("Herbalism N") first, then the node name matched against herb item names in the Herbalism catalogue. Unknown objects get no sparkle.
- Sparkle art: the client's built-in star and glow textures, animated (slow pulse plus a few drifting sparks), so no new artwork file and no full client restart. Gold, matching the reference.
- Events: `PLAYER_SOFT_INTERACT_CHANGED` and `NAME_PLATE_UNIT_ADDED` / `NAME_PLATE_UNIT_REMOVED`, with a light poll as a backstop.
- Settings are applied on login and on toggle, and are deferred while `InCombatLockdown()` is true.

## First step: live check

A throwaway debug command, run in game next to a herb, reports:
- whether `C_NamePlate.GetNamePlateForUnit('softinteract')` returns a frame for a herb node,
- which events fire when the soft target changes,
- the current and accepted values of the soft-target settings,
- the tooltip lines of the soft-targeted herb.

The answers settle the anchoring and the range choice before the real build.

## Left to the builder

Sparkle size, offsets and animation timing; the exact poll interval; tests in `tests/` with the style stub; README, `release-notes/ref-unreleased.md`, a patch version bump and live installation per AGENTS.md.

## Live check (2026-12-07, 0.6.100)

- `PLAYER_SOFT_INTERACT_CHANGED` fires when the soft target changes; Mageroyal was recognised as a herb from the gathering seed.
- No label frame for `softinteract`: the owner's client had `SoftTargetNameplateInteract = 0`, `SoftTargetIconGameObject = 0` (`SoftTargetIconInteract = 1`, `SoftTargetInteract = 3`, range 10, arc 0).
- Prior art settles the frame question: NodeIcons (https://github.com/Ironship/NodeIcons, GPLv3, supports Forever 1.60.1) turns `SoftTargetNameplateInteract` on and anchors its own icon to `C_NamePlate.GetNamePlateForUnit('softinteract')` (`plate.UnitFrame.SoftTargetFrame.Icon` when shown). It also marks one node at a time. We reuse the facts (setting names and values), not its code.
- Owner decision after comparing with NodeIcons: keep our own feature, the sparkle look, herbs only (option 2). When NodeIcons is loaded it owns the client settings and ours leaves them alone; the sparkle still shows.

Settings the feature keeps while on: `SoftTargetInteract = 3`, `SoftTargetInteractRange = 15`, `SoftTargetInteractArc = 2` (all around the player), `SoftTargetNameplateInteract = 1`, `SoftTargetIconInteract = 1`, `SoftTargetIconGameObject = 1` (`SoftTargetLowPriorityIcons = 1` until 0.6.117; dropped in 0.6.118 as the suspect of a second game icon over quest objects, the player's own value is put back). They are re-applied when the client changes them (`CVAR_UPDATE`), so a graphics preset cannot switch them off.

## Live result (2026-12-07, 0.6.101 to 0.6.106)

- 0.6.101: the label frame is a restricted region; measuring it (GetTop) raised an error. 0.6.102 anchors without measuring and finds the label by its nameplateN token too.
- 0.6.103: the action button border drew a square; a round glow (GenericGlow64) replaced it.
- 0.6.104 to 0.6.106: on the owner's request the sparkle sits below the icon (Sparkle height: On the icon, A bit lower 40 px default, Lower, Lowest), and the game icon is hidden with a copy in the sparkle. Copying the game icon's image drew nothing, so the copy is the fixed herb gathering atlas.
- Owner check 0.6.106: works ("excellent"); the herb icon with the round glow and five stars sits just above the plant. The saved originals in the SavedVariables match the client values before the feature.

## Extension: gathering sparkle (approved by the owner 2026-12-07)

The owner wants the same marker on ore veins and skinnable corpses.

- One feature, shown as "Gathering sparkle": the master switch keeps the setting key `herbSparkle` (compatibility), plus one switch per type on the Gathering spots page, on unless off: `sparkleHerbs`, `sparkleMining`, `sparkleSkinning`. Sparkle height stays shared.
- Same gold glow and stars for every type; the icon copy in the middle says what it is: herbs `Cursor_GatherHerbs_64`, ore `Cursor_Mine_64`, skinning `Cursor_Skin_64`, each falling back to an item icon that exists (`INV_Misc_Flower_02`, `INV_Ore_Copper_01`, `INV_Misc_Pelt_Wolf_01`) when the atlas is missing.
- Only what the character can gather: a type needs its catalogue module (Herbs, Mining, Skinning) and the profession in `ns.NpcSources.Skills()`. When the professions cannot be read, the type counts as trained (the marker stays rather than vanishing on an unreadable state).
- Ore is recognised like herbs, by the vein name in the gathering seed (kind `Mining`); live: Copper Vein has a label frame.
- Skinning is recognised only after a live check: the recorder logs a dead creature soft target (name, dead, tooltip lines, game icon atlas and texture) in `herbSparkleCorpse`. Skinning detection is built from that evidence.
- Proposed by Claude: the per-type switches sit under the master switch; a missing module hides its switch.
