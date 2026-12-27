# Titan Gathered Forever: Groups 0.6.168

Requires the core 0.6.168. The Instances module is optional and adds the runs a group made.

The first release of the Groups module: every group you join, who was in it and for how long, and a people list with your own ratings and notes.

It also fixes one bug found before release: the module recorded nothing on WoW Forever, because the client gives an empty realm name. Each fix is described under Fixed below.

## Added

- **Every group from joining to leaving**, whether you were invited or did the inviting, in the open world and in dungeons and raids. A party turned into a raid stays the same group, a /reload continues it, and time counts only while you are logged in. Each member keeps their time, also when they leave and come back. Battlegrounds and arenas are not recorded.
- **Open-world details:** zones, kills, deaths, experience and money. Dungeon and raid runs stay in the Instances tab; the group names the instances it visited and links to their runs.
- **People:** everyone you grouped with on the realm, shared by your characters, with your star rating (1 to 5) and memo, an automatic familiarity (New, Met, Regular, Trusted) and the runs, bosses, wipes and deaths you shared.
- **The Groups tab of the Adventures window** (`/tgf groups`, or History and sources > Groups). Right-click a player to invite, whisper, add a friend, rate or write a memo.

## Fixed

- **Nothing was recorded on WoW Forever.** The empty realm name of the client was taken for an unknown character. An empty realm now counts as your realm, and a player of your own realm is listed by name alone.

## Known limitations

- The module passes the automated tests and starts correctly on WoW Forever, but has not yet recorded a group in the game. Please report what you see; with Debug mode on (Options of the core), the debug log notes why a group was or was not recorded.
