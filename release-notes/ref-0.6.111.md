# Titan Gathered Forever 0.6.111

Update from 0.6.99. This text is the changelog for the release page.

This version brings the gathering sparkle: the herb, ore vein or skinnable corpse in front of you gets a gold glow with stars and its gathering icon, so it can be found at night and in dark zones. Discovery is now part of the complete collection.

## Added

- **Gathering sparkle.** The object the game targets for the interact key (the nearest in front of you, within 15 yards all around) gets an animated gold glow with five stars and its icon in the middle: the herb icon on herbs, the pickaxe on ore veins, the skinning knife on corpses you can skin. One object at a time: the game labels only the object it targets.
  - **Only what you can gather.** Herbs are marked with Herbalism, ore with Mining, corpses with Skinning; a type needs its module too.
  - **Options, Gathering spots** (`/tgf settings`): the main switch (on), a switch per type (Herbs, Ore, Skinnable corpses) and **Other objects** (off): chests, mailboxes, quest objects and other world objects get the sparkle with the game's own icon for them, or a gear. Characters are never marked.
  - **Sparkle height:** On the icon, A bit lower (default), Lower or Lowest. Below the icon, the game's icon is hidden and its copy sits in the sparkle, nearer the plant or vein.
  - **Your game settings.** While the sparkle is on, the addon keeps the game's soft-target settings on (interact targeting, 15-yard reach all around, the label and icon over objects). Your own values are saved and come back when you switch it off; a graphics preset that changes them is undone; nothing is changed in combat. When NodeIcons is installed it keeps those settings and the sparkle still shows.
  - **Skinnable corpses need Enemy Unit Nameplate on** (Options, Nameplates): the game gives a corpse its label only then. The addon leaves that setting to you; a note in the options and a chat line at login say so when it is off.
- `/tgf sparkle` prints what the game reported for the last soft target (for problem reports).

## Changed

- **Discovery is part of the complete collection and has the core version.** The TitanGatheredForever_Discovery manifest moves from its own line (0.1.10) to the core version. The complete collection ZIP and the individual downloads include it. Discovery starts recording at the first login after the collection is installed, with its one-time notice.

## Fixed

These were found while the sparkle was being built and tested in game, before this release:

- **Lua error at a herb.** Walking up to a herb raised "Can't measure restricted regions" (NamePlate GetTop), and the sparkle did not show. The game's label frame is no longer measured.
- **Square box instead of a glow.** The glow used the square action button border; it is now a soft round glow.
- **Herb icon missing from the sparkle.** The game icon was hidden but its copy stayed empty; the copy is now drawn from the gathering icon of its type.
- **Sparkle too high, then too low.** It sat between icon and plant, then too far below; the default is now A bit lower (40 pixels), and a saved 80 from a test build becomes 40 once.
- **Saved game settings could be lost.** If the game reported a settings change while the addon was saving your values, most of them were dropped and could not be restored. Every value is now kept.
- **Settings export carried computer-specific values.** The saved game settings went into a settings export, and an import could overwrite or wipe them; they are now left out of exports and kept on import.
- **A graphics preset could switch the label off unnoticed** when the game reported the setting name in another letter case; names are now matched in any case.

## Known limitations

- One object at a time, the one the interact key would use.
- Skinnable corpses are marked only with Enemy Unit Nameplate on.
- A player or corpse named exactly like a herb can get the herb sparkle.

## Upgrading

Install the core and the modules together; all must be 0.6.111. **Restart WoW fully** once (the core has a new file). The sparkle is on by default; switch it off in Options, Gathering spots. Nothing recorded changes.
