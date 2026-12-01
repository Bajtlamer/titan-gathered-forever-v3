# Titan Gathered Forever 0.6.46

Update from 0.6.45. This text is the changelog for the release page.

This version fixes the game's quest tracker showing up over the Quests tracker during a fight.

## Fixed

- **The game's quest tracker appeared in combat** (Quests module). With Replace the game's quest tracker on, the game's own tracker came back over the Quests tracker partway through a fight, usually when a kill updated a quest objective, and stayed until the fight ended. It now turns invisible at once in combat and is hidden after the fight. Turning off Replace the game's quest tracker shows it again as before. Until the fight ends, the invisible tracker's quest item buttons can still take a click where they sit.

## Upgrading

Install the core and the modules together; all must be 0.6.46. A `/reload` is enough: no new files. Nothing recorded changes.
