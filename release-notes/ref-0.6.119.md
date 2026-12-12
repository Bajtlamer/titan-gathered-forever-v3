# Titan Gathered Forever 0.6.119

Update from 0.6.116. This text is the changelog for the release page.

This version cleans up the gathering sparkle and moves the auction price scan into the auction house window. Over a skinnable corpse only the sparkle stays: the creature's name, health bar and level are hidden. The sparkle now marks only herbs, ore veins and skinnable corpses, and Scan prices sits in the bottom strip of the auction house with a short status.

It also fixes one bug: quest objects and other world objects showed a second game icon while the gathering sparkle was on. The fix is described under Fixed below.

## Changed

- **Gathering sparkle over a skinnable corpse.** For a character with Skinning (and the skinning sparkle on), the label the game draws over the corpse you face keeps only the sparkle with the skinning icon. The creature's name, its empty health bar and its level are hidden while the sparkle marks the corpse, and come back when you turn away.
- **Scan prices in the auction house window.** The button moved from below the auction house window into its bottom strip, left of Gear upgrades. The status beside it is short: "Last scan: 7 min ago." when idle, and during a scan the step it is on ("Obtaining data... 7 s", "Queued", "Sent", "Receiving", "Reading 15%"). Point at the status or the bar for the full text with the number of auctions.

## Removed

- **The Other objects switch of the gathering sparkle.** The sparkle marks only herbs, ore veins and skinnable corpses, each only for a character with the profession. The saved switch is removed at login.

## Fixed

- **A second game icon over quest objects and other world objects.** With the gathering sparkle on, a quest barrel showed two question marks, even with Other objects off. Both icons were the game's own: the sparkle turned on the client setting for low priority icons. It no longer changes that setting and puts your own value back once at login. Checked in the game: one icon over a Food Crate.

## Upgrading

Install the core and the modules of the same version and use /reload (no new files). Titan Panel stays optional.
