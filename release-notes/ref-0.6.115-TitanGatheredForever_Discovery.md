# Titan Gathered Forever: Discovery 0.6.115

Update from 0.6.111.

## Added

- **Its own minimap button.** Discovery has a button with its icon on the minimap edge, next to the Titan Gathered Forever button and at the same distance as the other minimap buttons. Left click opens the Discovery window, right click the Titan Gathered Forever menu, dragging moves it. Without Titan Panel the window no longer needs the `/tgfd` command. It is on by default: right-click menu, Display, Show the Discovery minimap button, or the General page of Esc, Options, AddOns, Titan Gathered Forever.
- **Compare and Scan maps buttons** in the window, with the progress window. Until you compare, the header gives the counts of the last comparison and how many records were seen since.
- **Recipes are read when you open a profession window**, once per profession and client build, without chat lines or a progress window. `/tgfd scan recipes` still reads the open window at any time.
- **Every operation is timed.** The saved file keeps, under timings, how long each handled game event, login step and window opening took, every run of the comparison and the scans (wall time, work time, frames, the longest frame, the frame rate), slow single events with their zone, and the last logins. `/tgfd timings` prints a summary, `/tgfd timings reset` starts again. The timings come with the file you hand over.

## Changed

- **The menu entry stands out.** Titan Gathered Forever: Discovery in the right-click menu is green and carries the module icon.
- **The window no longer compares when it opens.** The comparison runs only from the Compare button or `/tgfd compare`.
- **The notice** describes the recipe reading and the timings (notice version 4); it is printed once at the next login and recording continues as it was.

## Fixed

- **Button distance (internal steps 0.6.112 to 0.6.114).** The button now sits at the same distance from the minimap as the other minimap buttons.
- **A reputation discount showed as a price difference.** Seed prices and training costs up to 20 percent lower are no longer Different, as the Classic price comparison already allowed.
- **Summoned creatures showed as Different by level.** Totems, wards, minions and warlock demons are no longer compared by level.
- **Pets could be recorded.** Your own pet, other players' pets and units whose player flag the client keeps secret are skipped.
- **Every record was marked as seen on another build.** The mark now means not seen again on the current client build.

## Known limitations

- The Classic baseline comes from the CMaNGOS 1.12 data: names Blizzard changed in Classic Era itself (Field Marshal Afrasiabi to Stonebridge, Gypsy to Nomad Trousers) still show as differences of WoW Forever.

## Upgrading

Requires the Titan Gathered Forever core 0.6.115 (the button and its switch live in the core). Restart WoW fully: the module has a new file. Titan Panel is optional.
