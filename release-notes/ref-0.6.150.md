# Titan Gathered Forever 0.6.150

Update from 0.6.148. This text is the changelog for the release page.

This version makes the Journal's Levels view complete for the level that was under way when recording began: it gets a date, and its time comes from the game's /played instead of reading "at least".

It also fixes one bug: the first recorded level (level 1 of a new character, or the level at install) showed no date in Levels. The fix is described under Fixed below.

## Changed

- **Exact time from /played.** The game's /played answer (the time at the current level) replaces the measured lower bound of a level that was under way when recording began, so it no longer reads "at least" and the tooltip says the time comes from the game. The Journal uses the answer Titan Panel asks for at login; without Titan Panel it asks once by itself ten seconds after login, and the "Total time played" line is kept out of the chat.

## Fixed

- **The first recorded level had no date in Levels.** A level that was already under way when recording began had no Reached time, so the column read n/a. Such a level now records when it was first seen. Older records get the first day of the daily records at that level; without one, the next level's date minus the time played (the tooltip says "Began about"); the current level with no date at all is dated at login. The tooltip says "First seen" for these levels, and the column sorts by the date.

## Known limitations

- /played tells only the time at the current level, so a level already left before this version keeps "at least". The experience of such a level stays a lower bound.

## Upgrading

Install the core and the modules of the same version. A /reload is enough. Titan Panel stays optional.
