# Titan Gathered Forever 0.6.116

Update from 0.6.111. This text is the changelog for the release page.

This version gives the Discovery module its own minimap button, and Discovery now compares only when you ask and keeps how long each of its operations takes.

It also fixes eight Discovery bugs: recipes the catalogue knows showed as new and changed reagents went unnoticed, poisons showed as new, the Spirit Healer was recorded as Unknown, reputation discounts and summoned creatures were reported as differences, pets could be recorded, every record was marked as seen on another build, and the new minimap button sat at the wrong distance. Each fix is described under Fixed below.

## Added

- **Discovery minimap button.** With the Discovery module installed, a second button with the Discovery icon sits on the minimap edge next to the main one, at the same distance as the other minimap buttons. Left click opens the Discovery window, right click the Titan Gathered Forever menu, and dragging moves it around the minimap; its position is saved apart from the main button. Pointing at it shows the Discovery state and counts.
- **Switch for the Discovery button.** On by default. It is in the right-click menu (Display, Show the Discovery minimap button) and on the General page of Esc, Options, AddOns, Titan Gathered Forever. Both switches show only while Discovery is loaded.
- **Discovery: Compare and Scan maps buttons.** The comparison and the map scan run from buttons in the Discovery window, with the progress window. Until you compare, the window shows the counts of the last comparison and how many records were seen since.
- **Discovery: recipes read when you open a profession window**, once per profession and client build, without chat lines.
- **Discovery: every operation is timed.** How long each collected event, login, window opening, comparison and scan took is kept in the saved file; `/tgfd timings` shows a summary.

## Changed

- **The Discovery entry of the menu stands out.** Titan Gathered Forever: Discovery in the right-click menu is green and carries the module icon.
- **Discovery no longer compares by itself when its window opens.** Use the Compare button or `/tgfd compare`.

## Fixed

- **Discovery minimap button distance (internal steps 0.6.112 to 0.6.114).** The new button first looked detached below the minimap, then stood closer to the minimap than the other buttons; it now sits at the same distance as the main button and the buttons of other addons.
- **Discovery: a reputation discount showed as a price difference.** Vendor prices and training costs up to 20 percent below the comparison data (Honored, Revered, Exalted) are no longer reported as different.
- **Discovery: summoned creatures showed as different by level.** Totems, wards, minions and warlock demons take the level of their summoner and are no longer compared by level.
- **Discovery: pets could be recorded.** Your own pet, other players' pets and units the game does not let the addon identify are skipped.
- **Discovery: every record was marked as seen on another build.** The mark compared with the build of the catalogue source; it now says when a record was not seen again on your current client build.
- **Discovery: recipes were compared with too little.** In the game, recipes the catalogue knows could show as new, and changed reagents went unnoticed. The comparison now uses the full recipe books of the installed professions and checks the product and the reagents too.
- **Discovery: poisons showed as new.** The catalogue has no poison recipes, so they now show as without baseline.
- **Discovery: the Spirit Healer was recorded as Unknown.** The placeholder name the game gives a unit it cannot describe is no longer recorded or compared.

## Upgrading

Install the core and the modules of the same version. Restart WoW fully: Discovery has a new file. At the next login Discovery prints its notice once more, because it now describes the recipe reading and the timings; recording continues as before. Titan Panel stays optional.
