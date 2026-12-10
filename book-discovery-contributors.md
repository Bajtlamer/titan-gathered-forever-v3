# Discovery contributor guide

Steps for anyone who wants to help collect data with Titan Gathered Discovery. The module is a diagnostic tool, not a player feature. It reads what the game client shows and keeps it so that new or different data can be compared with the Titan Gathered Forever catalogue. You only hand data over; you decide when.

## Before you start

- Install the TitanGatheredForever_Discovery folder next to Titan, Titan Gathered Forever and its profession modules. It is not part of the published downloads.
- Install the module. It starts recording by itself at the first login and prints a notice that says what it records and what it never records (type /tgfd to read it again). To pause type /tgfd stop, to resume /tgfd start. The window has two tabs (the collected data, and how the module works with how to hand the data over); it opens with /tgfd show, from the Titan Panel entry "Titan Gathered Discovery" or from the menu of the Titan Gathered Forever minimap button (Titan Gathered Discovery).
- You can pause with /tgfd stop and resume with /tgfd start at any time.

## What happens while you play

Once accepted, the module records loot, NPCs and objects you meet, vendor and trainer goods, quests, the areas you enter, profession skills and the client build. It never records chat, mail, gossip or quest text, player or pet names or GUIDs, or anything about the auction house. The Titan Panel plugin shows counts, and /tgfd show opens the overview window.

## Scans and comparison

The comparison and the map scan run only when you ask for them, show their progress and can be cancelled with /tgfd cancel. They do not start in a fight.

- The Compare button of the window (or /tgfd compare) compares what was observed with Classic and the data of Titan Gathered Forever and updates the counts.
- The recipes of a profession window you open yourself are read by themselves, once per profession and client build, also the ones you have not learned. /tgfd scan recipes reads the open window again at any time.
- The Scan maps button (or /tgfd scan areas [number]) reads the map IDs of the client.
- Every operation is timed: /tgfd timings shows the times, and the saved file keeps them under timings, so they come with the file you hand over.
- /tgfd selftest shows the progress window with a harmless test.

## Handing data over

1. Type /tgfd export. It checks the data for private values and stamps them with versions and checksums. If it finds a private value it refuses and names where.
2. Type /reload, or log out, so the game writes the file.
3. Send TitanGatheredForever_Discovery.lua from WTF/Account/<your account>/SavedVariables/ to the owner on Discord (_bajt) or by e-mail (bajtlamer@gmail.com). Nothing is sent by the game itself.

## Clearing the data afterwards (optional)

The file can grow, which lengthens login a little. After a hand-over you can clear the data from the game:

1. /tgfd stop, then /tgfd export, then /reload and copy the file.
2. /tgfd archive confirm clears the observations only if recording is stopped, the file was saved after the export and the data are unchanged since. Otherwise it clears nothing and says why.

The format of the file is described in [the data format reference](ref-discovery-data-format.md).
