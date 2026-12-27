# WoW Forever Development Progress

Updated 2026-11-20. Current continuation plan: [plans/plan-live-verification-and-optimization.md](plans/plan-live-verification-and-optimization.md). Change summary: [unreleased development updates](release-notes/ref-unreleased.md). Detailed entries below are historical snapshots, including superseded designs and earlier test counts.

## Current state

Source 0.6.167 (2026-12-27, branch feature/weapon-dps-floor): Gear upgrades hides upgrades that cost more and gain less (Gear.DropDearer), with the count in the status line, an explaining tooltip on it and an Options switch (owner chose option 1 and asked that the player always sees what is applied and can change it).

Source 0.6.166 (2026-12-27, branch feature/weapon-dps-floor): a worn tool (Miscellaneous weapon, subclass 14) or fishing pole (20) counts as no weapon type for "Like the worn one" (owner tested a priest with a skinning knife: only four tools were searched). Live checks of the same session: rogue main hand (2 upgrades), hunter main hand (10) and ranged (2 guns, 5 with any type), priest wand (1) behaved as designed.

Source 0.6.165 (2026-12-27, branch feature/weapon-dps-floor): live rogue result (level 30, one-handed swords, 22.1 DPS: Zealot Blade +0.1 DPS, City Guard's Tarnished Blade +0.3 DPS) showed the Buyout column and the melee header cut off; both fixed, and a Lua error in the header for a caster on Melee found and fixed.

Source 0.6.164 (2026-12-27, branch feature/weapon-dps-floor): the 0.6.161 Intellect exception undone (owner chose option 1 after the live tooltip of Carving Knife of the Owl: +1 Intellect +1 Spirit for -18 spell power, about -14% spell damage); no item may lower spell power again.

Source 0.6.163 (2026-12-27, branch feature/weapon-dps-floor): the Gain column uses short words ("+5 Int -18 SP"), after the live list of 60 trades showed only "-18 spell po...". Live result: every one of the 60 main-hand items lost all 18 spell power of the staff.

Source 0.6.162 (2026-12-27, branch feature/weapon-dps-floor): Auto in Damage from guesses from the worn main hand and off hand, falling back to the class (owner: no talent reading, the player's choice is final). Client confirmed still 1.60.1 build 71619 (World of Warcraft.app CFBundleVersion and .build.info, checked 2026-12-27).

Source 0.6.161 (2026-12-27, branch feature/weapon-dps-floor): a weapon may lower spell power when it raises Intellect (owner), ranked below every weapon that keeps the spell power; other slots keep the spell power rule.

Source 0.6.160 (2026-12-27, branch feature/weapon-dps-floor): off-hand pairs removed again (owner: too complicated for players); Find upgrades compares only the chosen weapon with the worn one. Live result before: 338 of 338 main-hand items had less spell power than the +18 staff, so the list stays empty for that character by the spell power rule.

Source 0.6.159 (2026-12-20, branch feature/weapon-dps-floor): Auto ranks a spell caster by spell power, then Intellect, like Spells (owner); the wand slot keeps wand DPS.

Source 0.6.158 (2026-12-20, branch feature/weapon-dps-floor): a one-hand weapon with an off-hand item needs no minimum weapon DPS (owner decision after the live result: 343 main-hand items checked, 309 below the 11.9 DPS of the staff, 34 with less spell power, so no pair could pass), and Auto for a spell caster (mage, priest, warlock) needs no minimum weapon DPS either (owner: "On Auto-spellpower we don't need to look for the DPS it self").

Source 0.6.157 (2026-12-20, branch feature/weapon-dps-floor): Gear upgrades pairs a one-hand weapon with the best off-hand item for sale when it replaces a two-hand weapon (a second live search of the off hand after the main hand), and Options has Damage from (Auto, Melee, Spells; owner chose the auction house as the off-hand source and no DPS floor with Spells). Live check pending: the two-step search on the live Auction House. Debug traces of 2026-12-20 21:16 to 21:47 found why Groups recorded nothing: GetRealmName() returns '' on Forever (the Instances runs also store realm ''), and Groups took it for an unknown character; fixed in 0.6.157 (an empty realm is the character's realm, own-realm players keyed by name alone). The Groups module itself loads (modules line: Groups=loaded).

Source 0.6.156 (2026-12-20, branch feature/weapon-dps-floor, stacked on feature/groups-module): Gear upgrades requires a weapon to reach the worn weapon's DPS before its stats count, and no item in any slot may lower the class's damage stat (spell power, attack power, ranged attack power; owner's choice of the stats that must not drop) (owner report with a screenshot: a priest's 11.9 DPS staff against 7.3 DPS maces with +1 Intellect). Also in Debug mode: the modules loaded at login, why a buff was not counted and what each group sync saw, to find why no group and no buff were recorded on 2026-12-20. Live check pending.

Source 0.6.155 (2026-12-20, branch feature/groups-module, stacked on feature/buff-counter): the Groups module (Groups.lua recorder, People.lua people list, GroupsView.lua Groups tab), the procedural draft emblem (tools/generate_groups_art.py), /tgf groups and the menu entries. Automated checks pass; live check pending: the join moment, /reload while grouped, invite, add friend and whisper from the menu, a battleground with a party, and the Adventures window with Instances and Groups each disabled in turn. A CurseForge project for the module does not exist yet.

Source 0.6.154 (2026-12-20, branch feature/buff-counter, stacked on feature/adventures-window): the buff counter (Buffs.lua, Journal Buffs view): buffs cast on players outside the group in the open world, counted on UNIT_SPELLCAST_SUCCEEDED of the cast GUID that UNIT_SPELLCAST_SENT named, the target confirmed as a player through the target or mouseover unit. Only Power Word: Fortitude (1244) is a confirmed ID; other ranks also count by spell name. Automated checks pass; live check pending.

Probe for the Groups module (2026-12-19 to 2026-12-20, TGF_GroupProbe, not in the repository, removed after use). Buff casts (Loch Modan, Ironforge, The Hall of Thanes): UNIT_SPELLCAST_SENT gives the target name (arg 2, any target, creatures included; nil without a target), the cast GUID (arg 3) and the spell ID (arg 4); the cast GUID pairs with UNIT_SPELLCAST_SUCCEEDED, and UNIT_SPELLCAST_FAILED marks a failed cast. Power Word: Fortitude (1244): 5 casts on 5 different players, all players by UnitIsPlayer('target') and none in the group. No hidden target names outdoors; inside the instance 5 of 171, all skinning (8617) on corpses. Groups (four Hall of Thanes runs with a party of five, 2026-12-20 14:09 to 15:47): GROUP_ROSTER_UPDATE fires on every change (37 events, 4 distinct rosters); party1..4 give name, realm (cross-realm players, so people are keyed by name and realm), class, level (a level-up seen) and a player GUID, readable inside the instance; two leaves seen at 15:31:04 and 15:31:13; GROUP_LEFT fired when the character left (15:47:31). PARTY_MEMBERS_CHANGED does not exist on this client. Not observed (the first log of 400 entries filled with casts): the join moment, /reload while grouped, and invite, add friend and whisper from addon code; these are checked in the first live test of the Groups module. The Instances module recorded all four runs (bosses, kills, experience, loot, rolls, one death).

Source 0.6.153 (2026-12-19, branch feature/adventures-window): the Instances window became the Instances tab of the Adventures window, a core window with its own tab strip (Nav.strips.adventures, Nav.AddTab, Nav.OpenStrip) that stays empty until a module adds a tab; it takes over the saved position of the Instances window. First step of the Groups module design (plans/plan-groups-module-design.md). Automated checks pass; live check pending.

Release 0.6.168 (2026-12-27): published on GitHub (tag v0.6.168, twenty-two assets byte-identical to the local package), CurseForge (nineteen files 10657535 to 10657556, Groups 10657549 in the new project 1909773) and the website 1.4.37 (PR #30). The new Groups module, the buff counter, the Adventures window and the stricter Gear upgrades list (DPS floor, Damage from, hidden dearer items with the rules explained); it fixes seven bugs. Groups and the buff counter have not yet recorded anything in the game: the next live check reads the debug log after a group and a buff on a stranger. CurseForge approved the eighteen existing projects the same evening; the new Groups project still waits for the project approval (status New).

Release 0.6.152 (2026-12-19): published on GitHub (tag v0.6.152, twenty-one assets byte-identical to the local package), CurseForge (eighteen files 10434876 to 10434894) and the website 1.4.36 (PR #29). The market history of the auction house keeps a barely moving price flat, reads 0.0% for an unchanged price and shows the character's own best sale; it fixes two bugs.

Release 0.6.150 (2026-12-19): published on GitHub (tag v0.6.150, twenty-one assets byte-identical to the local package), CurseForge (eighteen files 10434181 to 10434201) and the website 1.4.35 (PR #28). The Journal's Levels view dates the level that was under way when recording began (first seen, the daily records or an estimate) and takes its time from the game's /played; it fixes one bug (the first recorded level had no date).

Release 0.6.148 (2026-12-15): published on GitHub (tag v0.6.148, twenty-one assets byte-identical to the local package), CurseForge (eighteen files 10339361 to 10339380, Instances with the tool for the first time) and the website 1.4.34 (PR #27). It opens every window on the character played (This character, My professions and My recipes, Up to my level or skill, per-character profession switches, n/a for unknown values), adds Gathered materials to Crafting profit and fixes three bugs.

Release 0.6.144 (2026-12-14): published on GitHub (tag v0.6.144, twenty-one assets byte-identical to the local package), CurseForge (seventeen files 10290791 to 10290812; Instances 0.6.144 uploaded by the owner by hand, approved the same day) and the website 1.4.32 (PR #23). It carries the daily records and Trends, the Instances module, the weapon type choice of Gear upgrades and twelve fixes.

Source 0.6.145 (2026-12-14, branch feature/character-defaults, plan plans/plan-character-defaults.md): owner request: every window opens on this character, its professions and its level, and unknown values read n/a. The profession switches moved to a per-character store (ProfessionSwitches.lua) that follows the learned professions unless set by hand; they hide display only (Catalog.Shown), the catalogue and recording keep every installed profession. Character choices default lazily to This character; Creatures, Rare creatures and Quests gained Up to my level, Unlearned recipes Up to my skill; Trainers, Unlearned recipes and Crafting profit open on My professions, whose empty-list bug (no profession taken for not reported) is fixed. Installed locally; live check on two characters with different professions pending.

Source 0.6.144 (2026-12-13, branch fix/minimap-equip-icon): owner report: the minimap button's module list showed Equip Assistant without an icon (MinimapButton.MODULE_ICONS had no EquipAssistant entry). It now uses Interface\\Icons\\INV_Chest_Plate01. Installed locally.

Source 0.6.143 (2026-12-13, branch fix/instances-reload-difficulty): owner report from the Instances window: one solo clear of The Hall of Thanes showed as three runs. The probe of 0.6.140 recorded GetInstanceInfo right after the /reload at 21:15:44 as difficulty 1, Normal, 5 players, against 0 at every other entry; the continuation check compared difficulties exactly. Now 0, 1 and nil are the same normal difficulty, and a one-time repair (instances.joined) joins runs split this way. Dry run on the saved data: one run, 4/4, 52 minutes inside, 118 kills. Installed locally.

Source 0.6.141 (2026-12-13, branch feature/instances): live The Hall of Thanes run, solo, Faldrim Anvilmar killed at 21:12:39: GetInstanceLockTimeRemainingEncounter lists the four bosses but reports isKilled false at the entry, after ENCOUNTER_END, on UPDATE_INSTANCE_INFO and at the re-entry three minutes later; GetInstanceLockTimeRemaining stays 0, false, 4, 0. No copy ID exists for normal dungeons in this client. The probe (instances.probe) is removed and its saved entries are cleared. Installed locally.

Source 0.6.140 (2026-12-13, branch feature/instances): live Gnomeregan run (one re-entry, one player changed, no split, correct): the probe shows GetInstanceInfo with the map only, no saved locks for a normal dungeon, readable player GUIDs, and GetInstanceLockTimeRemaining 0, false, 4, 0 at the entry and at the re-entry after three boss kills. The probe now also reads GetInstanceLockTimeRemainingEncounter per boss at the entry, after each ENCOUNTER_END and on UPDATE_INSTANCE_INFO (instances.probe[n].later, at most 20). Daily: kill XP 23490, other 2459 (was 7327 against 4141 the day before), group bonus 4417. Installed locally.

Source 0.6.139 (2026-12-13, branch feature/instances): owner input: players enter and finish alone, and come and go while the copy keeps its state (it stays with the leader). The 0.6.138 group rule is withdrawn. Each re-entry keeps the run's counters (run.back); a boss of the run killed again after a re-entry splits the run at that re-entry and moves the counters, items, wins and bosses since then to the new run. Owner request: monitor an ID of the copy; GetInstanceInfo gives the map only and creature GUIDs (which carry the copy) are hidden inside, so a probe (instances.probe, last 30 entries) records GetInstanceInfo, GetSavedInstanceInfo, GetInstanceLockTimeRemaining and the player, pet and party GUIDs at each entry. Installed locally.

Source 0.6.138 (2026-12-13, branch feature/instances): owner input on why players leave and return (wipes, quests outside, a disbanded group and a Hearthstone home). The 30-minute continuation stays; the group falling apart (IsInGroup true to false, GROUP_ROSTER_UPDATE) marks the run disbanded, and a disbanded run is never continued. Installed locally.

Source 0.6.137 (2026-12-13, branch feature/instances): 0.6.135 plus the 0.6.136 Trends date fix. Installed locally.

Source 0.6.136 (2026-12-13): owner screenshots of the Trends and Instances windows with real data. Trends date labels are centred under the slot of their bar (they had fixed places). The Deadmines run shows 1h 12m inside because the character went back in at 20:16, within 30 minutes of leaving, which continues the same run by design. Automated checks pass.

Source 0.6.135 (2026-12-13, branch feature/instances): live check of 0.6.134: the client has the Dungeon atlas (the blue swirl shows at the Deadmines entrance), but the swirl fills only the middle of its image and looked tiny; atlas icons are now drawn at 1.8 times the pin size, centred (PinStyle.ATLAS_SCALE). Installed locally.

Source 0.6.134 (2026-12-12, branch feature/instances): entrance pins draw the client atlases Dungeon and Raid (PinStyle.Atlas, PinStyle.SetIcon, used by Map and Minimap; texture coordinates reset when a pin goes back to a texture); the old icons stay as the fallback. Live check pending: the atlas names are those of the current Classic clients and are not yet confirmed in 1.60.1. Installed locally.

Source 0.6.133 (2026-12-12, branch feature/instances): the entrance pin tooltip lists only blue and better loot (quality 3 and up from C_Item.GetItemInfo) and says whether the entrance was visited instead of naming the Classic database as its source; owner feedback after the first runs. Installed locally.

Source 0.6.132 (2026-12-12, branch feature/instances): 0.6.130 plus the 0.6.131 experience fix; a run keeps its group and rested bonus (run.groupBonus, run.restedBonus from CHAT_MSG_COMBAT_XP_GAIN through Kills.ParseExperience). Installed locally.

Source 0.6.131 (2026-12-12): the second Stockade run (22:58, 75 kills, all named) showed the run's 4604 experience as 3639 kill and 965 other; the 75 experience messages add up to exactly 3639, so the base and the group bonus reach the bar as two gains and the bonus found no kill waiting. A gain within 1.5 s after a kill is now kill experience (Kills.Gained, lastKill), gains before the kill are kept as a list, and Kills.ParseExperience reads the group and rested bonus (COMBATLOG_XPGAIN_* formats) into the day (xpBonus) and the named kill. The unit identity probe was removed: 0 readable of 1413 inside the Stockade. Automated checks pass; live check pending.

Source 0.6.130 (2026-12-12, branch feature/instances): 0.6.128 plus the 0.6.129 kill fixes; a run counts its kills (run.kills from PARTY_KILL inside the instance), shown in the Instances window. Installed locally.

Source 0.6.129 (2026-12-12): kills inside instances. The Stockade run of 2026-12-12 showed that inside instances PARTY_KILL gives secret GUIDs (no creature entry since the run started; restricted 542 for the character), so the day lacked the kills and the run's 6071 experience went to other. Every hidden kill now counts for the day (Kills.PartyKill) and pairs with the next experience gain as kill experience; CHAT_MSG_COMBAT_XP_GAIN (readable inside instances, seen in the earlier probe) names it (Kills.ExperienceMessage) as the one known creature of that name or by name alone (kills.named). A probe counts readable and hidden unit GUIDs inside instances (kills.instanceUnits). Automated checks pass; live check pending.

Source 0.6.128 (2026-12-12, branch feature/instances): 0.6.126 plus the 0.6.127 daily record fixes, installed locally.

Source 0.6.127 (2026-12-12): daily records fixed after the first dungeon run: the coin share of a group counts as loot income (Daily.MoneyMessage), kills of the group count in the day (Kills.PartyKill), and the day's items come from the loot messages (Daily.LootMessage) instead of the gathering records; Trends labels them Looted. Automated checks pass; live check pending.

Source 0.6.126 (2026-12-12, branch feature/instances): 0.6.124 plus the 0.6.125 fixes (PR #58), installed locally.

Source 0.6.124 (2026-12-12, branch feature/instances): 0.6.122 plus the 0.6.123 Gear upgrades fix (PR #58), installed locally for the live checks.

Source 0.6.122 (2026-12-12): the Instances module (TitanGatheredForever_Instances: InstanceSeed.lua generated by tools/generate_instance_seed.py from the wago.tools DungeonEncounter and Map tables of build 1.60.1.70862, instance_template of the pinned dump and catalogue/instance-wings.json; Instances.lua records runs; InstancesView.lua lists them; InstancePins.lua draws the entrance pins). The client table matched both probe runs (Stormwind Stockade 5 bosses, The Hall of Thanes 4). The emblem is drawn by tools/generate_instances_art.py. Automated checks pass; live check pending (a dungeon run, the pin position at a Classic and a Forever entrance). Not yet on CurseForge: the module needs a CurseForge project before the release.

Source 0.6.121 (2026-12-12): the Trends window (TitanGatheredForever/Trends.lua for the buckets, TrendsView.lua for the chart and table; History and sources > Trends, /tgf trends); daily records are no longer pruned by age. Automated checks pass; live check pending (needs a few played days).

Source 0.6.120 (2026-12-12): the daily recorder (TitanGatheredForever/Daily.lua, saved key daily[realm][character]) keeps one record per character per day for the planned Trends window, fed by the levels journal, loot money, quest money, vendor sales and repairs, auction sales and gathering; see plans/plan-daily-trends.md. Automated checks pass; live check pending (compare a day's moneyLast, xp and played with the game).

Release 0.6.119 (2026-12-12; tag v0.6.119): gathering sparkle without the name, health bar and level over a skinnable corpse, the Other objects switch removed (only herbs, ore and skinnable corpses), the client setting SoftTargetLowPriorityIcons no longer changed (it made a second game icon over quest objects; live check: one icon), Scan prices in the bottom strip of the auction house with a short status ("Last scan: 7 min ago.", "Obtaining data... 7 s", "Reading 15%"). Instance statistics: a temporary probe (TGF_InstanceProbe, not in the repository) showed that ENCOUNTER_START/END, money, loot messages, duration and kill counts are readable; rolls and the boss total per instance are still to be checked in a group run. Group run (Stormwind Stockade, five players, 2026-12-12, 21 min): START_LOOT_ROLL gives every item offered for a roll (14), with a readable name and link; LOOT_ITEM_ROLL_WON gives the player's own wins (4) with link, quantity, roll type (1 need, 2 greed) and the rolled number; the other players' choices and wins only appear as localized loot chat lines. ENCOUNTER_END named all five bosses with success 1. CHAT_MSG_COMBAT_XP_GAIN and PLAYER_XP_UPDATE gave the experience (the group bonus is in the text). The Encounter Journal gives nothing inside the instance (no UI map, GetInstanceForGameMap empty), so the number of bosses of an instance is not known from the client; LFG_COMPLETION_REWARD and SCENARIO_COMPLETED did not fire (the group was not made with the dungeon finder).
Source 0.6.125 (2026-12-12, branch fix/gear-upgrade-slots): the weapon type choice also for the ranged slot; Scan prices hides over the listings of one item (it covered the game's price). Live check pending.

Source 0.6.123 (2026-12-12, branch fix/gear-upgrade-slots): Gear upgrades lists every slot (an empty Head, Neck or Trinket slot was missing) and gets a weapon type choice for the main and off hand among the learned types. Live check pending.

Release 0.6.119 (2026-12-12; tag v0.6.119): gathering sparkle without the name, health bar and level over a skinnable corpse, the Other objects switch removed (only herbs, ore and skinnable corpses), the client setting SoftTargetLowPriorityIcons no longer changed (it made a second game icon over quest objects; live check: one icon), Scan prices in the bottom strip of the auction house with a short status ("Last scan: 7 min ago.", "Obtaining data... 7 s", "Reading 15%"). Instance statistics: a temporary probe (TGF_InstanceProbe, not in the repository) showed that ENCOUNTER_START/END, money, loot messages, duration and kill counts are readable; rolls and the boss total per instance are still to be checked in a group run.

Release 0.6.116 (2026-12-11; tag v0.6.116, merge commit 0fcb38f of #49; GitHub twenty assets, CurseForge files 10205741 to 10205772, website 1.4.27): Discovery minimap button, Compare and Scan maps buttons, timings of every operation, recipes read when a profession window opens, and the comparison fixes below. Source 0.6.116 (branch fix/discovery-0.6.116): fixes from the owner's in-game measurements and comparison. Timings over the sessions: every collector event averages under 0.1 ms (longest 1.1 ms, a mouseover in Menethil Bay), Compare of 2101 records 11.4 ms of work over 4 frames, map scan 5 ms, recipe reading 5 ms for five professions, window opening 2.2 to 5.8 ms, Export check 184 ms of work over 37 frames (0.59 s wall, longest frame 8.8 ms, 60 FPS kept). Conclusion: no confirmation dialog is needed. Fixed: the in-game recipe comparison now uses the full recipe books (it used the gathered-material recipes only, so 36 known recipes showed as new) and compares product and reagents; poisons have no baseline; the placeholder name "Unknown" (Spirit Healer) is neither recorded nor compared. Open: the Export check frame of 8.8 ms (above the 5 ms budget, a phase start or the final stamp).

Source 0.6.115 (2026-12-10, internal step, never released; branch discovery-timings): Discovery check before the release. The owner's data (1757 records, builds 71037 to 71346, compared against 0.6.114) showed mostly real WoW Forever differences (cheaper Mining Pick and Skinning Knife, single throwing weapons, raw fish at innkeepers, Dirgehammer's own PvP set, 31 quests and 57 NPCs of Forever's own, city subzones absent from the Classic Era AreaTable) and four comparison faults: reputation discounts as price differences, summoned creatures by level, renames Blizzard made in Classic Era itself (Afrasiabi to Stonebridge, Gypsy to Nomad Trousers: the baseline is CMaNGOS 1.12, open, to be solved with Classic Era client Creature and ItemSparse tables) and an other-build mark on every record. 0.6.115 fixes the first, second and fourth, adds the Compare and Scan maps buttons (no automatic comparison), reads recipes when a profession window opens (once per profession and build) and times every operation into timings (owner's decision 2026-12-10: no confirmation dialogs; measure first, then design when and how to collect and compare; bulk operations such as the comparison and the map scan run only from a button or command, never from an event; the automatic recipe read stays until its timings decide). Unclear: Moonstalker Runt (family Cat, level 10-17) may be a hunter pet that the client did not mark as player controlled. Recipes and maps were never scanned before. Live: not yet checked.

Source 0.6.114 (2026-12-09, not released; branch discovery-minimap-button, PR #47): Discovery gets its own minimap button (MinimapButton.AddExtra in the core, registered by Discovery at login; settings showDiscoveryButton and discoveryButtonAngle in the core SavedVariables), switched in Display and on the Options General page, and the menu entry of Discovery is green with its icon. Live 0.6.112 (owner): the button shows but stood too far below the minimap at the main button's distance (22); 0.6.113 placed extra buttons 10 outside the edge, which the owner found closer than the other buttons (live, dragged next to the main button); 0.6.114 uses the main button's distance again (22), as the owner asked. Live 0.6.114: not yet checked.

Release 0.6.111 (2026-12-08; Discovery in the collection at the core version): the gathering sparkle (herbs, ore, skinnable corpses with enemy nameplates on, other objects off by default; per-type switches, sparkle height, the game icon copied into the sparkle, the player's soft-target settings saved and restored), Discovery uploaded to CurseForge with the release. GitHub (twenty assets), CurseForge 10123878 to 10123893 and 10123897, website 1.4.24 deployed. Live: every type confirmed by the owner. Versioned notes: [release-notes/ref-0.6.111.md](release-notes/ref-0.6.111.md).

Source 0.6.111 (2026-12-07, not released; branch feature/herb-sparkle, PR #44; 0.6.102 fixes the restricted nameplate measurement error, 0.6.103 a round glow centred on the icon, 0.6.104 the Sparkle height choice, 0.6.105 the herb icon copied into the sparkle and default 40 px below the icon, 0.6.106 the copy drawn from the fixed herb gathering atlas (copying the game icon image drew nothing); live: the sparkle shows on the herb label): herb sparkle (HerbSparkle.lua), a gold sparkle on the herb the game soft-targets, anchored to the soft-target label frame (`C_NamePlate.GetNamePlateForUnit('softinteract')`), and the soft-target client settings kept on while the switch is on (saved originals restored when off, deferred in combat, left to NodeIcons when it is loaded). Live check 0.6.100: the soft-target event fires and herbs are recognised; no label frame while `SoftTargetNameplateInteract` was 0 (NodeIcons proves the frame with it on). Live: works in 0.6.106 (owner, 2026-12-07); the original client settings were saved correctly. 0.6.107 extends it to ore veins (gathering sparkle, per-type switches, only trained professions) and records dead creature soft targets for the skinning live check (herbSparkleCorpse). 0.6.108 recognises skinnable corpses (and unlisted herbs and veins) from the game icon texture (live herb: "Cursor Crosshair_GatherHerbs_64"); live 0.6.108: the skinning sparkle works, but only with Enemy Unit Nameplate on (nameplateShowEnemies; the corpse label frame exists only then, NodeIcons has the same limit). 0.6.109 leaves the setting to the player: a note in the options and a login hint when it is off. Ore: correctly unmarked for a character without Mining (live). 0.6.110 adds Other objects (UnitIsGameObject, off by default; icon atlas from the game icon texture "Cursor Crosshair_X_64" -> "Cursor_X_64", gear fallback); 0.6.111 logs object state and icon texture. Live (owner, 2026-12-07): Other objects sparkle works with the switch on, and the switch on/off works; the earlier mailbox without sparkle had the switch off. Ore with a Mining character works (owner, 2026-12-07: pickaxe icon in the sparkle).

Source 0.6.53 (2026-12-01, not released): the required Herbalism or Mining skill in the tooltip of an herb or ore in the world (GatherTooltip.lua), public names only; live check pending. Source 0.6.52 (2026-12-01, not released): the minimap tracking tooltip hook (GatherTooltip.lua, 0.6.49 to 0.6.51) is removed. Seen in game: the game fills that tooltip with GameTooltip:SetMinimapMouseover and the node name is a secret string; reading it raised a Lua error and tainted the tooltip. Source 0.6.48 (2026-12-01, not released): the required Mining or Herbalism skill in the ore and herb spot tooltips (minimap and world map) from a Classic gathering seed (Data/GatherSeed.lua). Source 0.6.47 (2026-12-01, not released): vendor-ready recipes (VendorReady.lua, RecipeRows.lua): crafts possible after buying only vendor goods, on the profession window rows, a header button, the Crafting profit Craft column and filter and the reagent window; merchants record their side; Classic vendor seed (Data/VendorSeed.lua). Live checks pending.

Release 0.6.99 (2026-12-04; Discovery 0.1.10): the new optional Equip Assistant module (TitanGatheredForever_EquipAssistant, needs the core and the Auction house module): gear upgrades at the Auction House by slot, with detected level, class primary stat and slot type, per-character options (preferred stat, levels ahead, highest buyout), an effects summary in the tooltip and item names in their quality color; PvP deaths and honorable kills counted again after a relog. GitHub (twenty-one assets), CurseForge 10032714 to 10032729, website 1.4.16 deployed. Still to confirm in game: rings, trinkets and off hand, and the learned dodge rate. Versioned notes: [release-notes/ref-0.6.99.md](release-notes/ref-0.6.99.md).

Release 0.6.70 (2026-12-02; Discovery 0.1.10): repair vendors on the world map and the minimap (288 from the Classic seed, NpcFlags repair, side filtered; a merchant visit records CanMerchantRepair), the map options button as a red Gathered Forever button on the title bar frame left of the maximize button, auction sales saved without an item ID counted again in the Sell tab history, and Crafting profit rows centred in line with their bands. Live checks open: the repair icon on both maps, the button in both map sizes (mapButtonLog), a visit confirming a repairer.

Release 0.6.65 (2026-12-02; Discovery 0.1.10): vendor-ready recipes counting bags and bank (+n in the profession window, Craft column and filter in Crafting profit, bank and vendor shopping list), green and gold bands on craftable rows, the Trainers tab with Teaches up to, My professions, the character's side only and the book vendors and quest givers of ranks without a trainer, the next rank hint from 90 % of a cap, sell to vendor coins in the bags (game bags and Bagnon) while a merchant is open, and the required gathering skill in the world tooltip of an herb or ore. Seen in game: vendor-ready numbers and +n, the unlearned-profession fix, the bands, the Teaches up to column and faction filter, the sell coins in Bagnon. Not yet seen: the world herb tooltip line, the 90 % hint and alert, the book and quest rows. GitHub (twenty assets), CurseForge 9958982 to 9958996, website 1.4.14 deployed. Versioned notes: [release-notes/ref-0.6.65.md](release-notes/ref-0.6.65.md).

Release 0.6.46 (2026-12-01; Discovery 0.1.10): the game's quest tracker (ObjectiveTrackerFrame) no longer shows over the Quests tracker in combat: hiding it is blocked there, so it is made invisible (alpha 0) at once and hidden after the fight. GitHub (twenty assets), CurseForge 9947459 to 9947472 and Quests 9947538, website 1.4.13 deployed. Not yet seen in game. Versioned notes: [release-notes/ref-0.6.46.md](release-notes/ref-0.6.46.md).

Release 0.6.45 (2026-11-30; Discovery 0.1.10): chests and locks picked (Chests.lua, ns.db.chests): place, object, spell, Lockpicking before and gained, loot and money, the Journal view Chests and chest map pins; lock requirements from a Classic lock seed (Data/LockSeed.lua). Seen in game: 20 openings, Pick Lock 1804 on chests, the object named by UNIT_SPELLCAST_SENT, skill gains 95 to 110; the object tooltip has no lock line on WoW Forever. Not yet seen: a lockbox picked in the bags. Versioned notes: [release-notes/ref-0.6.45.md](release-notes/ref-0.6.45.md).

Release 0.6.44 (2026-11-30; Discovery 0.1.10; GitHub, CurseForge 9932778 to 9932791, website 1.4.11 committed, deployment pending; Quests CurseForge file waits for project approval): Discovery compares its observations with a Classic baseline generated from the pinned CMaNGOS dump and the Classic Era client tables (creatures with rank, objects, items with prices, vendor goods, maps and areas), compares automatically when its window opens, and tools/read_discovery.py applies the same rules offline. The Quests module got its minimap icon.

Release 0.6.42 (2026-11-30; Discovery 0.1.9; GitHub, CurseForge 9930617 to 9930630, Quests uploaded by the owner; website 1.4.10 never deployed): the new optional Quests module (TitanGatheredForever_Quests: quest tracker that can replace the game's ObjectiveTrackerFrame, the Quests tab, the CMaNGOS quest seed, turn-in evidence weighed from several sources, quest map pins and a right-click quest menu); the core keeps recording quests without it. Quest readiness, escort quests, late turn-ins and continent places fixed; n/a for missing information everywhere. Seen in game: the tracker reads the log through C_QuestLog.GetInfo (GetQuestLogTitle is missing on 1.60.1), its colors match the quest log, the replacement hides ObjectiveTrackerFrame. Not yet seen in game: the evidence weighting, NPC quest lists, the 90 s late turn-in path, the repair pass and the quest menu actions. Versioned notes: [release-notes/ref-0.6.42.md](release-notes/ref-0.6.42.md), [release-notes/ref-0.6.44.md](release-notes/ref-0.6.44.md).

Candidate 0.5.167 (2026-11-27, released the same day): Kills and Quests became views of the Journal tab (nine tabs), the window and tab strip scale down to fit the screen, and the sort arrow no longer covers left-aligned number headers. Candidate 0.5.166 (same day, superseded): loot per creature, rare creatures, quest givers and rewards, map pins for quest givers and rare creatures, and the Journal tab (levels, deaths with the killer from the death recap, reputation). Candidate 0.5.165 (same day, superseded): Kills and Quests tabs. Kills are counted from PARTY_KILL (the combat log is restricted on Forever), quests from QUEST_ACCEPTED, QUEST_TURNED_IN and QUEST_REMOVED. Automated checks pass; live verification of the kill events, experience attribution and quest name loading is open.

Release 0.6.0 (2026-11-28; Discovery 0.1.8; GitHub, CurseForge 9873173 to 9873188, website 1.4.9): milestone. Every auction feature moved into the Auction items module, retitled Auction house (one module, same folder); the core runs without it and says where the features went. The minimap tooltip lists missing modules (red Not installed) with icons, below a divider. The modules fold under the core in the Professions section of the AddOns list (Category and Group; the core no longer names Titan Panel as an optional dependency). Discovery is named Titan Gathered Forever: Discovery. Versioned notes: [release-notes/ref-0.6.0.md](release-notes/ref-0.6.0.md).

Release 0.5.193 (2026-11-28; Discovery 0.1.6; GitHub, CurseForge 9867251 to 9867266, website 1.4.8): Titan Panel optional, settings in the game Options with Backup, My materials tab, icons in the lists, Options dividers, quests ready to turn in, Escape returns from the map, minimap overview. Versioned notes: [release-notes/ref-0.5.193.md](release-notes/ref-0.5.193.md). Last candidate step: the Titan Panel state comes from the Titan addon itself (Bagnon loads LibDataBroker too).

Candidate 0.5.192 (2026-11-28, source and local installation, not released): the minimap button shows the version and the installed modules with their state.

Candidate 0.5.191 (2026-11-28, source and local installation, not released): Escape closes the map only; the list stays beside the small map.

Candidate 0.5.190 (2026-11-28, source and local installation, not released): Escape from the map returns to the list; quest givers show the state of the clicked quest.

Candidate 0.5.189 (2026-11-28, source and local installation, not released): Journal > Quests shows quests ready to turn in, with the game marks before the names.

Candidate 0.5.188 (2026-11-28, source and local installation, not released): the Options divider between headers and rows on every list tab (accepted on My materials).

Candidate 0.5.187 (2026-11-28, source and local installation, not released): the My materials divider sits between the headers and the rows.

Candidate 0.5.186 (2026-11-28, source and local installation, not released): the My materials divider is the Options window line at its own height.

Candidate 0.5.185 (2026-11-28, source and local installation, not released): the gold line of My materials sits between the combo boxes and the headers.

Candidate 0.5.184 (2026-11-28, source and local installation, not released): the line under the My materials headers is the thin gold line of Statistics, with more room around it.

Candidate 0.5.183 (2026-11-28, source and local installation, not released): a golden divider under the headers of My materials, as a trial. Release notes moved on.

Candidate 0.5.182 (2026-11-28, source and local installation, not released): narrower Statistics combo boxes for a wider search box. Release notes moved on.

Candidate 0.5.181 (2026-11-28, source and local installation, not released): the Statistics search box stays inside the panel. Release notes moved on.

Candidate 0.5.180 (2026-11-28, source and local installation, not released): icons in Statistics > Attempts and profession icons for trainers and profession columns. Release notes moved on.

Candidate 0.5.179 (2026-11-28, source and local installation, not released): item icons before the names in every list. Release notes moved on.

Candidate 0.5.178 (2026-11-28, source and local installation, not released): the My materials tab is the first tab of the main window; the minimap button shows only its help on hover. Release notes moved on.

Candidate 0.5.177 (2026-11-28, source and local installation, not released; Discovery 0.1.6): Titan Panel is optional, the minimap button shows the material list, the Options text is smaller. Release notes moved to ref-0.5.178.md.

Candidate 0.5.176 (2026-11-28, source and local installation, not released): the Backup page shows the folder and file of the saved data with the steps to move it to another computer.

Candidate 0.5.175 (2026-11-28, source and local installation, not released): the Options entry is named Titan Gathered, and a Backup page exports and imports all settings as one text and explains moving the whole saved data file.

Candidate 0.5.174 (2026-11-28, source and local installation, not released): the settings are also in the game Options window, AddOns tab, with a page per subject.

Candidate 0.5.173 (2026-11-28, source and local installation, not released): the Reagent use tab is removed, its columns and a search box are in Statistics > Materials.

Release 0.5.172 (2026-11-27): the quest pin disappears when the quest is ready to turn in, so the game's turn-in mark is not doubled. Versioned notes: [release-notes/ref-0.5.172.md](release-notes/ref-0.5.172.md).

Release 0.5.171 (2026-11-27): quest giver pins only for quests in progress (0.5.168), as the silver question mark with a drop shadow (0.5.169 to 0.5.171), never the yellow exclamation mark. Versioned notes: [release-notes/ref-0.5.171.md](release-notes/ref-0.5.171.md).

Release 0.5.167 (2026-11-27): the Journal tab with kills, creature drops, rare creatures, quests, levels, deaths and reputation, map pins for quest givers and rare creatures, and windows that fit every screen (0.5.165 to 0.5.167). Versioned notes: [release-notes/ref-0.5.167.md](release-notes/ref-0.5.167.md).

Release 0.5.164 (2026-11-26): data collection is always on and independent of every setting, hidden map spots keep being recorded, and the map menu has one gathering switch per map (0.5.162 to 0.5.164). Versioned notes: [release-notes/ref-0.5.164.md](release-notes/ref-0.5.164.md).

Release 0.5.161 (2026-11-24): Economy counts sales, and the Current listing of the Sell tab shows the earnings, the vendor comparison, the loss of a failed auction, the units that cover the deposit and a warning for a cheap item (0.5.157 to 0.5.161). Versioned notes: [release-notes/ref-0.5.161.md](release-notes/ref-0.5.161.md).

Release 0.5.156 (2026-11-23): Market history from the player's own sales with a best sale, and a scan price for every item (0.5.155 and 0.5.156). Versioned notes: [release-notes/ref-0.5.156.md](release-notes/ref-0.5.156.md).

Release 0.5.154 (2026-11-23): weapon masters on the map with a skill tooltip and a map menu with every display switch (0.5.152 to 0.5.154). Versioned notes: [release-notes/ref-0.5.154.md](release-notes/ref-0.5.154.md).

Release 0.5.151 (2026-11-23): sorting by column in every window with columns, sorting of the Titan panel list, and tabs in the Gathered items view of Statistics (0.5.147 to 0.5.151). Versioned notes: [release-notes/ref-0.5.151.md](release-notes/ref-0.5.151.md).

Release 0.5.146 (2026-11-23): Economy by character and the personal auction price history in Market history (0.5.145 and 0.5.146). Versioned notes: [release-notes/ref-0.5.146.md](release-notes/ref-0.5.146.md).

Release 0.5.144 (2026-11-22): the core with the Statistics panel, Economy window, sales ledger and market history, plus the menu hook for modules. Titan Gathered Discovery 0.1.5 (standalone module, own version line) is merged to main; its ZIP is attached to the GitHub release and it is not on CurseForge. Versioned notes: [release-notes/ref-0.5.144.md](release-notes/ref-0.5.144.md) and [release-notes/ref-discovery-0.1.5.md](release-notes/ref-discovery-0.1.5.md).

Discovery 0.1.0, 2026-11-20 (branch feat/discovery-module, not merged to main): the standalone data-collection module TitanGatheredForever_Discovery is complete in nine milestones (see [the plan and its execution record](plans/plan-discovery-module.md)) and installed locally with `tools/install.py --standalone-only`, verified byte for byte against its source (the installed folder additionally holds the LICENSE that the package adds). It has its own version line, is listed in catalogue/standalone-modules.json and is not part of the published set; the core stays 0.5.108 and is unchanged, and the live core folder matches its source. Automated results: the Python suites (131), five Lua suites for the module (consent and runner, collectors, comparison, view and statistics, scans, export) and Lua 5.1 compilation pass. The standalone package (35 files, 63 kB) builds with its index and checksums. Not done: no live acceptance (the game was running during the installation and must be restarted to load the new folder), no push, no release, no CurseForge upload. Open live checks are listed in [book-wow-forever-validation.md](book-wow-forever-validation.md) and [plans/plan-live-verification-and-optimization.md](plans/plan-live-verification-and-optimization.md).

Release candidate 0.5.143 (2026-11-22) is installed and byte-verified against the source: Statistics panel in Professions (Attempts, Materials, Gathered items), Economy window with merchant sales (also Sell All Junk Items, proven by the bags), buybacks, equipment repairs, auction invoices, quest rewards and mob coin, the sales ledger with its mail log, and the market history panel in the Sell tab. The auction window is no longer resized (the ESC errors were caused by that). Versioned notes: [release-notes/ref-0.5.144.md](release-notes/ref-0.5.144.md). Open: live checks of the new windows in the checklist of plans/plan-live-verification-and-optimization.md.

Folder migration update 0.5.84 is installed and byte-verified. The canonical development directory is titan-gathered-forever and fourteen TitanGatheredForever runtime folders/manifests. All four projects now keep their own artwork/v1 directory and artwork/index.json outside runtime. All seventeen original designs and PNG variants are retained byte-for-byte. Unchanged runtime projects retain Command History 0.1.7, Approx DPS 0.1.18 and Target Ranger 0.1.7; their development/artwork moves are packaging-only changes.

Gathered passes 98 Python tests plus its full Lua suites and compilation. This includes legacy-folder, raw saved-file, enablement, conflict and rollback regressions. Other projects pass their existing suites. These are automated results, separate from the full-restart/live persistence checklist. The migration keeps original saved table keys and the old Gathered namespace alias.

Installation evidence: all 136 runtime files across seventeen addons match the new packages. 4 original account/character saved files match their new-name copies byte-for-byte, and every inspected AddOns.txt matches the expected name migration while retaining enablement values. Source originals and installer logs are retained outside Git at `<addons-dir>/.folder-rename-backups/migration-81m8sep7`. All five development roots and their artwork indexes were verified after moving. Full-restart/live acceptance remains pending; no GitHub or CurseForge publication was performed.

### Previous installed names (historical state before this migration)

The current installed version is 0.5.83 with the official public name Titan Gathered Forever. On 2026-11-16 the user requested stable versions without alpha/beta suffixes for every addon. All four local projects are installed and verified against their runtime ZIPs: Gathered 0.5.83 (91 files), Command History 0.1.7 (12), Approx DPS 0.1.18 (30) and Target Ranger 0.1.7 (3). All seventeen addon manifests have own-folder IconTexture metadata and their own original emblem. Existing internal names, SavedVariables are preserved.

Gathered's 88 Python tests and full Lua suites/compilation pass; Command History and Approx DPS pass their own suites and compilation. Target Ranger has runtime allowlist, stable-version, texture and LuaJIT compilation checks, plus verified package and installed file sets; these are not live behavior tests. All four installers previewed before applying and retained previous folders. Latest Gathered backup: `Interface/.tgf-v3-backups/candidate-t57ky2ru`. A full restart and visual checks of addon-list icons, launcher icons and the new official product title remain pending. No push, release publication, CurseForge upload or website change was performed.

The complete built-in imagegen artwork collection contains eighteen designs in branding/v1, with prompts and inventory.json. `dist/Titan-Addon-Art-v2.zip` is the complete 79.5 MiB collection; the earlier fifteen-design ZIP remains unchanged. Full-size PNGs, 1024px logos, 400px avatars, 64px previews and uncompressed 32-bit game textures are included.

### Earlier artwork installation (superseded version and scope)

Artwork update 0.5.82-beta is installed and byte-verified: all 91 packaged runtime files across fourteen addons match the source candidate with no extra runtime files. Previous candidate: `Interface/.tgf-v3-backups/candidate-qgp1nmyo`. All 87 Python tests, all Lua suites, catalogue checks, deterministic icon checks and shipped Lua 5.1 compilation pass. Each addon has an original own-folder IconTexture; the core's Titan and minimap buttons use its new emblem. Source evidence for IconTexture is the Forever branch of Blizzard_AddOnList/AddonList.lua, inspected 2026-11-16. A full client restart is required; actual AddOns-list, Titan and minimap rendering remains unconfirmed.

The coordinated fifteen-design artwork set in branding/v1 also includes Titan Command History. That companion is updated to 0.1.6-alpha, passes its 35 Lua checks and compilation, and has all 12 runtime files installed and byte-verified. Its installer retained the previous copy at `AddOns/.TitanCommandHistory-backup-1794851316051270000`. PNG masters, 1024px logos, 400px avatars, 64px previews, uncompressed game textures and built-in image generation prompts are retained outside runtime. No source push, CurseForge upload, release publication or website change was performed.

### Historical implementation snapshot (superseded versions and installation counts)

The installed development candidate uses manifest version 0.4.10-alpha and the short panel caption TG3 Forever - v0.4.10. All 57 allowlisted runtime files across the shared core, twelve profession addons and Auction Items match the source package byte-for-byte, with no extra installed files. Previous folders are backed up at `Interface/.tgf-v3-backups/candidate-8yyuttu1`. `python3 tools/check.py` passes all Python and Lua suites, catalogue validation and Lua 5.1 compilation. Titan headings and profession menu labels use bright gold (#FFD100). Learned profession names and ranks use four percentage bands against the current maximum. Actual world-vein tooltips now have a guarded native Object callback for readable object IDs identified in mining history, with zone and character scoped complete sample counts, observed percentages and quantities. The screenshot verifies the previous version's running panel; live acceptance of the new native tooltip remains open. Run `/reload` for the Lua change; if the version caption is stale, restart the client to reread manifest metadata. No source push, release publication or hosting changes were performed. The 0.4.6-alpha update adds a divider above explanatory text on world vein, world-map pin and minimap pin tooltips. The 0.4.7-alpha update adds a divider above the Titan Panel hover footer.

Implemented features include profession action counters, crafting/cooking production, fixed-reagent recipe planning, manual JSON export/reconstruction, faction-aware flight points, the small icon appearance window and the PvP Board with outdoor kill spots. Each is integrated with independent settings and preserves earlier acquired history. The PvP client totals, rank functions, honor events and death-recap attribution still require live Forever-client acceptance. The user should run `/reload` to load this Lua-only update. See the focused plans for API evidence, review findings and regression fixes.

Map markers use exact recorded/projected coordinates and original WoW artwork. World-map materials, minimap materials and flight points have separate size/shape/optional Thin gold outline settings. Mining prefers ore rather than a covering byproduct; all output quantities remain in statistics. Legacy byproduct observations are retained, and unmatched standalone points are not guessed into ore.

Catalogue evidence remains partial: 532 supported items, 1,973 combined recipe records and 23 Fishing materials. The four-table public crosscheck labelled 1.60.1.70862 reproduces all 1,971 base facts, while the mirror extraction build remains unknown. Completeness is false; 456 legacy IDs, 11 producer associations, output-free enchantments and live obtainability remain open.

## Live feedback and open work

- The user confirms the icon configurator works and the revised borderless/exact-position map appearance improved. Optional outlines were subsequently changed from white to gold at their request.
- The user confirms shared Linen Cloth visibility works across First Aid and Tailoring. Cloth artwork currently looks correct; leave the earlier clipping/overlap report under observation without a speculative texture/offset change.
- A later screenshot confirmed overlapping report titles, descriptions and rows. The user confirms the compact report list changed, then requested per-item lifetime loot/gather occurrence totals in addition to quantities. The occurrence correction is covered below; detailed live event and layout acceptance remains open.
- Real-client action/production event order, bank readiness, clipboard export round trips, native flight styling and full persistence/combined-character flows still need the live checklist.
- Catalogue coverage and availability are separate evidence work; current checks do not certify all server content.

## Standing deployment preference

Automatically install each completed, verified runtime update into /Applications/World of Warcraft/_forever_/Interface/AddOns using tools/install.py, retaining backups and checking installed bytes. This is recorded in AGENTS.md and .cursor/rules/automatic-live-install.mdc. Preserve SavedVariables, other addons and the user's control of the running game. Use /reload for Lua-only updates and a full restart when new files/assets require it. An identical verified installation does not need another backup/replacement.

The latest 0.4.2-alpha candidate is retained in the client; the immediately preceding folders are backed up under Interface/.tgf-v3-backups/candidate-yndg5ybt. No account data was committed or edited directly, and no hosting change or new release tag was created.

## Implementation and installation history

### Expandable lifetime sources, 0.4.2-alpha

Replaced joined lifetime chance summaries with a compact parent material row and dedicated plus/minus expansion. Every source has a separate label, percentage and hits/samples. All source groups are retained, including more than three; continuation pages repeat the parent material, and the clicked material stays anchored to visible evidence. Collapsing clamps page bounds. Unknown evidence has no expander. Combined percentages continue to use summed complete trials, while item quantities and stored acquired/produced evidence stay unchanged.

The full checker passes 408 checks and all Lua 5.1 compilation. Independent review found no critical/important issue. Very long labels are height-bounded; full source actions/labels remain available through the item menu. Automated tests do not certify client font rendering. Safe installer preview/apply completed; all 57 installed runtime files across fourteen addons match the 0.4.2-alpha package byte-for-byte. Backup: Interface/.tgf-v3-backups/candidate-yndg5ybt. Run /reload for live acceptance.


### Interface refinements installed, 2026-11-09

Replaced the lifetime last-location column with up to three separate source/zone observed drop chances and hit/sample denominators; the full click menu remains available. Removed unnamed numeric source labels. Crafting/cooking now uses compact columns and completion percentages alongside attempts, completions, matched operations and items. Bonus/multicraft percentages retain readable-field denominators; Unknown stays explicit. Quantities, receipts, acquired/produced history and export semantics are preserved.

Item totals appear only when both bags and bank contain the item. Panel counts omit totals, use compact slash separators and keep zero-display behavior. The panel caption is TG3 Forever - v0.4.1. Supporting tooltip/menu notes use small fonts; original tooltip fonts restore on clear. Flight menu explanations are removed. Record PvP lifetime history independently controls new addon kills/deaths and spots, retaining historical observations and native totals.

Flight points use green for interaction-confirmed visits, amber for explicit undiscovered flags and gray for unconfirmed discovery. Only the Current taxi node during a flight-master interaction is persisted per character. Previous visits cannot be reconstructed and require another observed interaction. Tracking exists before the world map loads and remains active with flight display off. Native pin tint updates and click handlers survive decoration/removal. Two lifecycle issues found during independent review were reproduced and fixed with regressions.

Verification: 405 checks, shipped Lua compilation and clean whitespace checks. Safe installer preview/apply succeeded; all 57 runtime files match source across fourteen addons. Backup: Interface/.tgf-v3-backups/candidate-eqi9ea04. Live acceptance is deferred; /reload loads this Lua-only update.


### Lifetime acquisition occurrences installed, 2026-11-08

After confirming the compact report list changed, the user requested the lifetime number of times each item was looted or gathered. The report previously exposed acquired quantity without a per-item source occurrence total. Added Times obtained beside quantity: one occurrence per item per observed source receipt, including partial loot. Additional stacks or partial deliveries within that receipt do not add another occurrence. Empty outcomes and failed casts do not create item occurrences. Casting actions, completed-source samples and crafted output remain separate.

History stores additive per-item acquisitions and acquisitionsIncomplete fields. Legacy migration recovers completed-source item hits plus retained positive partial/invalidated receipts, without counting valid completed receipts twice. Because old partial receipts may have expired, legacy counts remain lower bounds: N+ when some evidence remains, otherwise Unknown. Reloads retain the migrated counters; current/combined views sum counts and propagate uncertainty. Receipt deduplication retains the existing bounded 1024-source history limitation. The acquired-item JSON export includes both fields additively within schema 1; production items do not receive acquired-source counters.

The initial regression failed because occurrence counts were missing. Four new history tests cover partial deliveries, complete duplicates, migration/unknown history, reload, receipt eviction and combined uncertainty. Report/export regressions cover distinct columns, lower-bound display and acquired-only fields. All 372 checks (76 Python,296 Lua), shipped Lua compilation and whitespace checks pass. Independent review found no important or critical issues. Real-client occurrence semantics and event timing remain a live acceptance gate.

Installer preview and apply completed; all 56 runtime files across fourteen addons match source exactly, with no extra installed files. Previous folders are backed up under Interface/.tgf-v3-backups/candidate-bqc6q0b1. No SavedVariables were edited directly. Run /reload and compare Times obtained with quantity after looting/gathering. Version remains 0.4.1-alpha; no commit, source push, tag or publication was performed.

### Compact report layout installed, 2026-11-08

User screenshot showed Lifetime materials, Observed chances and Profession actions rendering on top of one another. Reports.Show kept every report visible at nearly identical positions. The user approved exclusive report visibility, compact columns and wrapped source descriptions. Opening a report now hides the others, including the production report, while retaining each report’s character scope, profession filter and page.

The window is now 960 by 560 with 930 pixels of content width. Lifetime columns separate material, obtained quantity, crafted quantity and last obtained location. Chances separate material, observed percentage, hits/samples, obtained quantity and source/zone. Actions separate all outcome counts and recording start; stopped results and gaps remain explicit in the description. Production retains its detailed result format. Reusable rows measure wrapped text and paginate within the content area above the footer. Extremely long text is bounded within a page; item tooltips and source menus remain available. Statistics, SavedVariables and item/source identities were not rewritten.

A lifecycle regression reproduced the overlapping windows before implementation. The ten report scenarios now cover exclusive visibility, retained report state, column values, acquired/crafted separation, wrapped long names/sources, all-entry pagination, empty views and bounds, native item hover and production detail interactions. Full verification passes 366 checks (76 Python,290 Lua), shipped Lua compilation and whitespace checks. Independent review found no actionable issues. Live font wrapping, readability and native interaction acceptance remain pending.

Installer preview and apply completed successfully. All 56 runtime files across fourteen addons were byte-verified against source, with no extra installed files. Previous folders are backed up under Interface/.tgf-v3-backups/candidate-38za0z8r. Run /reload, then open the reports in succession and inspect the new columns. Version remains 0.4.1-alpha; no commit, push, new release tag or publication was performed.

### Shared material visibility installed, 2026-11-08

User screenshots and follow-up testing showed that Linen Cloth spots could be independently hidden under First Aid and Tailoring. Ordinary material loot is recorded under each consuming profession, and the old item filters were also keyed by profession. The user approved one shared visibility setting per item, accessible from either submenu.

Added item-ID-keyed visibility preferences and shared checkbox/bulk callbacks. Show all and Hide all apply globally to materials in that submenu; profession-wide switches remain independent. Any explicit legacy hidden material migrates to hidden globally unless a shared choice already exists. Later shared choices survive reloads. Existing spot records, coordinates, counts, history and collection while hidden remain intact. This correction does not deduplicate overlapping markers or establish a texture-clipping cause.

The new regression failed before implementation because hiding First Aid cloth left Tailoring cloth visible. Three new integration scenarios cover both submenu paths, shared bulk actions, mixed legacy settings, reload persistence, independent profession gates and continued recording/history while hidden. All 363 checks (76 Python,287 Lua), shipped Lua compilation and whitespace checks pass. Independent review found no actionable issues.

Installer preview and apply completed; all 56 runtime files across fourteen addons were byte-verified against source with no extra installed files. Previous folders are retained under Interface/.tgf-v3-backups/candidate-p1l5kps8. No SavedVariables were edited directly. Run /reload, then toggle Linen Cloth under First Aid and Tailoring to validate the shared live behavior. No commits, source push, version tag or publication were performed.

### Gold icon outlines installed, 2026-11-08

User requested a gold optional border instead of white while taking more time to test the artwork-clipping issue. The existing transparent outline textures are tinted gold (1,0.82,0,1), and the configurator now labels the enabled option Thin gold. No shape, size, thickness, background, item texture or preference changes.

All 360 checks, shipped Lua compilation and whitespace checks pass. Installed and byte-verified all 56 runtime files; previous folders are backed up in Interface/.tgf-v3-backups/candidate-7untgdf_. Run /reload to load the gold tint. The reported artwork clipping/offset remains unresolved: direct computer inspection timed out, and further user testing/current screenshot evidence is pending. No speculative cropping fix was deployed.

### Mining marker identity correction

User reported a vein displaying stone instead of ore. Confirmed that active Sources.Record mapped every mining output at the same coordinates, whereas the older Gathering.Finalize path already preferred primary ore. The active path now selects one canonical mining resource by the existing module priority before recording the map pin. All ore, stone and gem quantities remain in history and source statistics. Unknown stone-only receipts do not create guessed ore markers; partial reopenings can later record the observed ore.

For saved data from earlier candidates, Gathering.List suppresses overlapping Mining byproduct pins only where a recorded primary ore lies within the existing 0.0025 merge radius. Original observations, counts and unmatched standalone material locations remain stored. Ordinary Loot recording and known scarce-resource fallback remain supported. Tests reproduce loot-order overlays and legacy display before the fixes; coverage includes partial loot, statistics retention and generic locations. Independent review found no important issues. All 360 checks (76 Python,284 Lua), shipped Lua compilation and whitespace checks pass. Installed the fix and byte-verified all 56 runtime files; previous folders are retained under Interface/.tgf-v3-backups/candidate-gff7901y. SavedVariables were not edited directly. Run /reload before mining to validate the live marker.

### Icon appearance configurator installed, 2026-11-08

User requested a small native window and confirmed separate settings for world-map materials, minimap materials and flight points. `/tgf icons` or Titan menu > Icon appearance opens the draggable window with sample previews, 12–40 px size controls, Circle/Full image choices and an optional thin white outline. Full image retains all source artwork; a larger circle still crops corners. Apply saves and refreshes all maps; Cancel/close discards unapplied changes; Reset group changes only its draft. Existing styles remain the defaults, saved locations do not move, and no item artwork is replaced.

Added normalized persistent settings, reusable masks and alpha-only outline assets, renderer size/shape wiring and reversible native flight-marker scaling/masking. Native provider ownership and click handlers remain intact. Independent review found diagonal square/outline minimap overflow; a failing regression preceded shape-aware containment. All 356 checks (76 Python,280 Lua) and shipped Lua compilation pass. No deferred findings. Actual UI, native flight-provider timing and readability require the new live checklist.

Installed the verified candidate into the live Forever AddOns directory. All 56 runtime files across fourteen addons match source exactly; previous folders are retained in Interface/.tgf-v3-backups/candidate-oviso3fq. Restart WoW fully because the update adds IconConfig.lua and two outline textures, then open `/tgf icons`. SavedVariables were not edited directly; only Apply in game saves appearance preferences. No version tag or publication created.

### Borderless flight points installed, 2026-11-08

User requested removal of the green square flight-marker border. Removed addon outlines from both custom flight markers and reused native markers; native artwork keeps its original shape. Discovery remains explicit in tooltip words, with faction filtering, undiscovered locations, native-marker deduplication and normal native click behavior preserved. This supersedes the earlier discovery-border color design. Gathering images remain circular and borderless.

Border-absence regressions failed before implementation; all 337 checks and shipped Lua compilation now pass. Updated the live Forever addon folders and verified all 53 runtime files match the candidate exactly. Previous folders are backed up in Interface/.tgf-v3-backups/candidate-6e26bqcx. SavedVariables and enablement were preserved. Run /reload for the next visual test; visual acceptance remains pending.

### Circular material icons installed, 2026-11-08

User confirmed the borderless exact-position map appearance and requested circular material images. Added only a circular alpha mask to gathering icons in PinStyle.Apply; no filled plates, rims, shadows or coordinate offsets return. World-map/minimap icons share this style. Flight icons and their separate discovery-status outlines remain unchanged.

The revised mask/pooling regression failed before implementation and passes afterward. All 337 checks and shipped Lua compilation pass. At explicit user request, installed the current candidate into the live Forever AddOns folder and verified all 53 runtime files match source exactly. Previous fourteen addon folders are backed up under Interface/.tgf-v3-backups/candidate-wn98hwjs. SavedVariables and enablement remain unchanged. Use /reload to load the revised Lua; visual acceptance is pending.

### Updated live candidate installation, 2026-11-07

At the user's explicit request, installed the current 0.4.1-alpha development candidate, including FlightPaths.lua and the dense-map icon correction, into /Applications/World of Warcraft/_forever_/Interface/AddOns. Ran all 337 checks successfully first, previewed, applied through tools/install.py, then verified all 53 runtime files across fourteen folders match the source candidate exactly. All fourteen previous v3 folders are retained under Interface/.tgf-v3-backups/candidate-7g6z4a3t. SavedVariables, addon enablement, Titan Panel and previous-generation addons were not changed.

WoW was running, so the installed files are updated on disk while the current session may still execute the earlier code. Restart WoW before live acceptance. This supersedes earlier notes that the flight feature and icon correction were not installed. No in-game result, version tag or published release is claimed.

### Reported dense-map pin correction, local candidate

User screenshot showed material icons spread into rows with oversized joined gold backgrounds. Confirmed PinStyle.Offset was deliberately moving co-located icons in both renderers; new coordinate/count regressions failed before removing those offsets and pass afterward. Default pin styling now draws only the source image, preserving alpha without circular cropping, filled rim discs or shadows. The flight feature retains status colors through a thin edge-only frame with a transparent center.

The user confirmed keeping WoW's existing material images without added borders. Source alpha is preserved; any opaque background within the native artwork remains part of that artwork. No replacement cutouts are needed under this clarified scope. Independent review found no important defects. A further zoom regression exposed a status outline shrinking below one UI pixel; proportional edge sizing fixes it. Full verification passes 337 checks (75 Python, 262 Lua), all shipped Lua compilation and whitespace checks. No installed game files or saved observations changed.

### Faction-aware flight points, local candidate

User requested all flight-master locations, including undiscovered routes, filtered by character faction and with discovery indicated by border color. Added independent Flight points menu and persistent toggle, live C_TaxiMap map nodes, Alliance/Horde plus neutral filtering, and green/amber/gray discovery borders with text tooltips. Current API availability defines coverage; unknown discovery is not classified as undiscovered.

FlightPaths.lua owns a separate world-map overlay, works without gathering/profession modules, pools markers and decorates matching native flight pins without replacing their click handlers. Disabling it restores native marker appearance. World, faction, taxi-status, map/canvas and zoom changes refresh the display. No node/discovery store, acquisition history or source-policy changes. This feature has not been copied into the running client; the earlier installed 0.4.1-alpha remains unchanged. Independent review found first-layout readiness and stale native-tooltip cleanup issues; both were reproduced with failing tests and fixed. Final verification passes 336 checks (75 Python, 261 Lua), including 19 focused flight cases and 54 host scenarios, plus all shipped Lua compilation.

### Live candidate installation, 2026-11-07

At the user’s explicit request, installed the latest local 0.4.1-alpha candidate into /Applications/World of Warcraft/_forever_/Interface/AddOns using tools/install.py after a clean 316-check run and preview. All 52 runtime files across fourteen folders match the current source candidate byte for byte, with no extra files. This was the first installation under the TitanGatheredForeverV3 folder names: all fourteen existing TitanGathered2 folders remain. SavedVariables and addon enablement were not changed.

WoW was running during this additive installation. A full client restart is required before testing the newly added folders. Disable the old TitanGathered2 generation and enable the v3 core and desired optional modules with Titan Panel. In-game loading and behavior have not yet been observed. The installer created Interface/.tgf-v3-backups/candidate-o63u1qkp; it is empty because no v3 folders existed to replace. No publication or release tag was created.

### Catalogue reconciliation, evidence-backed local pass

Read-only installation metadata reports 1.60.1.70862; the captured dataset's target stays 70790 with unknown extraction build. Pinned Data.lua commit 541dd23afba02f915a822d11acb19fd4c24df83e matches all 1,971 base numeric facts. Neither it nor its generator supplies an exact build. A separate offline reconstruction from four public Wago CSVs whose response filenames identify 1.60.1.70862 matches every base fact. Pinned hashes and an offline verifier preserve that scoped evidence without relabelling the mirror.

Fishing now includes seven more direct-reference materials: Oily Blackmouth, Firefin Snapper, Deviate Fish, Stonescale Eel, Raw Winter Squid, Darkclaw Lobster and Large Raw Mightfish. Its 23 materials load independently of Alchemy/Cooking. Global counts remain 532 items / 1,973 recipes. All 128 inherited memberships remain with repaired local provenance; 11 cross-profession output associations are review candidates, not removals.

Added deterministic reconciliation.json and tools/audit_catalog.py for build distinctions, provenance, unresolved IDs, coverage gates and nonexecuting source verification. Review reproduced source-overwriting file aliases and inconsistent audit/generator validation. Shared validation, output protection and a generator preflight guard resolve both.

Full verification: 316 checks (75 Python, 241 Lua), shipped Lua compilation and pinned-source/report checks. Milestone 6 remains open: 456 unresolved IDs, producer associations, output-free enchants, obtainability and wider useful-item scope need evidence. No game files, SavedVariables, hosting or releases changed. Follow the reconciliation playbook and live gates.

### Statistics export, local candidate

Added schema-1 JSON snapshots with current/combined selection, explicit character identity opt-in and a manual-copy window opened through `/tgf export`. Exports whitelist aggregates, source eligibility policies, zero/partial observation distinctions, action outcomes, production quantities/distributions and known-field proc denominators. Names/GUIDs are off by default, with no raw receipts, coordinates, arbitrary labels or inventory data. Combined summaries sum eligible counts; unknown starts remain unknown.

Snapshots remain fixed while copying and reset identity on hide. Large payloads use numbered checksum/byte-count envelopes. `tools/read_export.py` reconstructs and validates JSON framing/version/selection and part integrity, rejecting incomplete/mixed/duplicate data without overwriting files. It does not import, send data or certify statistical semantics. The format reference and live checklist document the workflow.

Review found identity lookup traversing unsupported future stores; a failing regression preceded the fix. Additional checks cover malformed version-label privacy, finite-number parsing and UTF-8 boundaries. Full local verification: 288 checks (48 Python, 240 Lua), including 14 export, seven copy-window and 53 host scenarios, plus shipped Lua compilation. No installation, publication or clipboard validation performed. Known minor: truncation blocks Select text but native manual selection can remain possible; rejected parts must not be used.

### Contextual crafting assistance, local candidate

Added on-demand live recipe planning in `Crafting.lua` and a six-row native reagent window in `CraftingView.lua`. `/tgf recipe <recipeID> [operations]`, native selection, Titan menu, production details and known recipe examples provide entry points. Plans aggregate repeated item slots and show required/available/missing quantities, material-limited operations and freshness for the selected Bags or Bags + Bank scope. Unknown inventory and complex required choices withhold the overall estimate. Optional reagents are excluded, and material limits do not certify skills, tools or cooldowns.

Native reagent tooltips add at most two short selected-recipe lines. Source hints prioritize larger personal samples; source menus expose saved positions separately from complete loot trials. Map pin and chance-report labels explicitly distinguish source/zone observations from probabilities at a coordinate. No bulk recipe catalogue is loaded and planning itself changes no acquired/produced history, actions or map data.

Independent review exposed an incorrect slot enum repeated by the fixtures and stale planner results after disabling a profession; corrected API-shaped fixtures failed before both fixes. Native rank selection now follows the highest learned schematic, while explicit IDs remain exact. Full checker: 258 checks, including 16 calculation/API, five planner-window and 52 host checks, plus shipped Lua compilation. No installation, publication or live-client validation performed. Follow the contextual-crafting checklist before release.

### Crafting and cooking production, local candidate

Added `Production.lua` with separate schema-1 per-character recipe aggregates, 1024 recent cast receipts, observed-start requirements and dedicated result-event attribution. `/tgf production` reports completed casts separately from matched result operations, observed output quantities/distributions and explicit proc-field denominators. Recording controls are independent of acquired history, gathering actions and map display. Tooltips and lifetime rows show crafted quantities separately; production does not enter loot-source samples or maps.

Pinned Forever metadata establishes recipe/profession/result API shape. Missing, protected, unsupported or ambiguous data is excluded. Recent sealed casts block post-gap attribution; first-craft rewards and secondary outputs arriving before primary binding are omitted. Explicit recraft/dummy/gathering/enchant/salvage recipe flags are excluded; recrafts that reuse ordinary identities remain a live acceptance concern. No complete coverage or server probability claim is made.

Independent review identified delayed-result misattribution across gaps and missing recraft flags; both were reproduced with failing tests and fixed. Full verification: 232 checks, including 18 production, 47 host and seven report checks, plus all shipped Lua compilation. No installation, publication or real-client execution was performed. Follow the new production checklist before release.

### Profession action counters, local candidate

Added schema-1 per-character action storage, bounded cast receipts and independent recording for Mining, Herbalism, Skinning, Fishing and Disenchanting. `/tgf actions` and its menu entry open a third native report with current/combined selection, profession filters and first-observation coverage dates. Counts distinguish attempts, completions, failures, interruptions, stops without confirmed results and unresolved observations. Fishing launch is not a completion; a confirmed fishing-loot window is required. Source rates, quantities and map observations remain independent.

Reloads, world transitions and recording-policy changes seal old receipts. Disabled modules retain existing totals. A regression prevents late old fishing events from invalidating the current catch. Full local checker: 208 checks, including 14 action checks, 42 host scenarios and six report scenarios, plus shipped Lua compilation. No live installation or real-client validation was performed. The pinned Forever UI source establishes handler payloads but not the exact installed build or Fishing lifecycle; follow the new validation checklist before claiming reliable live coverage.

### Safe candidate installer

Milestone 1 adds `tools/install.py`: explicit Interface/AddOns destination, preview by default, runtime-only candidate staging through the package allowlist, retained backups outside AddOns and rollback on installation errors. Unrelated addons, previous-generation folders and SavedVariables are preserved. The release playbook documents development, preview/apply, recovery and live validation. Twelve temporary-directory installer tests pass; full verification is 189 checks plus Lua 5.1 compilation. No real-client installation or runtime addon changes were performed.

### Decisions

- User authorized autonomous execution. Default auction scope is curated useful items with specific reasons; no live pricing or auction automation.
- The source copy originally had no Git metadata. The user subsequently requested a public GitHub repository: initialize the installed core as the repository, preserve `.work/original-addon.zip` locally and exclude unrelated addons.
- Installed game metadata confirms 1.60.1.70790, wowf; an earlier observation independently records interface 16001. Titan 9.3.5 and Gathered 0.2.0-alpha are now installed. Retain an explicit in-game verification gate for the new package.
- LuaJIT supplies Lua 5.1 semantics. Do not use the installed Lua 5.5 parser as a release gate.
- Bank inventory uses Forever's tab metadata, not the copied addon's old counting assumptions. Persist complete personal-bank snapshots by player GUID.
- Imported numeric recipe facts are from a documented Forever client-table mirror. Its exact extraction build is unspecified; completeness and live obtainability must remain unverified. Do not promote that evidence into a release-completeness claim.

### Historical modular alpha 0.4.1 baseline

The user clarified that the original independently enabled profession-addon architecture must be preserved. The earlier combined-addon alpha was an agent decision and has been superseded.

- Shared core plus twelve profession addons and a separate optional Auction Items addon. Original six profession folder names are restored with new generated code.
- Core data is metadata only. Disabled addons load no item/recipe tables. Registered module records are deduplicated into a cached active index; recipe counts and two examples replace bulk runtime recipe tables.
- Bank controls Total automatically; there is no independent Total setting. Bags-only mode also hides timestamps and bank-only rows and suspends bank scans. The user clarified that unavailable counts must also display zero, regardless of bank visits. Total sums the displayed Bags and Bank values; scan status stays internal without fabricating observations. Bounded bank-readiness retries and `/tgf status` scan diagnostics are included.
- Saved game state now confirms three actual herb observations in Mulgore. Fixed world-map icon shrinking under canvas zoom and added related-map projection. Added nearby minimap item icons with movement, zoom, rotation and independent world/minimap visibility switches. World-map visibility is now directly confirmed by the 0.3.6 live diagnosis below; nearby minimap visibility remains pending.
- Fixed delayed loot-source metadata being ignored between `LOOT_READY` and `LOOT_OPENED`. A regression plus collector-to-map check confirms a supported herb records and draws its item icon. Live reproduction remains pending. Mapping status and optional debug traces identify missing cast/position/source/loot stages.
- Added a saved `Debug mode` menu checkbox, off by default. Diagnostic logging is gated; `/tgf status` explicitly prints a report, while ordinary refresh/paging/configuration actions stay silent.
- Restored colored TGF v3 sections, learned professions with current/max rank, and native item rarity colors for material names. In 0.3.1, fixed-length dash separators are replaced by resizing texture rules, including a break between learned skills and material columns. Repeated title headers are removed. Labels, profession uses, recipe names, use explanations and freshness/help notes have distinct colors.
- Added personally observed Mining/Herbalism spots on the world map with resource icons, nearby-resource merging, persistence and a 500-point limit per map. A master switch plus profession switches stop recording and hide pins while retaining saved data. Module/category disabling also suppresses its spots.
- `Other` was the combined non-profession-use category. It has been removed from the professions menu; the explicit Auction Items addon is configured separately.
- `dist/TitanGatheredForeverV3-0.4.0-alpha.zip` is the full bundle. `dist/modules/` contains fourteen independent core/module downloads per version. Packaging core alone cannot overwrite the bundle.
- Current verification: 177 automated checks pass: 28 Python, 17 inventory/catalogue, 38 host/tooltip, six optional-addon, eight presentation, 21 legacy gathering, nine lifetime/rate, 15 source collection, five report-window, 14 world-map, eight pin-style and eight minimap checks. Every shipped Lua file compiles with Lua 5.1 semantics.
- Removed a legacy misclassification that put Linen Cloth in Mining. Remaining inherited producer associations and partial Fishing membership are explicitly alpha data limitations, pending a full source audit.
- Direct Chrome inspection confirms the live Titan Gathered website and its separate module downloads. The prior RRsoft result came from the browsing service and was stale or mismatched, not evidence of a live redirect.

### Previous autonomous alpha pass

- Runtime discovery: installed build confirmed; no game files modified.
- Baseline: original addon archived; 767 old rows (708 unique IDs) inventoried.
- Source acquisition: 1,971 output-producing recipe records captured from the Forever data mirror. Recipes with no conventional item output still require separate coverage.
- Initial implementation: a combined-addon alpha was produced, then replaced by the modular alpha above after the user's correction. Original source remains under ignored `.work/legacy/`.
- Data: 532 canonical item IDs, 1,973 recipe records, all 15 initial enchanting omissions represented. Of 708 legacy IDs, 252 appear in the current evidence and 456 remain unresolved. There are 280 IDs absent from the original tables. Unresolved entries are not silently promoted or declared unavailable.
- Initial automated validation: 9 Python tests, 17 catalogue/inventory tests, and 12 simulated host/tooltip integration tests passed. Current counts appear above.
- Independent final review: no confirmed blocking defect. Initial concern about all zero-capacity bank tabs was revised after checking Forever's bought-but-unequipped bank slots. Added a source-grounded safeguard for a placed bank bag with unreadable capacity, plus regressions for both cases.
- Superseded packages: 0.1.0 through 0.3.6 alpha. Use the modular 0.3.2 package above. No installation or publishing performed by this implementation pass.

### Implementation rulings and costs

- Use a LibDataBroker object and native context menu instead of retaining the old Titan XML/menu adapter. This reduces dependencies on deprecated APIs; the cost is that actual Titan registration timing and mouse-wheel forwarding still need host validation.
- The alpha includes captured Forever client-table recipe evidence while live obtainability remains unverified. The release catalogue must undergo the stricter reconciliation described in the design. This permits testing the runtime now; its cost is that some entries may be inactive or missing until live data is reconciled.
- Preserve the old source in ignored local archives rather than Git commits/worktrees because this project deliberately has no Git repository. The cost is that review/history depends on the retained archive and these records.
- Use per-character container snapshots rather than aggregate item counts. This excludes equipped gear and account storage and makes freshness explicit; snapshots remain last observations when the bank cannot be read.

### Pending release gates

- Test the new package with installed Titan on the real Forever client using `book-wow-forever-validation.md`.
- Pin the actual client UI-source revision and obtain a matching full recipe/material dataset with obtainability evidence.
- Complete coverage for output-free enchantments, gathering/camping uses, supply requirements and curated auction-use items. The current catalogue is an alpha baseline.
- Observe actual bank readiness and transfer timing, including unused purchased bank slots and immediate closure after transfers.
- Version 0.3.2 implements the clarified zero-display requirement without requiring bank visits. Live accuracy of bank observations remains a separate validation gate; `/tgf` reports blocking container/read conditions or caught API errors.
- Validate manual/autoloot event order, gathering-source correlation, pin alignment during zoom and gamepad interaction, and persistence across reload/relog. Pins record approximate player position, not exact node coordinates.

### Deferred review item

The test host simulates LibDataBroker; it cannot certify Titan's actual callback forwarding. Paging is also available through `/tgf next` and `/tgf prev`, and the manual checklist calls out the mouse-wheel check explicitly.

### 0.3.5 review

Independent review found no blocking issue and confirmed the scale/projection/rotation logic. A minor replacement-canvas lifecycle finding was fixed with a failing-then-passing regression. The full checker now passes 109 checks plus shipped Lua compilation. Live visibility remains unverified while the client is at login; no installed files were changed.

### 0.3.6 live map visibility fix

Verified installed 0.3.5 and inspected the running client. Data, icon frames, texture, geometry and opacity were valid; three icons remained visually absent in MEDIUM strata. Raising the real icon frames to HIGH immediately revealed all three herb icons on Mulgore. Applied that exact change to icon creation and added a regression assertion. The current session has the temporary fix; packaged 0.3.6 makes it persistent after installation/reload. All 109 automated checks and Lua compilation pass. No installed addon files were written. Minimap had no saved spots within range of the stationary player, so its nearby display is not yet live-verified.

### 0.3.7 icon styling and caption

The user approved a live preview of circular item icons with a thin golden border and soft down/right shadow. A shared helper applies the same native atlas styling to world-map and minimap pins, preserving frame reuse and zoom sizing. The panel caption now shows the installed addon version instead of a material count, removing its extra inventory-count loop. Counts remain in tooltips. Final checker: 116 checks plus Lua compilation. The preview is session-only until installing the new package.


### 0.3.8 Skinning and material visibility

Successful Skinning casts followed by taken Creature loot record supported skinning materials. Each distinct obtained material gets its own observation; overlapping Skinning icons are separated visually without changing saved coordinates. Mining and Herbalism retain their primary-resource selection.

The map menu now has Mining, Herbalism and Skinning switches plus material checkboxes grouped by profession, with Show all and Hide all actions. Individual material filters hide icons on both maps while retaining observations and continuing collection. Master/profession switches stop collection and hide spots. Preferences persist across reloads.

Recording requires an outdoor, non-instance context at both cast and finalization. World transitions cancel pending gathering. Instance, raid, PvP and scenario observations are excluded. Independent review found no blocking issue. Live Skinning event timing, multiple-material corpse loot, source correlation after a recent cast and visual separation remain acceptance checks.


### 0.3.9 configuration submenus

Reorganized the context menu using the same nested description pattern as the installed Titan Panel's `Titan_Menu.AddButton`. Top-level entries now open Display, Professions, Additional items, Gathering map and Diagnostics sections. All checkboxes live inside a section. Gathering map includes Visibility, Professions and Map materials submenus, with material filters still grouped by profession. Existing saved settings and callbacks are retained. A hierarchical menu regression checks parent paths while the existing callback tests verify toggles, persistence and filtering. All 127 checks and Lua compilation pass; live menu navigation is pending reload.


### 0.3.10 map category clearing

Added a TGF v3 spots button on the world map. Its menu identifies the displayed map and counts saved Mining, Herbalism and Skinning spots, including hidden records. Each category opens an explicit confirmation action; zero-count categories are informational. Clearing affects only that map ID and category, cancels matching pending gathering, persists the deletion and refreshes both map renderers. Map changes before confirmation prevent deletion. Projected child-zone observations require selecting their source zone. All 131 automated checks and Lua compilation pass. Live button positioning and map-menu interaction await reload acceptance.


### 0.4.0 crafter history and acquisition evidence

Added separate movable Lifetime materials and Observed chances windows, available in History and sources or through `/tgf history` and `/tgf chances`. Each defaults to the current character and offers a combined view, profession filters, paging and clickable source lists. Combined percentages use summed eligible samples. Lifetime filters include both known consuming professions and personally observed profession outputs, including uncatalogued fish and secondary drops.

Added Fishing catches, all obtained mining/herbalism secondary resources, supported ordinary corpse/container materials and rare-quality or better ordinary drops. Material-source pins can be controlled by each loaded profession and individual item. Enchanting collects input-item outcomes without map pins. Rare ordinary loot requires the Include rare loot setting; known materials retain their profession recording rules.

History recording, rare acquisition, each profession and ordinary loot can be controlled independently of map visibility. Map switches stop map writes, while enabled history can continue. Instance acquisition is retained in history and separate rate groups; instance map recording is blocked. Clearing spots preserves lifetime totals. Map hover information adds observed zone/source rates.

Item tooltips, including recipe-material item tooltips, retain bags/bank/total and recipe-use information and add current-character lifetime quantities, up to three observed source rates, or existing map coordinates when no complete samples exist. Rates show outcomes/sample counts; quantities and current inventory remain separate.

Independent review found and resolved statistical and attribution defects with regressions. Final automated checker passes 167 checks. Live acceptance still covers native windows, recipe hover contexts, fishing/disenchant timing, money-slot events and input identity. The new history cannot reconstruct earlier lifetime totals or server drop tables. See `plans/plan-wow-forever-history-and-sources.md` for rules and limitations.


### Public repository and release preparation

The user clarified the full product goal: lifetime statistics for every supported material and acquisition/production method, operation counts, contextual crafter assistance and later sharing/analysis. README.md distinguishes that goal from the published acquisition alpha and local action/production/planning/export candidate. Build-matched catalogue reconciliation and real-client acceptance remain pending.

Initialized source control inside the installed core as explicitly requested. Development JSON inputs moved to `catalogue/` to avoid the macOS data/Data collision and permit case-sensitive Linux builds. The generator reconstructs optional addon siblings from versioned inputs. Runtime files and saved game data are unaffected by that move.

The packager now stages a clean `dist/releases/0.4.0-alpha/` upload set: fifteen ZIPs, downloads.json and SHA256SUMS. Individual core and collection assets have unique filenames. A GitHub Actions workflow checks fresh source, creates the same downloads and publishes tagged releases. External GitHub creation currently fails because the CLI cannot connect to api.github.com; publication must be verified separately before claiming a live repository or release.


Release-preparation verification passes 169 checks. Fresh staged-source reconstruction regenerates all profession addons and reproduces the 17-file website download set byte-for-byte. Workflow YAML and an independent review pass. GitHub publication is blocked by api.github.com DNS resolution in the current environment; the local repository is prepared, but no remote publication is claimed.


### Official v3 name, 0.4.1-alpha

The official identity is Titan Gathered Forever v3, using TitanGatheredForeverV3 for the core folder, namespace and broker identifier. All thirteen optional addon folders and manifests use the same prefix. UI abbreviations use TGF v3; /tgf remains the command. Package filenames omit the redundant Forever segment because the new identifier already includes it.

The renamed saved table is TitanGatheredForeverV3DB. A non-destructive one-time migration tool preserves the previous data and refuses existing targets. No Git actions are part of this rename. The rename has been applied to the user's new development copy; the installed game copy has not been changed.


### Separate runtime from development content

The project now develops outside the game installation. All fourteen addon folders contain only game-required manifest files and artwork. Tools, tests, catalogue JSON, release notes, contributor guidance and prefixed documents moved to the collection root. Private archives and old repository metadata remain preserved in root .work; generated packages moved to root dist. The redundant core README/ignore files were archived privately.

Root commands and GitHub workflow paths were updated. A strict manifest-based regression verifies every addon folder's contents. The addon version remains 0.4.1-alpha because runtime behavior and packaged files are unchanged. All 177 checks and shipped Lua compilation pass; runtime/package hash verification accompanies this structural change. AGENTS.md was moved without changing its contents.

### Trainer and recipe vendor design, 2026-11-12

Design recorded in plans/plan-npc-sources.md. The classic-db 1.12.1 dump was downloaded to a scratch directory, pinned by commit and SHA-256, and a throwaway parse found 284 profession trainers and 230 recipe vendors with spawns. GPL-3.0 `LICENSE` and `NOTICE` were added. No runtime code, manifest or version changed, so nothing was installed.

### Trainer and recipe vendor feature, 0.4.12-alpha, 2026-11-12

Implemented per plans/plan-npc-sources-implementation.md: pinned seed generator and generated Data/NpcSeed.lua (190 KB, 458 NPCs: 247 trainers and 211 recipe vendors on continents only), NpcSources, NpcObserver, KnownRecipes and RecipeBrowser modules, world map and minimap pins, menu toggles with a profession filter, /tgf npc, /tgf recipes, and LICENSE/NOTICE packaging. All 86 Python tests and every Lua suite pass, including 14 NpcSources, 8 NpcObserver, 4 KnownRecipes and 4 RecipeBrowser checks, and all shipped Lua files compile with Lua 5.1 semantics. tools/check.py now closes stdin for its subprocesses after a LuaJIT compile step hung on an open pipe.

The candidate was installed with tools/install.py. All 64 installed files match the source candidate and all 14 manifests read 0.4.12-alpha. Previous folders: Interface/.tgf-v3-backups/candidate-zhwty_pc. New files and manifest entries require a full client restart.

Live validation (open, separate from automated checks):
- [ ] Pins appear on the world map and minimap at plausible positions; /tgf npc names a nearby trainer; /tgf npc swap fixes mirrored placement if needed.
- [ ] Continent UiMapIDs 1414 (Kalimdor) and 1415 (Eastern Kingdoms) are correct for Forever.
- [ ] Opening a profession trainer stores profession, services, skill and cost (trainer API behaviour).
- [ ] Opening a recipe vendor stores recipe items with price and the required skill parsed from the tooltip.
- [ ] Opening each profession window marks recipes as known; the Unlearned recipes window reflects it.
- [ ] Tooltip text, the 15-line cap and the menu toggles behave as designed; no Lua errors with /console scriptErrors 1.

### Menu covers every parameterless command, 0.4.13-alpha, 2026-11-12

The right-click menu gained Refresh inventory and Show status report (Diagnostics), Next and Previous summary page (Display), and Find nearest trainer or vendor pin plus a Swap map axes checkbox (Trainers and recipe vendors, Pin placement). Slash commands and menu share one implementation (ns.ShowStatus, ns.ChangeSummaryPage, ns.NpcNearest, ns.NpcToggleAxes). Only /tgf recipe <recipeID> [operations] stays documented, because it needs a parameter; other commands still work as undocumented shortcuts. tools/check.py and the pin outline check pass, including a new integration test for the menu entries. Installed with tools/install.py, all 64 installed files match the source and all 14 manifests read 0.4.13-alpha. Previous folders: Interface/.tgf-v3-backups/candidate-kwogl7e0. Lua-only changes to existing files plus no new files, so /reload is enough.


### Beta stage, 0.5.0-beta, 2026-11-12

The project left alpha at the owner's request. Version 0.5.0-beta was applied to the core manifest, generator VERSION and all generated profession manifests, with README, AGENTS.md versioning rule, roadmap baseline and unreleased notes updated. Earlier versioned notes and downloads keep their alpha names. Version-only change: runtime behavior equals 0.4.13-alpha. tools/check.py and the catalogue check pass. Installed with tools/install.py, all 64 installed files match the source and all 14 manifests read 0.5.0-beta. Previous folders: Interface/.tgf-v3-backups/candidate-kulx7m8v. Live validation checklists above remain open, so beta means feature complete with unverified client behavior. /reload is enough (no new files).

### First live finding and NPC recording log, 0.5.1-beta, 2026-11-12

Live test on Forever: map pins appeared and /tgf npc named the nearest trainer, but after opening a trainer window its pin tooltip still read Not yet confirmed in game, so no observation was stored. The cause is not yet known (event not delivered, NPC identity, empty or different trainer API answers, or no skill requirement from the client). 0.5.1-beta adds a bounded log of the last 12 trainer and merchant recording attempts (npcLog in SavedVariables) with the outcome and raw API answers, and Diagnostics > Show NPC recording log. Recording behavior is unchanged. All automated checks pass; installed with tools/install.py, all 64 files match and all 14 manifests read 0.5.1-beta. Previous folders: Interface/.tgf-v3-backups/candidate-liouj14j. /reload is enough. Next: read the log from the live client and fix the recording path.

### Trainer list timing fix, 0.5.2-beta, 2026-11-12

The 0.5.1 recording log from the live client showed TRAINER_SHOW delivering the NPC correctly (GUID, name, map 1426, not in an instance) while GetNumTrainerServices returned 0 at that moment; the C_TrainerUI table does not exist, so the classic trainer API is the one in use. The client fills the list shortly afterwards. 0.5.2-beta reads trainer and merchant data again on TRAINER_UPDATE and MERCHANT_UPDATE while the window is open and stops on the CLOSED events. All automated checks pass; installed with tools/install.py, all 64 files match and all 14 manifests read 0.5.2-beta. /reload is enough. Live re-test pending: the pin tooltip should read Confirmed in game after the trainer window is opened; whether GetTrainerServiceSkillReq returns a skill name is still unverified and the log will say so.

### Live validation results, trainers, 2026-11-12

Evidence from the 0.5.2-beta recording log and saved npcs table on WoW Forever 1.60.1 (character on a PvE realm, Ironforge, map 1426):
- Confirmed: the pin tooltip changes to Confirmed in game after a trainer window is opened.
- Confirmed: TRAINER_SHOW delivers the NPC (GUID, name, map, not in an instance) but GetNumTrainerServices returns 0 at that moment; TRAINER_UPDATE then returns the full list (10 services for Dank Drizzlecut, 7 for Cook Ghilm). Reading again on update fixed recording in 0.5.2-beta.
- Confirmed: GetTrainerServiceSkillReq returns the profession name and required rank (for example Mining, 125), so the profession is identified. GetTrainerServiceCost returns the copper cost. C_TrainerUI does not exist, so the classic trainer API is the one in use.
- Observed: Forever has recipes absent from the Classic 1.12.1 seed (for example Azerothium Bar at skill 275), which supports letting observed data replace seed data.
- Still open: recipe vendor recording (price and required skill parsed from the merchant tooltip), known recipe reading from profession windows with the Unlearned recipes window, continent UiMapIDs 1414 and 1415 for the row click, and the 15-line tooltip cap on a large vendor.

### Merchant API finding, 0.5.3-beta, 2026-11-12

Live merchant log (Kazan Mogosh, NPC 1237, 18 items): MERCHANT_SHOW delivered the NPC, GetMerchantNumItems returned 18 and item links work, but GetMerchantItemInfo does not exist in this client (probe: info=missing), so prices could not be read, and recording ended with no-recipes. It is not yet known whether this vendor sells recipe items or whether recipes were missed. 0.5.3-beta reads price and extended cost from C_MerchantFrame.GetItemInfo (fallback to the old function) and extends the merchant probe: item class counts over all items, and for the first four recipe items the raw info and tooltip lines. All automated checks pass; installed with tools/install.py, all 64 files match and all 14 manifests read 0.5.3-beta. /reload is enough. Live re-test pending with the same vendor and with a vendor known to sell recipes.

### Trainer and vendor tooltip layout, 0.5.4-beta, 2026-11-12

Pin tooltip reformatted at the owner's request: required skill in brackets right after the recipe name, only the price on the right in the classic gold, silver and copper icon format, a separator between the NPC header and the list, and colors that distinguish the NPC name (gold), the list (white) and additional information (gray, green for confirmed). Automated checks pass, including tests for the exact left and right text, the colors, the separator, extra cost and empty list; installed with tools/install.py, all 64 files match and all 14 manifests read 0.5.4-beta. /reload is enough. Live visual review pending: icon sizes in the right column, separator rendering and the color choices.

### Smaller tooltip text, 0.5.5-beta, 2026-11-12

After live review of the 0.5.4 layout ("tooltip is OK, maybe a smaller font") the pin tooltip lines other than the NPC name use the small tooltip font, through a new Style.Small helper that restores the original fonts when the tooltip is recycled. Automated checks pass, including a presentation test for both columns and the restore, and a test that exactly the role, status and list rows are shrunk; installed with tools/install.py, all 64 files match and all 14 manifests read 0.5.5-beta. /reload is enough. Live visual review of the size is pending.

### Unlearned recipes window: filter, green NPC names and location tooltip, 0.5.6-beta, 2026-11-12

Added at the owner's request after reviewing the window: a profession filter, green NPC names, and a hover tooltip over the NPC column that lists every source of the recipe with role, price in coin icons, zone and coordinates (observed position, or the seed's Classic world position converted with C_Map.GetMapPosFromWorldPos without an override map and marked not yet confirmed). Automated checks pass, including model tests for the filter and Location, a tooltip test, and a window test that fires the hover scripts; installed with tools/install.py, all 64 files match and all 14 manifests read 0.5.6-beta. /reload is enough. Live review pending: the zone and coordinates of seed NPCs depend on the unverified world-to-map conversion and axis order.

### Debug log file and scrolling recipe list, 0.5.7-beta, 2026-11-12

Two requests after reviewing the unlearned recipes window. First, Debug mode is now the switch for a debug log of important events: DebugLog.lua keeps the latest 1,000 lines in the saved variables file (the only file an addon can influence; it is written on /reload and logout) and ns.Debug writes there instead of the chat, which can still repeat messages through Also show debug messages in chat. Events traced: player spell casts, loot, trainer and merchant windows, profession windows, bank and world changes, honor events and player death; NPC recording outcomes and profession recipe reads are added. Second, the unlearned recipes window scrolls with the mouse wheel and a native slider scroll bar instead of Previous and Next buttons. New core file DebugLog.lua, so a full client restart is needed once. Automated checks pass (new debug log suite, rewritten recipe browser suite with 7 checks, integration tests for the menu entries and event logging); installed with tools/install.py, all 65 files match and all 14 manifests read 0.5.7-beta. Live review pending: the scroll bar look and wheel behaviour, and the log contents after a /reload.

The local build in dist/releases/0.5.6-beta is stale and must be rebuilt for the version that is finally published; release-notes/ref-0.5.6-beta.md describes the first beta and is to be revised for that version.

### Skill colors and a minimap button, 0.5.8-beta, 2026-11-12

Two requests after reviewing the unlearned recipes window. First, recipes the character lacks the skill for are shown in red (name and skill in the window, the skill in brackets in pin tooltips) so those that could be learned now stand out; the rank per profession comes from ns.Professions.Rows through new NpcSources.Skills and CanLearn, a profession the character does not have counts as insufficient skill, and an unknown requirement or unreadable professions stay neutral. Second, MinimapButton.lua adds a round TG3 button modelled on the TitanApproxDPS one (32 px, MEDIUM strata, minimap width/2 + 22 from the center, saved angle, drag, left click toggles the recipes window, right click opens the menu), with Display > Show minimap button. New core file, so a full client restart is needed once. Automated checks pass (new minimap button suite with 8 checks, 20 NpcSources checks, 10 recipe browser checks and a menu integration test); installed with tools/install.py, all 66 files match and all 14 manifests read 0.5.8-beta. Live review pending: the button look and position next to other minimap buttons, and the red coloring against real skill levels.

### Gold ring on the NPCs of a clicked recipe, 0.5.9-beta, 2026-11-12

After clicking a recipe in the unlearned recipes window the world map showed many vendor pins and the wanted one was hard to find. Clicking a row now opens the map at the zone of the first source (NpcSources.Location, continent fallback) and marks every source with a gold highlight: PinStyle.Highlight draws two concentric rings from the circle outline artwork in gold, pulsing by alpha, and raises the pin frame level; NpcSources keeps the marked NPC IDs for five minutes (SetHighlight, IsHighlighted, HasHighlight), shows them whatever the map toggles and profession filter say, and schedules one redraw at expiry. The same row clears the mark, another recipe replaces it, it is not saved across a reload. Automated checks pass (new tests in pin_style, npc_sources, map, minimap and recipe_browser); installed with tools/install.py, all 66 files match and all 14 manifests read 0.5.9-beta. No new file, so /reload is enough. Live review pending: whether two thin rings are visible enough on the world map and on the minimap at the chosen sizes, and how the pulse looks.

### Red, temporary rings, 0.5.10-beta, 2026-11-12

Live review of 0.5.9: the ring stayed after the world map was closed and reopened, which would soon fill the map with rings, and the owner wanted it red and a different size (chosen: smaller and thicker). PinStyle.Highlight now draws three tight red rings (base max(1.7 x pin width, 24) px, 2.5 px apart) instead of two gold ones, and Map.lua ends the mark through NpcSources.SetHighlight(nil) when the world map is hidden, so a normally reopened map shows plain pins. Because the mark is one shared state, it also leaves the minimap then. Automated checks pass (updated pin_style test and a new map test for the clear on close); installed with tools/install.py, all 66 files match and all 14 manifests read 0.5.10-beta. No new file, so /reload is enough. Live review pending: size and visibility of the band, and whether the rings should stay on the minimap while walking to the NPC.

### One tabbed window, scrolling lists, search and grouping, 0.5.11-beta, 2026-11-12

Owner request: open the statistics windows from the minimap button, scroll instead of paging everywhere, and add filtering or grouping by item. Decision: instead of a menu of windows, the minimap button opens one tabbed window (seven bottom tabs, shared size 985x592 and remembered position) built from the existing frames through the new Navigation.lua (tab strip, Activate/Toggle, Scrollbar helper). Reports now flatten rows into measured entries and draw from a scroll offset (variable row heights kept; the last offset is the first one whose remaining rows still fill the window); the crafting planner scrolls by reagent row. Search by name in all tabs and the recipes window, and a group by item mode with expandable sources for observed chances. The export window keeps numbered parts (client text box limit). Automated checks pass (reports 22, crafting view, recipe browser and minimap button tests updated). Live review pending: tab look and spacing, scroll feel, search box look, grouped chances. New file: restart the client once.

### Learned status in tooltips, 0.5.12-beta, 2026-11-12

Owner feedback: trainer and vendor tooltips did not make clear whether the recipe is already learned. The tooltip had only a small green "(known)" tag and said nothing when a profession was never read. Known recipes are now dimmed with a green "learned" tag, and a gray footer lists the professions whose learned status is unknown (open that profession window once). Automated checks pass (npc_sources, 24 checks). Live review pending.

### Rank spells in tooltips, 0.5.13-beta, 2026-11-12

Owner report: the Fishing trainer tooltip kept saying the learned status is unknown although the profession window was opened many times. The saved log showed recipe reads for FirstAid, Cooking, Mining and Engineering but never Fishing, and the Fishing trainer record holds one service, "Journeyman Fishing" (trainer 1683, services=1). Fishing has no trade skill recipe list, so KnownRecipes never records it, and rank spells are in no recipe list anywhere. NpcSources.RankSpellKnown now decides rank spells from Professions maxRank against the tier cap, and the unread note ignores them. Automated checks pass (npc_sources, 25 checks). Live review pending.


### Next profession rank in the window, 0.5.14-beta, 2026-11-12

Owner request: show the trainers where the next skill level can be learned once the maximum is reached or learning is possible. NpcSources.Unlearned now adds rank spells as trainer rows: per profession the player has, the lowest tier whose cap (75, 150, 225, 300, 375) exceeds the current skill cap, provided the trainer requirement is not above the current skill. Beyond that only Fishing, Herbs and Skinning joined RecipeKinds. Automated checks pass (npc_sources, recipe_browser updated). The data depends on the seed trainer rows for those professions; live review pending, especially whether Expert and Artisan trainers exist in the seed.

### Skill reading on rank rows, 0.5.15-beta, 2026-11-12

Owner report: with Fishing 75/75 the Warg Deepwater trainer is circled although the owner believes he teaches only up to 75. The saved record of trainer 1683 (observed, 21:56:31, mapID 1432) lists one service, Journeyman Fishing, state available, skill requirement 50 met, cost 500, so the recorded data says he teaches Journeyman. The rank logic already uses rank and maxRank from Professions.Rows (Fishing 75/75 selects Journeyman). To make the input visible, rank rows now show "Your <profession> skill is a / b." at the top of the hover tooltip. Open: what the Warg trainer window really lists for the owner, and which skill reading the tooltip prints.

### Character level for rank rows, 0.5.16-beta, 2026-11-12

Owner screenshot of Warg Deepwater (Fishing 75/75, character level 14): the trainer window lists Journeyman Fishing, Requires: Level 10, Fishing (50), 5 silver, so the recorded and seed data match the game and Warg correctly appears as the source of the next rank. The screenshot exposed an unchecked requirement, the character level. NpcObserver now records the level per trainer service and NpcSources hides rank rows above the player level, with classic tier levels as the fallback. The seed carries no level (its fifth field is 0), so regenerating it would need the pinned dump. Automated checks pass.

### Combo boxes and classic tabs, 0.5.17-beta, 2026-11-12

Owner request: use Blizzard style combo boxes instead of buttons with menus, and noted that classic tabs are possible. Navigation.lua gained Nav.Dropdown (WowStyle1DropdownTemplate with SetupMenu and radio choices, the same API another installed addon uses on this client; fallback button and context menu) and Nav.Tabs (PanelTabButtonTemplate with PanelTemplates_SetNumTabs and SetTab; fallback button row), both guarded by pcall. The profession filters of the recipes window and all statistics tabs use the drop down. Two state toggles (This character, All unlearned, All sources) stay buttons. New tests/navigation.lua covers the template and fallback paths. Live review pending: if the tabs or drop down look wrong or the fallback is used, the log of Lua errors (/console scriptErrors 1) shows why.

### Combo boxes everywhere, 0.5.18-beta, 2026-11-12

Owner request: replace choice buttons with combo boxes wherever possible. Nav.Dropdown now also serves the two state choices: scope in the statistics tabs and the export window, the recipes source filter, chances grouping and the export identity setting. Controls that perform an action stay buttons. Tests drive the choices through the same options and setters (recipe_browser captures them, reports and export_view pick from the fallback menu). Live review pending, together with the look of the drop downs from 0.5.17.

## 0.5.19-beta, trainers whose services are all known

Live finding: Bronk Guzzlegear (npc 1702) stayed "Not yet confirmed in game". The NPC recording log showed GetNumTrainerServices=0 on both TRAINER_SHOW and TRAINER_UPDATE, while another trainer in the same session returned 10. Probable cause: the default trainer window filter hides already known services, so a trainer with nothing left to teach reads as empty. Fix: with an empty list the observer switches the available, unavailable and used filters on for one read per opened window and restores them. Pending live check: that the client rebuilds the list synchronously after SetTrainerServiceTypeFilter, and that Bronk is then recorded (confirmed). If the log still shows services=0, the probe line "type filters" shows the filter states.

## 0.5.20-beta, delayed read after the trainer filters change

Live log after 0.5.19: Bronk (npc 1702) still returned GetNumTrainerServices=0, with the type filters available/unavailable/used = true/true/false when probed (after the toggle and restore). The list is therefore not rebuilt synchronously. The observer now logs filters-on, reads again after 0.3 s (event TRAINER_FILTER) and restores the filters afterwards or on close. Pending live check: Bronk recorded as saved, and the player's trainer filter back to its previous state.

## 0.5.21-beta, trainer filter diagnostics

Live log after 0.5.20: filters-on was logged for Bronk (npc 1702), but the probe still showed used=false and the delayed TRAINER_FILTER read still returned 0 services. Either SetTrainerServiceTypeFilter(name, 1) is not accepted by this client or the empty list has another cause. 0.5.21 tries 1 then true and writes the client answers into the filters-on log entry (field first). Pending live check of that report.

## 0.5.22-beta, Bronk recorded

Live log after 0.5.21: SetTrainerServiceTypeFilter(name, 1) fails with "Missing on/off parameter", SetTrainerServiceTypeFilter(name, true) works. After the delayed read Bronk (npc 1702) was saved with 11 Engineering services. 0.5.22 uses true and false only. Pending live check: the player's "Already known" filter is back to off after the window closes.

## 0.5.23-beta, trainer list no longer flashes

Live report (screenshot, 0.5.21): the Bronk window showed several services and then emptied. This was the addon switching the type filters on for the read and back at once; it is not a client bug. 0.5.23 keeps the filters on until the trainer window closes. Pending live check that the filter is back off after closing.

## 0.5.24-beta, filters restored right after the read

Live report on 0.5.23: the filter returned to off after closing, but the window showed already known services meanwhile, which looked wrong. 0.5.24 restores the filters in the same handler as the successful read. Pending live check: how short the remaining flash is (the list is rebuilt after the filter change, so some flash may remain).

## 0.5.25-beta, C stack overflow fixed

Live error on 0.5.24 when a Mining trainer was opened: C stack overflow in NpcObserver.lua (Log, ReadTrainer, TrainerUpdated, RestoreFilters in a loop). The client delivers TRAINER_UPDATE inside SetTrainerServiceTypeFilter. 0.5.25 ignores nested reads and clears the changed filter list before restoring. Pending live check: Mining trainer opens without an error and is recorded.

## 0.5.26-beta, filters touched only for an empty update

Live log on 0.5.25: the Mining trainer (npc 5392) was recorded without an error, but the filters were also switched for it (filters-on on SHOW, 15 services saved, then 10 on the restore). TRAINER_SHOW is always empty. 0.5.26 switches the filters only when TRAINER_UPDATE is still empty. Pending live check: Mining trainer saved with the player's filters (no filters-on entry), Bronk still recorded.

## 0.5.27-beta, Trainers tab

New tab Trainers (TrainerBrowser.lua, NpcSources.Trainers): all profession trainers with zone, coordinates and status, default list of trainers not visited yet, status and profession combo boxes, search over name, profession and zone, hover tooltip of what the trainer teaches and a map click that rings the trainer. Visited means a recorded trainer window, not only a merchant visit. Pending live check: the look of the eight tabs along the bottom (they may be wider than the window), the converted coordinates of unvisited trainers and the map click.

## 0.5.28-beta, first opening of the recipes window

Live report: the first opening after the game starts lags. Cause found by measurement: Unlearned() requests the names of about 550 vendor recipe items; each ITEM_DATA_LOAD_RESULT redrew the list (one computation takes about 6 ms in LuaJIT on a desktop, so hundreds of them add up). 0.5.28 coalesces the redraw (0.3 s after the first answer) and requests item names only for the professions in view. Pending live check of the first opening. The window construction itself and the item requests (about 550 at once on an All professions list) were not measured in game.

## 0.5.29-beta, tab widths on the first window

Live report with screenshot: the first window after starting the game shows narrow, cut tabs ("Unlearn...", "Lifetime..."); later windows are right. Probable cause: the tab texts are measured before the fonts are ready. 0.5.29 calls PanelTemplates_TabResize again on show and 0.1 s later. The cause is inferred, not proven. Pending live check on the first open after a game start.

## 0.5.30-beta, tab widths with the string width

Live: 0.5.29 left the first window unchanged; clicking another tab and back repaired it, so a later show measures correctly. Inferred cause: the template reads GetWidth of the tab text before the first layout pass. 0.5.30 passes GetStringWidth to PanelTemplates_TabResize (sixth argument, absolute text size) and repeats the resize at 0.1, 0.5 and 1.5 seconds. Whether this client version honors the sixth argument is unverified; if the first window is still cut, set the tab widths directly.

## 0.5.31-beta, tab width measurement log

Live: 0.5.30 still shows cut tabs on the first window after a game start; hiding and showing the window (click another tab and back) repairs them with no extra code. 0.5.31 sets a width directly when a tab is narrower than its text and logs measured widths to SavedVariables key navProbe (button/text/string width at show and +0.1, +0.5, +1.5 s). To read it: start the game, open the window once without touching the tabs, switch to another tab and back, /reload. Then read navProbe. Remove the probe when the cause is fixed.

## 0.5.32-beta, tab widths: first Show does not fire OnShow

navProbe on 0.5.31 held a single show with correct widths (button = text + 20): the one logged show was the re-show after clicking another tab, which matches the report that the tabs are only repaired then. A frame is shown when created, so the first Show() fires no OnShow. 0.5.32 measures the tabs when they are created too. Pending live check on the first open after a game start; navProbe stays one more version and should then show a show-before line at creation time.

## 0.5.33-beta, tab widths: unconstrained measurement

navProbe on 0.5.32 at creation: every tab button 72 wide, text 52, string widths 49 to 53 (the cut text), unchanged by the resize at 0.1, 0.5 and 1.5 s. After hide and show: button 114, text 94, string 94. Cause: the tab text has a fixed width of 52 until the template resizes it, so GetStringWidth reports the cut text. 0.5.33 sets the text width to 0 before measuring. Pending live check on the first open after a game start.

## 0.5.34-beta, tab width log removed

Live: after 0.5.33 the tabs of the first window are correct after a game restart. The navProbe diagnostic is removed. The tab width problem chain: the first Show of a new frame fires no OnShow (0.5.32), and the fixed 52 pixel text width made GetStringWidth report the cut text (0.5.33).

## 0.5.35-beta, recipe reagent window redesigned

CraftingView.lua rewritten: one line per reagent with columns Need, Bags, Bank, Missing and Where to get it, green, yellow, red states (ready, in the bank, missing), gray for unknown counts, missing first, - and + with a number box, 18 rows. Crafting.Compute rows gained bags, bank, state and fromBank, and the plan gained counts. Pending live check: the look of the colors and columns, the plus and minus buttons and the number box with real inventory and bank data.

## 0.5.36-beta, merchant goods and the Reagents button

NpcObserver records the profession goods of a merchant (itemID, stack price, stack size, stock, extendedCost) next to the recipes, NpcSources.VendorsFor lists the merchants of an item, the reagent window and its source menu use them, and ProfessionButton.lua adds a Reagents button to ProfessionsFrame.CraftingPage left of CreateAllButton (anchor evidence: Gethe/wow-ui-source branch forever, Blizzard_ProfessionsCrafting). Pending live checks: a merchant window with reagents is recorded (npcLog shows goods=N), the Reagents button appears in the profession window and passes the crafts number, the Buy line in the reagent window.

## 0.5.37-beta, auction prices

AuctionScan.lua reads the full auction list (C_AuctionHouse.ReplicateItems, REPLICATE_ITEM_LIST_UPDATE, GetNumReplicateItems, GetReplicateItemInfo; API evidence: Gethe/wow-ui-source branch forever, AuctionHouseDocumentation.lua) in steps of 250 and keeps the lowest buyout per unit, quantity and auction count for catalogue items per realm in saved variables key auction. The scan has a 15 minute cooldown, a 15 second answer timeout and a log (auctionLog). The reagent window shows the Auction each column and the cost of the missing reagents. Pending live checks: the Scan prices button below AuctionHouseFrame, that REPLICATE_ITEM_LIST_UPDATE arrives and the list can be read (auctionLog shows done or no-answer), how long the steps take on a busy realm, and the prices in the reagent window.

## 0.5.38-beta, Reagents button in the header and recipe menu entry

Live report on 0.5.36: the Reagents button sat in the recipe list and displayed wrongly. 0.5.38 anchors it left of ProfessionsFrame.MaximizeMinimize (CloseButton fallback), as a child of the maximize button, and adds a Reagents entry to the recipe list menu through Menu.ModifyMenu on MENU_PROFESSIONS_RECIPE_LIST_FAVORITE (evidence: Gethe/wow-ui-source branch forever, Blizzard_ProfessionsRecipeList.lua and Blizzard_ProfessionsFrame.lua). Pending live check: header button position and visibility on the recipes tab and on other tabs, the menu entry on a learned recipe.

## 0.5.39-beta, auction scan progress

Live report: the scan gave no sign of what it was doing. AuctionScan now keeps a phase (waiting, reading) with the number read, shows a progress bar beside the Scan prices button and prints the answer, every quarter of a list over 1000 auctions and the result in the chat. Pending live check: the bar below AuctionHouseFrame, how long the phases take on the real realm (the auctionLog has the seconds of a finished scan).

## 0.5.40-beta, auction scan answer time

Live log on 0.5.39: auctionLog had "requested" at 1794686014 and "no-answer" at 1794686029; the scan never stored anything. Evidence from the client documentation: ReplicateItems is a throttled message with the events AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED, SENT, RESPONSE_RECEIVED and DROPPED, so the request may have been queued or dropped. 0.5.40 waits 120 seconds, counts the seconds in the bar, shows and logs those events and logs ignored updates. Pending live check: read auctionLog after another scan (event names in the log, whether the update arrives late).

## 0.5.41-beta, first auction scan result and faster reading

Live scan on realm "CAMWOW EU5 Realm 4 PvP" (saved key auction, at 1794694588): the full list had 281,892 auctions, 484 profession items were priced from 80,339 of those auctions (813,706 items in total), the reading took 18.8 s at 250 auctions per frame, the answer to ReplicateItems came about 19 s after the request (so the 15 s wait of 0.5.37 to 0.5.39 was too short), and REPLICATE_ITEM_LIST_UPDATE fired dozens of times in the same second. The prices look plausible (cheapest 3 copper for item 3030, dearest 175 gold for item 16206, 4 items with a single auction). 0.5.41 reads by time budget (6 ms per frame) and logs repeated updates once. Pending live check: the scan time with the budget, the progress bar and the Auction each column and cost line in the reagent window.

## 0.5.42-beta, auction price in item tooltips

Tooltips.Lines adds the price of the last scan (AuctionScan.Price) after the counts: Auction (lowest buyout each), Worth (held items at that price) and a gray line with the auction and item counts and the age of the scan. Covered by an integration test (price, worth, age, no price). Pending live check: the line and the coin icons in a real tooltip.

## 0.5.43-beta, product prices, profit and window positions

AuctionScan stores every item of the scan (catalogue items with quantity and auction count, others packed into one number: min * 1000 + min(auctions, 999)), Economy.lua compares the vendor price (C_Item.GetItemInfo sell price) with the lowest buyout after an assumed 5 percent fee, finds the cheapest known unit cost (auction or a merchant seen selling it) and computes the profit of one craft from the schematic output (outputItemID, quantityMin, quantityMax; an unknown price gives no profit). The reagent window got the three product lines, a dynamic height, the "Buy at the auction house" text, and the source menu got the auction line, the vendor price and recipe names. Tooltips show prices for any priced item (setting auctionTooltips). Nav.Draggable, SavePosition and RestorePosition keep every window position in the saved variables (windowPositions). Pending live checks: a new scan fills the product prices, the product lines and profit for several recipes, the product number made per craft, the saved data size after a scan of every item, the window positions across /reload and a restart. A profit list over all learned recipes is not built yet (it needs the recipe IDs of a profession read at its window).

## 0.5.44-beta, crafting profit list

The recipe book (Data/RecipeBook.lua) comes from catalogue/forever-recipes.json: 1971 recipes (spell ID, product, profession, materials) of the client tables mirror for 1.60.1, complete = false. Profit.Rows prices every recipe through Economy.Product (vendor against auction after an assumed 5 percent fee; materials at the cheapest known price) with the number made from recipeMakes (one when unseen, flagged). KnownRecipes now also keeps the learned recipe IDs. ProfitBrowser is the tab Crafting profit. Pending live checks: the tab with real prices after a scan, My recipes after reading the professions (IDs against names), the number of recipes missing from the mirror compared with what the profession windows list, recipes whose product quantity is not one.

## 0.5.45-beta, opaque windows

Live report with screenshot: the reagent window opened over the profit tab showed the tab through it. Nav.Solid adds an opaque dark layer (BACKGROUND, sublevel -8) behind the frame art of every window (Nav.Draggable calls it) and SetToplevel; the reagent window raises itself on show. Pending live check: the look of the dark layer against the frame art (edge and title bar) and that a clicked window comes to the front.

## 0.5.46-beta, header button and movable client windows

Live report with screenshot: no Reagents button in the header of the profession window (the window has no visible maximize button). Cause: the button was a child of ProfessionsFrame.MaximizeMinimize, which this client keeps hidden. Now a child of CraftingPage, anchored by Button.Place left of the maximize button when shown, otherwise left of CloseButton; professionLog records what was found. New Movable.lua makes ProfessionsFrame and AuctionHouseFrame draggable (setting moveBlizzard), keeps the position in windowPositions and re-applies it on show and after UpdateUIPanelPositions. Pending live checks: the header button, dragging and the kept position of both windows (and that the client does not undo the position), whether the window of the client reacts to drag on empty places only.

## 0.5.47-beta, Reagents button as a child of the screen

Live professionLog on 0.5.46: stage attached with page = true, close = true, maximize = false, maximizeShown = false, and still no button on screen. 0.5.47 makes the button a child of UIParent (strata HIGH, level of the window + 50) anchored to the close button, with visibility synchronised with the window and the recipes page, and logs a "placed" line one second later (visible, left, top, width, close position, frame and page shown, strata, level, scale). Pending live check: the button on screen; if it is still missing, read the placed line.

## 0.5.48-beta, the Reagents button toggles

Live: the button of 0.5.47 is visible. CraftingView.Toggle(recipeID, operations) closes the window when it shows that recipe and otherwise shows it; the header button uses it. Pending live check: click, click again, and a click with another recipe selected.

## 0.5.49-beta, thin markets

Second live scan (realm CAMWOW EU5 Realm 4 PvP, at 1794701409): 287,853 auctions, 7.2 s of reading (about 9 microseconds per auction, a 6 ms budget per frame), the answer to the request after about 17 s, 6543 items priced (484 catalogue, 6059 others), the price block about 139 KB in the saved variables. 1050 of 1971 recipes have a priced product, 1045 of them have every material priced (auction only: 543 with a profit, 502 with a loss, before vendor prices); 18 of the best 40 profits rested on one or two auctions. Profit.Thin and the minAuctions option hide such rows (default 3), the profit list has the Auctions column and the Markets filter, and the reagent window marks a thin product price. Pending live check: the new column and filter in the tab, how many recipes remain with 3+ auctions, whether the vendor price column and Sells better to look right with real item data.

## 0.5.50-beta, profit list review

Live screenshot of the profit tab (Engineering, My recipes, 3+ auctions; 20 recipes, 2 hidden as thin markets): the arithmetic of the rows is consistent (Bronze Tube 5s after the fee against 4s 24c of materials, +76c; Crude Scope and Flying Tiger Goggles sell better to the vendor). Fixed: the per unit fee rounded to zero for 1 copper items, the number made was not visible in the row (Rough Dynamite profit +35c with 37c after the fee and 39c of materials), the footer said "have a profit" for every priced recipe.

## 0.5.51-beta, bulk harvest of the recipe schematics

Crafting.Harvest reads the schematic of every recipe listed by an open profession (called from KnownRecipes.Scan, 40 per frame, skipped when already read) and keeps recipeMakes (number made) and recipeExtra (recipes the book lacks: product, profession, materials, only when the planner can read all reagents). Profit.Rows lists the extras and the footer counts them. Pending live check: how long reading a large profession takes (the first read of Leatherworking or Tailoring), how many recipes come out as extras (the measure of how incomplete the table is), and that the stars disappear. The frame cost of 40 schematics per frame is not measured.

## 0.5.52-beta, live check of the harvest

Screenshot after reading the professions (Engineering, My recipes, 3+ auctions; 20 recipes): the stars are gone, the names show the number made (Crafted Heavy Shot x200, Crafted Light Shot x200, Rough Dynamite x2, Coarse Dynamite x2, Large Copper Bomb x3, Rough Copper Bomb x2), and every profit recomputed by hand matches (for example Large Copper Bomb x3: 3 x 1s 75c from the vendor less 6s 81c of materials is -1s 56c). The footer had no line about recipes added from the profession windows, so the recipe table was complete for the recipes of this character in Engineering. Footer note about the star is now conditional.

## 0.5.53-beta, modular data

User reminder: the system is modular, every player installs the profession addons they want. The recipe table moved from the core (RecipeBook.lua) into the Data.lua of each profession addon (key book), the core reads it through Catalog.Book() and friends (installed and switched-on professions only), the auction scan keeps only reagents and recipe products of installed professions, NpcObserver does not record trainers or recipe merchants of professions that are not installed, and pins, lists and filters use installed professions only. Not modular: Data/NpcSeed.lua (190 KB) stays in the core until the pinned classic-db dump is available to regenerate it in shards. Pending live check: the profit list with only some profession addons installed (the others moved away), that nothing errors without a profession addon, and the size of the saved auction block after a scan.

## 2026-11-15, plans in one folder and the continuation plan

All plan documents (including the former docs/superpowers/plans file, now plans/plan-crafting-reagent-usage-implementation.md) moved to plans/; references and relative links were updated and checked. plans/plan-live-verification-and-optimization.md is the single continuation plan: how to start a clean session, every live check still to do for the work of 0.5.19 to 0.5.53, the optimization backlog in order, release readiness and the pitfalls found. The Titan Command History repository got the same layout (plans/plan-command-history.md with its status, live checks and ideas). No runtime file changed, so the version stays 0.5.53-beta.

## 2026-11-17, automatic Buyout undercut in the Sell tab (0.5.85 to 0.5.97)

Added the core file AuctionUndercut.lua: choosing an item in the Sell tab of the auction house fills the Buyout with the lowest foreign buyout minus a percentage from a combo box (2, 5, 10, 15 percent or Custom, 0.1 to 90). Design: plans/plan-auction-undercut.md; the implementation plan plans/plan-auction-undercut-implementation.md is marked as the first design. Commit 2ac31e4.

Automated validation: tests/auction_undercut.lua (12 checks: percent parsing, price rounding, own auctions, stale answers, manual edit, busy queue, vendor floor, error in the vendor lookup, recalculation, client layer with fake frames) and tools/check.py.

Live result, kept apart from the automated checks. Names of the Sell frames were read from the client with a probe in 0.5.85 (CommoditiesSellFrame and ItemSellFrame with SetItem, PriceInput, QuantityInput, SecondaryPriceInput and BuyoutModeCheckButton in the item form; all C_AuctionHouse search functions present). The first fills failed for three reasons that the step trace of 0.5.90 to 0.5.92 and a Lua error report showed: the message queue reported not ready right after the item was chosen (0.5.91), the global GetItemInfo does not exist in this client (0.5.93), and a percentage that went below the vendor price left the old price in place (0.5.96, now the vendor price with a red line). With 0.5.96 the user confirmed on the commodity form (Clam Meat) that the fill, the combo box, the custom value and the recalculation work; the saved auctionUndercutLog shows fills of 21 to 26 copper from lowest prices of 25 to 28 copper and the read-back after 0.4 s equal to the fill. The trace was removed in 0.5.97.

Not yet checked live: the form of single items (input used for the Buyout, ITEM_SEARCH_RESULTS_UPDATED), items with no foreign auction, and the Titan menu switch. They are listed in section 3.5a of plans/plan-live-verification-and-optimization.md.

## 2026-11-18, posting cost in the Sell tab (0.5.98 to 0.5.106)

The Sell tab now shows what an auction brings and costs (Economy.Posting, Economy.MinPrice, lines above or below the undercut strip). Live result, kept apart from the automated checks: the deposit readings in auctionDepositLog showed that the deposit is for the whole auction and equals vendor price times quantity times 2.5 percent per hour (durations 1, 2, 3 are 2, 8 and 24 hours; the form shows "2 Hours" for 1), independent of the price. A step trace (0.5.99, removed in 0.5.100) showed that the single-item form is filled as well (Buyout Price with Buyout Mode on); the earlier belief that it was not came from items without a foreign auction. The fill floor now counts the 5 percent fee. Layout was adjusted from the user's screenshots to a separate position per form (0.5.101 to 0.5.106). Still assumptions, to be confirmed with a real sale and an expired auction: the fee rate of 5 percent and the loss of the deposit on expiry. Open live checks are listed in plans/plan-live-verification-and-optimization.md section 3.5a.
